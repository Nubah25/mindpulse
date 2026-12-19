/**
 * Medicines (spec §7.6): the person's own medicines with reminder times, today's
 * doses (Taken / Skip), weekly adherence, prescription uploads for a pharmacist,
 * and approved, safety-filtered non-prescription suggestions.
 *
 * MindPulse never sets or changes a dose: `doseText` is whatever the person typed.
 */
import express, { Router } from 'express';
import { z } from 'zod';
import type { Prisma } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, requireRole } from '../middleware/auth';
import { encrypt } from '../lib/crypto';
import { addDays, dateOnly, localParts, ymd } from '../lib/time';
import { phasesFromTimes } from '../lib/rxSchedule';

export const medicineRouter = Router();
medicineRouter.use('/medicine', requireAuth, requireRole('patient'));

const HHMM = /^([01]\d|2[0-3]):[0-5]\d$/;
type Schedule = { times: string[]; note?: string | null };

const prescriptionInput = z.object({
  name: z.string().trim().min(1).max(120),
  doseText: z.string().trim().max(120).default(''),
  times: z.array(z.string().regex(HHMM, 'Use HH:mm')).min(1).max(6),
  note: z.string().trim().max(80).optional().nullable(), // e.g. "After breakfast"
  prescribedByNote: z.string().trim().max(200).optional().nullable(),
});

const rxDto = (p: { id: string; name: string; doseText: string; schedule: Prisma.JsonValue; prescribedByNote: string | null; active: boolean; createdAt: Date }) => {
  const s = (p.schedule ?? {}) as Schedule;
  return { id: p.id, name: p.name, doseText: p.doseText, times: [...(s.times ?? [])].sort(), note: s.note ?? null, prescribedByNote: p.prescribedByNote, active: p.active, createdAt: p.createdAt };
};

async function tzOf(userId: string) {
  const p = await prisma.patientProfile.findUnique({ where: { userId }, select: { timezone: true } });
  return p?.timezone || 'Asia/Dhaka';
}

/** The UTC instant of a local wall-clock time (YYYY-MM-DD + HH:mm) in an IANA zone. */
export function zonedTime(day: string, hhmm: string, tz: string) {
  const [h, m] = hhmm.split(':').map(Number);
  const guess = new Date(`${day}T${hhmm}:00.000Z`);
  const parts = new Intl.DateTimeFormat('en-CA', { timeZone: tz, year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit', hourCycle: 'h23' }).formatToParts(guess);
  const g = (t: string) => Number(parts.find((p) => p.type === t)!.value);
  const asLocal = Date.UTC(g('year'), g('month') - 1, g('day'), g('hour'), g('minute'));
  const offset = asLocal - guess.getTime();
  const [Y, M, D] = day.split('-').map(Number);
  return new Date(Date.UTC(Y, M - 1, D, h, m) - offset);
}

/** A dose not answered within this long after its time counts as missed (spec §10). */
export const MISSED_AFTER_MS = 2 * 3_600_000;

/** Make sure a reminder row exists for every active dose between two local dates; mark old pending ones missed. */
export async function ensureReminders(userId: string, tz: string, fromYmd: string, toYmd: string) {
  const rx = await prisma.userPrescription.findMany({ where: { userId, active: true } });
  const rows: Prisma.MedicineReminderCreateManyInput[] = [];
  for (const p of rx) {
    const start = localParts(tz, p.createdAt).date;
    for (let d = dateOnly(fromYmd > start ? fromYmd : start); d <= dateOnly(toYmd); d = addDays(d, 1)) {
      for (const t of ((p.schedule ?? {}) as Schedule).times ?? []) rows.push({ prescriptionId: p.id, scheduledFor: zonedTime(ymd(d), t, tz) });
    }
  }
  if (rows.length) await prisma.medicineReminder.createMany({ data: rows, skipDuplicates: true });
  await prisma.medicineReminder.updateMany({
    where: { status: 'pending', scheduledFor: { lt: new Date(Date.now() - MISSED_AFTER_MS) }, prescription: { userId } },
    data: { status: 'missed' },
  });
}

// ───────────── Prescriptions (the person's own medicines) ─────────────

medicineRouter.get(
  '/medicine/prescriptions',
  asyncHandler(async (req, res) => {
    const rows = await prisma.userPrescription.findMany({ where: { userId: req.user!.id, active: true }, orderBy: { createdAt: 'asc' } });
    res.json(rows.map(rxDto));
  }),
);

medicineRouter.post(
  '/medicine/prescriptions',
  asyncHandler(async (req, res) => {
    const b = prescriptionInput.parse(req.body);
    const tz = await tzOf(req.user!.id);
    const row = await prisma.userPrescription.create({
      data: {
        userId: req.user!.id, name: b.name, doseText: b.doseText, schedule: { times: [...new Set(b.times)], note: b.note ?? null }, prescribedByNote: b.prescribedByNote ?? null,
        // Typed in by hand: one daily phase at these times, from today, no end.
        source: 'manual', phases: phasesFromTimes(b.times), startDate: dateOnly(localParts(tz).date), status: 'active',
      },
    });
    res.status(201).json(rxDto(row));
  }),
);

async function ownRx(id: string, userId: string) {
  const row = await prisma.userPrescription.findUnique({ where: { id } });
  if (!row || row.userId !== userId || !row.active) throw new HttpError(404, 'Medicine not found', 'not_found');
  return row;
}

medicineRouter.put(
  '/medicine/prescriptions/:id',
  asyncHandler(async (req, res) => {
    const id = z.string().uuid().parse(req.params.id);
    await ownRx(id, req.user!.id);
    const b = prescriptionInput.parse(req.body);
    const tz = await tzOf(req.user!.id);
    const row = await prisma.$transaction(async (tx) => {
      // Upcoming doses follow the new times; past answers are kept.
      await tx.medicineReminder.deleteMany({ where: { prescriptionId: id, status: 'pending', scheduledFor: { gte: zonedTime(localParts(tz).date, '00:00', tz) } } });
      return tx.userPrescription.update({
        where: { id },
        data: { name: b.name, doseText: b.doseText, schedule: { times: [...new Set(b.times)], note: b.note ?? null }, prescribedByNote: b.prescribedByNote ?? null, phases: phasesFromTimes(b.times) },
      });
    });
    res.json(rxDto(row));
  }),
);

medicineRouter.delete(
  '/medicine/prescriptions/:id',
  asyncHandler(async (req, res) => {
    const id = z.string().uuid().parse(req.params.id);
    await ownRx(id, req.user!.id);
    await prisma.$transaction([
      prisma.medicineReminder.deleteMany({ where: { prescriptionId: id, status: 'pending' } }),
      prisma.userPrescription.update({ where: { id }, data: { active: false, status: 'stopped' } }),
    ]);
    res.status(204).end();
  }),
);

// ───────────── Today's doses & adherence ─────────────

const reminderDto = (r: { id: string; scheduledFor: Date; status: string; respondedAt: Date | null; prescription: { id: string; name: string; doseText: string; schedule: Prisma.JsonValue } }, tz: string) => {
  const local = new Intl.DateTimeFormat('en-GB', { timeZone: tz, hour: '2-digit', minute: '2-digit', hourCycle: 'h23' }).format(r.scheduledFor);
  return {
    id: r.id,
    prescriptionId: r.prescription.id,
    name: r.prescription.name,
    doseText: r.prescription.doseText,
    note: ((r.prescription.schedule ?? {}) as Schedule).note ?? null,
    time: local,
    scheduledFor: r.scheduledFor,
    status: r.status,
    respondedAt: r.respondedAt,
  };
};

medicineRouter.get(
  '/medicine/today',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const tz = await tzOf(userId);
    const today = localParts(tz).date;
    await ensureReminders(userId, tz, today, today);
    const rows = await prisma.medicineReminder.findMany({
      where: { prescription: { userId, active: true }, scheduledFor: { gte: zonedTime(today, '00:00', tz), lt: zonedTime(ymd(addDays(dateOnly(today), 1)), '00:00', tz) } },
      orderBy: { scheduledFor: 'asc' },
      include: { prescription: { select: { id: true, name: true, doseText: true, schedule: true } } },
    });
    res.json({ date: today, doses: rows.map((r) => reminderDto(r, tz)) });
  }),
);

medicineRouter.post(
  '/medicine/reminders/:id',
  asyncHandler(async (req, res) => {
    const id = z.string().uuid().parse(req.params.id);
    const { status, source } = z.object({ status: z.enum(['taken', 'skipped', 'pending']), source: z.enum(['mobile', 'web']).default('web') }).parse(req.body);
    const userId = req.user!.id;
    const r = await prisma.medicineReminder.findUnique({ where: { id }, include: { prescription: true } });
    if (!r || r.prescription.userId !== userId) throw new HttpError(404, 'Reminder not found', 'not_found');
    const updated = await prisma.medicineReminder.update({
      where: { id },
      data: { status, respondedAt: status === 'pending' ? null : new Date(), source },
      include: { prescription: { select: { id: true, name: true, doseText: true, schedule: true } } },
    });
    res.json(reminderDto(updated, await tzOf(userId)));
  }),
);

medicineRouter.get(
  '/medicine/adherence',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const tz = await tzOf(userId);
    const today = localParts(tz).date;
    // This week, Monday → Sunday, in the person's own time zone.
    const dow = (dateOnly(today).getUTCDay() + 6) % 7;
    const monday = ymd(addDays(dateOnly(today), -dow));
    const sunday = ymd(addDays(dateOnly(monday), 6));
    await ensureReminders(userId, tz, monday, today);
    const rows = await prisma.medicineReminder.findMany({
      where: { prescription: { userId }, scheduledFor: { gte: zonedTime(monday, '00:00', tz), lt: zonedTime(ymd(addDays(dateOnly(sunday), 1)), '00:00', tz) } },
      orderBy: { scheduledFor: 'asc' },
      include: { prescription: { select: { id: true, name: true, doseText: true, schedule: true } } },
    });
    const days = Array.from({ length: 7 }, (_, i) => {
      const date = ymd(addDays(dateOnly(monday), i));
      const doses = rows.filter((r) => localParts(tz, r.scheduledFor).date === date);
      const taken = doses.filter((d) => d.status === 'taken').length;
      const missed = doses.filter((d) => d.status === 'missed' || d.status === 'skipped').length;
      const status = date > today || !doses.length ? 'none' : missed ? 'missed' : taken === doses.length ? 'taken' : 'pending';
      return { date, status, total: doses.length, taken };
    });
    const lastMissed = [...rows].reverse().find((r) => r.status === 'missed' || r.status === 'skipped');
    res.json({
      weekStart: monday,
      days,
      daysTaken: days.filter((d) => d.status === 'taken').length,
      daysWithDoses: days.filter((d) => d.status === 'taken' || d.status === 'missed').length,
      lastMissed: lastMissed ? reminderDto(lastMissed, tz) : null,
    });
  }),
);

// ───────────── Prescription uploads (for a pharmacist to confirm) ─────────────

const UPLOAD_TYPES = ['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'application/pdf'];
const MAX_UPLOAD = 5 * 1024 * 1024;

medicineRouter.post(
  '/medicine/uploads',
  express.raw({ type: UPLOAD_TYPES, limit: MAX_UPLOAD }),
  asyncHandler(async (req, res) => {
    const mimeType = (req.header('content-type') ?? '').split(';')[0].trim();
    if (!UPLOAD_TYPES.includes(mimeType)) throw new HttpError(415, 'Upload a photo (JPG, PNG) or a PDF', 'unsupported_type');
    const buf = req.body as Buffer;
    if (!Buffer.isBuffer(buf) || !buf.length) throw new HttpError(400, 'The file is empty', 'empty_file');
    const filename = z.string().trim().min(1).max(160).catch('prescription').parse(decodeURIComponent(req.header('x-filename') ?? ''));
    const row = await prisma.prescriptionUpload.create({
      data: { userId: req.user!.id, filename, mimeType, sizeBytes: buf.length, data: encrypt(buf.toString('base64')) },
      select: { id: true, filename: true, mimeType: true, sizeBytes: true, reviewedAt: true, reviewNote: true, createdAt: true },
    });
    res.status(201).json(row);
  }),
);

medicineRouter.get(
  '/medicine/uploads',
  asyncHandler(async (req, res) => {
    res.json(
      await prisma.prescriptionUpload.findMany({
        where: { userId: req.user!.id },
        orderBy: { createdAt: 'desc' },
        select: { id: true, filename: true, mimeType: true, sizeBytes: true, reviewedAt: true, reviewNote: true, createdAt: true },
      }),
    );
  }),
);

medicineRouter.delete(
  '/medicine/uploads/:id',
  asyncHandler(async (req, res) => {
    const id = z.string().uuid().parse(req.params.id);
    const row = await prisma.prescriptionUpload.findUnique({ where: { id }, select: { userId: true } });
    if (!row || row.userId !== req.user!.id) throw new HttpError(404, 'Not found', 'not_found');
    await prisma.prescriptionUpload.delete({ where: { id } });
    res.status(204).end();
  }),
);

// ───────────── Safe suggestions (approved, filtered for this person) ─────────────

const norm = (s: string) => s.trim().toLowerCase();

medicineRouter.get(
  '/medicine/suggestions',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    // Allergies are no longer collected, so suggestions are filtered by age, current medicines and
    // interactions only — every item is still pharmacist-approved before anyone sees it.
    const [profile, current, rx, dismissed, library] = await Promise.all([
      prisma.patientProfile.findUnique({ where: { userId }, select: { age: true } }),
      prisma.currentMedicine.findMany({ where: { userId }, select: { name: true } }),
      prisma.userPrescription.findMany({ where: { userId, active: true }, select: { name: true } }),
      prisma.medicineSuggestion.findMany({ where: { userId, dismissed: true }, select: { medicineId: true } }),
      prisma.medicineLibrary.findMany({ where: { status: 'approved', deletedAt: null, isPrescriptionOnly: false } }),
    ]);
    const myMeds = [...current, ...rx].map((m) => norm(m.name));
    const hidden = new Set(dismissed.map((d) => d.medicineId));
    const safe = library.filter(
      (m) =>
        !hidden.has(m.id) &&
        (profile?.age ?? 0) >= m.minAge &&
        !m.interactsWith.some((i) => myMeds.some((x) => x.includes(norm(i)))) &&
        !myMeds.some((x) => x.includes(norm(m.name))),
    );
    res.json(safe.slice(0, 3).map((m) => ({ id: m.id, name: m.name, category: m.category, description: m.description, disclaimer: m.disclaimer })));
  }),
);

medicineRouter.post(
  '/medicine/suggestions/:id/dismiss',
  asyncHandler(async (req, res) => {
    const medicineId = z.string().uuid().parse(req.params.id);
    const userId = req.user!.id;
    await prisma.medicineSuggestion.upsert({
      where: { userId_medicineId: { userId, medicineId } },
      create: { userId, medicineId, reason: 'shown in app', dismissed: true },
      update: { dismissed: true },
    });
    res.status(204).end();
  }),
);
