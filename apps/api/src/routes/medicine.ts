/**
 * Medicines (spec §7.6): the person's own medicines and their schedules, today's doses (Taken / Skip),
 * weekly adherence, the dose list the phone schedules its notifications from, prescription uploads for a
 * pharmacist, and approved, safety-filtered non-prescription suggestions.
 *
 * MindPulse never sets or changes a dose: `doseText` is whatever the person typed or confirmed.
 */
import express, { Router } from 'express';
import { z } from 'zod';
import type { MedicineReminder, Prisma, UserPrescription } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, requireRole } from '../middleware/auth';
import { encrypt } from '../lib/crypto';
import { addDays, dateOnly, localParts, ymd, zonedToUtc } from '../lib/time';
import { doseMissing, endDateOf, FORMS, phasesFromTimes, phasesSchema, type Phase } from '../lib/rxSchedule';
import { doseAt, dosesOn, phasesOf, prefsOf, promptsBetween, promptTime, startOf, type TimingPrefs } from '../lib/rxReminders';

export const medicineRouter = Router();
medicineRouter.use('/medicine', requireAuth, requireRole('patient'));

const HHMM = /^([01]\d|2[0-3]):[0-5]\d$/;
const YMD = z.string().regex(/^\d{4}-\d{2}-\d{2}$/).refine((s) => !Number.isNaN(Date.parse(`${s}T00:00:00Z`)), 'Use YYYY-MM-DD');
type Schedule = { times: string[]; note?: string | null };
type Db = Prisma.TransactionClient | typeof prisma;

/** How many days of reminders are made ahead (a medicine that continues is extended every day). */
export const DAYS_AHEAD = 14;
/** The most days the phone may ask for at once. */
export const MAX_SCHEDULE_DAYS = 28;

/**
 * A medicine typed in by hand. Either reminder times (the older apps: one daily phase, no end) or a full
 * schedule (phases), the same form that is used to check a scanned prescription.
 */
const prescriptionInput = z
  .object({
    name: z.string().trim().min(1).max(120),
    doseText: z.string().trim().max(120).default(''),
    times: z.array(z.string().regex(HHMM, 'Use HH:mm')).max(6).optional(),
    note: z.string().trim().max(80).optional().nullable(), // e.g. "After breakfast"
    prescribedByNote: z.string().trim().max(200).optional().nullable(),
    form: z.enum(FORMS).optional().nullable(),
    strengthText: z.string().trim().max(60).optional().nullable(),
    instructionsText: z.string().trim().max(240).optional().nullable(),
    phases: phasesSchema.optional().nullable(),
    startDate: YMD.optional().nullable(),
  })
  .superRefine((b, ctx) => {
    if (b.phases?.length) {
      if (doseMissing(b.doseText, b.phases)) ctx.addIssue({ code: 'custom', message: 'Add the dose as written on the prescription', path: ['doseText'] });
    } else if (!b.times?.length) ctx.addIssue({ code: 'custom', message: 'Add at least one reminder time', path: ['times'] });
  });
type PrescriptionInput = z.infer<typeof prescriptionInput>;

/** The schedule columns for a medicine: phases, start and end dates, and the legacy times the older apps read. */
function scheduleColumns(b: PrescriptionInput, fallbackStart: string) {
  const phases: Phase[] = b.phases?.length ? b.phases : phasesFromTimes(b.times ?? []);
  const startDate = b.startDate ?? fallbackStart;
  const end = endDateOf(phases, startDate);
  const p = phases[0];
  // Older apps repeat these times every day forever, so they get them only when that is the whole schedule.
  const everyDay = phases.length === 1 && p.times.length > 0 && p.repeat === 'daily' && !p.duration && !p.asNeeded;
  return {
    phases: phases as Prisma.InputJsonValue,
    startDate: dateOnly(startDate),
    endDate: end ? dateOnly(end) : null,
    schedule: { times: everyDay ? p.times : [], note: b.note ?? null },
  };
}

const rxDto = (p: UserPrescription) => {
  const s = (p.schedule ?? {}) as Schedule;
  return {
    id: p.id,
    name: p.name,
    doseText: p.doseText,
    // Only an active medicine has reminder times (older apps schedule whatever is listed here).
    times: p.status === 'active' ? [...(s.times ?? [])].sort() : [],
    note: s.note ?? null,
    prescribedByNote: p.prescribedByNote,
    active: p.active,
    createdAt: p.createdAt,
    source: p.source,
    scanId: p.scanId,
    form: p.form,
    strengthText: p.strengthText,
    instructionsText: p.instructionsText,
    phases: phasesOf(p),
    startDate: p.startDate ? ymd(p.startDate) : null,
    endDate: p.endDate ? ymd(p.endDate) : null,
    status: p.status,
  };
};

const PREFS_SELECT = { timezone: true, medDailyTimes: true, medMealOffsets: true, wakeTime: true, bedtime: true } as const;

/** The person's time zone and timing preferences (daily times, meal offsets). */
export async function timingOf(userId: string, db: Db = prisma): Promise<{ tz: string; prefs: TimingPrefs }> {
  const p = await db.patientProfile.findUnique({ where: { userId }, select: PREFS_SELECT });
  return { tz: p?.timezone || 'Asia/Dhaka', prefs: prefsOf(p) };
}

/** The UTC instant of a local wall-clock time (YYYY-MM-DD + HH:mm) in an IANA zone. */
export const zonedTime = (day: string, hhmm: string, tz: string) => zonedToUtc(tz, day, hhmm);

const hm = (tz: string, at: Date) => {
  const l = localParts(tz, at);
  return { date: l.date, time: `${String(l.hour).padStart(2, '0')}:${String(l.minute).padStart(2, '0')}` };
};

/** A dose not answered within this long after its time counts as missed (spec §10). */
export const MISSED_AFTER_MS = 2 * 3_600_000;

/**
 * Make sure a reminder row exists for every scheduled dose of every active medicine between two local dates;
 * a course whose last day has passed becomes completed; old pending doses become missed.
 */
export async function ensureReminders(userId: string, tz: string, fromYmd: string, toYmd: string, db: Db = prisma) {
  const today = localParts(tz).date;
  // A finished course: no more reminders; it stays in the list as completed.
  await db.userPrescription.updateMany({ where: { userId, status: 'active', endDate: { lt: dateOnly(today) } }, data: { status: 'completed' } });
  const [rx, { prefs }] = await Promise.all([db.userPrescription.findMany({ where: { userId, active: true, status: 'active' } }), timingOf(userId, db)]);
  const rows: Prisma.MedicineReminderCreateManyInput[] = [];
  for (const p of rx) {
    const start = startOf(p, tz);
    for (let d = dateOnly(fromYmd > start ? fromYmd : start); d <= dateOnly(toYmd); d = addDays(d, 1)) {
      for (const dose of dosesOn(p, ymd(d), start, prefs)) rows.push({ prescriptionId: p.id, scheduledFor: zonedToUtc(tz, ymd(d), dose.time) });
    }
  }
  if (rows.length) await db.medicineReminder.createMany({ data: rows, skipDuplicates: true });
  await db.medicineReminder.updateMany({
    where: { status: 'pending', scheduledFor: { lt: new Date(Date.now() - MISSED_AFTER_MS) }, prescription: { userId } },
    data: { status: 'missed' },
  });
}

/**
 * Upcoming doses follow the schedule as it is now: today's and later reminders that were not answered are made
 * again (for some medicines, or all of them); answers (taken, skipped) are always kept.
 */
export async function refreshReminders(userId: string, tz: string, db: Db = prisma, prescriptionIds?: string[]) {
  const today = localParts(tz).date;
  await db.medicineReminder.deleteMany({
    where: {
      status: { in: ['pending', 'missed'] },
      scheduledFor: { gte: zonedToUtc(tz, today, '00:00') },
      prescription: { userId, ...(prescriptionIds && { id: { in: prescriptionIds } }) },
    },
  });
  await ensureReminders(userId, tz, today, ymd(addDays(dateOnly(today), DAYS_AHEAD - 1)), db);
}

// ───────────── Prescriptions (the person's own medicines) ─────────────

medicineRouter.get(
  '/medicine/prescriptions',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const { tz } = await timingOf(userId);
    const today = localParts(tz).date;
    await prisma.userPrescription.updateMany({ where: { userId, status: 'active', endDate: { lt: dateOnly(today) } }, data: { status: 'completed' } });
    const rows = await prisma.userPrescription.findMany({ where: { userId, active: true }, orderBy: { createdAt: 'asc' } });
    res.json(rows.map(rxDto));
  }),
);

medicineRouter.post(
  '/medicine/prescriptions',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const b = prescriptionInput.parse(req.body);
    const { tz } = await timingOf(userId);
    const row = await prisma.$transaction(async (tx) => {
      const created = await tx.userPrescription.create({
        data: {
          userId, name: b.name, doseText: b.doseText, prescribedByNote: b.prescribedByNote ?? null, source: 'manual', status: 'active',
          form: b.form ?? null, strengthText: b.strengthText || null, instructionsText: b.instructionsText || null,
          // From today unless the person chose a start date.
          ...scheduleColumns(b, localParts(tz).date),
        },
      });
      await refreshReminders(userId, tz, tx, [created.id]);
      return tx.userPrescription.findUniqueOrThrow({ where: { id: created.id } });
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
    const userId = req.user!.id;
    const id = z.string().uuid().parse(req.params.id);
    const before = await ownRx(id, userId);
    const b = prescriptionInput.parse(req.body);
    const { tz } = await timingOf(userId);
    const today = localParts(tz).date;
    const row = await prisma.$transaction(async (tx) => {
      const cols = scheduleColumns(b, before.startDate ? ymd(before.startDate) : today);
      // A course that was finished or paused carries on only if the person says so (status); an edit that moves
      // the end into the future makes a completed course active again.
      const status = before.status === 'completed' && (!cols.endDate || ymd(cols.endDate) >= today) ? 'active' : before.status;
      await tx.userPrescription.update({
        where: { id },
        data: {
          name: b.name, doseText: b.doseText, prescribedByNote: b.prescribedByNote ?? null, status,
          ...(b.form !== undefined && { form: b.form }),
          ...(b.strengthText !== undefined && { strengthText: b.strengthText || null }),
          ...(b.instructionsText !== undefined && { instructionsText: b.instructionsText || null }),
          ...cols,
        },
      });
      // Upcoming doses follow the new schedule; past answers are kept.
      await refreshReminders(userId, tz, tx, [id]);
      return tx.userPrescription.findUniqueOrThrow({ where: { id } });
    });
    res.json(rxDto(row));
  }),
);

/** Pause, carry on, or stop a medicine (e.g. "Still taking …?" → Stopped). Past answers are kept. */
medicineRouter.post(
  '/medicine/prescriptions/:id/status',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const id = z.string().uuid().parse(req.params.id);
    const before = await ownRx(id, userId);
    const { status } = z.object({ status: z.enum(['active', 'paused', 'stopped']) }).parse(req.body);
    const { tz } = await timingOf(userId);
    if (status === 'active' && before.endDate && ymd(before.endDate) < localParts(tz).date) {
      throw new HttpError(409, 'This course has finished. Edit its schedule to carry on.', 'course_finished');
    }
    const row = await prisma.$transaction(async (tx) => {
      await tx.userPrescription.update({ where: { id }, data: { status } });
      if (status === 'active') await refreshReminders(userId, tz, tx, [id]);
      else await tx.medicineReminder.deleteMany({ where: { prescriptionId: id, status: 'pending' } });
      return tx.userPrescription.findUniqueOrThrow({ where: { id } });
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

type ReminderWithRx = MedicineReminder & { prescription: UserPrescription };

export function reminderDto(r: ReminderWithRx, tz: string, prefs: TimingPrefs) {
  const p = r.prescription;
  const { date, time } = hm(tz, r.scheduledFor);
  const dose = doseAt(p, date, time, startOf(p, tz), prefs);
  return {
    id: r.id,
    prescriptionId: p.id,
    name: p.name,
    doseText: dose.doseText,
    note: ((p.schedule ?? {}) as Schedule).note ?? null,
    time,
    scheduledFor: r.scheduledFor,
    status: r.status,
    respondedAt: r.respondedAt,
    meal: dose.meal,
    form: p.form,
    strengthText: p.strengthText,
    instructionsText: p.instructionsText,
  };
}

medicineRouter.get(
  '/medicine/today',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const { tz, prefs } = await timingOf(userId);
    const today = localParts(tz).date;
    await ensureReminders(userId, tz, today, today);
    const rows = await prisma.medicineReminder.findMany({
      where: { prescription: { userId, active: true }, scheduledFor: { gte: zonedTime(today, '00:00', tz), lt: zonedTime(ymd(addDays(dateOnly(today), 1)), '00:00', tz) } },
      orderBy: { scheduledFor: 'asc' },
      include: { prescription: true },
    });
    res.json({ date: today, doses: rows.map((r) => reminderDto(r, tz, prefs)) });
  }),
);

/**
 * The doses and prompts ahead, for the phone to schedule its own notifications: doses at the same minute come
 * together (one notification listing them); the prompts are "Last day of … tomorrow" and "Still taking …?".
 */
medicineRouter.get(
  '/medicine/schedule',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const { days } = z.object({ days: z.coerce.number().int().min(1).max(MAX_SCHEDULE_DAYS).default(DAYS_AHEAD) }).parse(req.query);
    const { tz, prefs } = await timingOf(userId);
    const today = localParts(tz).date;
    const to = ymd(addDays(dateOnly(today), days - 1));
    await ensureReminders(userId, tz, today, today); // also marks finished courses completed
    const rx = await prisma.userPrescription.findMany({ where: { userId, active: true, status: 'active' }, orderBy: { createdAt: 'asc' } });
    const now = Date.now();
    type Item = { prescriptionId: string; name: string; doseText: string; meal: string; form: string | null; strengthText: string | null; instructionsText: string | null };
    const groups = new Map<string, { at: Date; date: string; time: string; doses: Item[] }>();
    const prompts: { kind: string; prescriptionId: string; name: string; date: string; time: string; at: Date }[] = [];
    for (const p of rx) {
      const start = startOf(p, tz);
      for (let d = dateOnly(today > start ? today : start); d <= dateOnly(to); d = addDays(d, 1)) {
        const date = ymd(d);
        for (const dose of dosesOn(p, date, start, prefs)) {
          const at = zonedToUtc(tz, date, dose.time);
          if (at.getTime() <= now) continue;
          const key = at.toISOString();
          if (!groups.has(key)) groups.set(key, { at, date, time: dose.time, doses: [] });
          groups.get(key)!.doses.push({
            prescriptionId: p.id, name: p.name, doseText: dose.doseText, meal: dose.meal, form: p.form, strengthText: p.strengthText, instructionsText: p.instructionsText,
          });
        }
      }
      for (const pr of promptsBetween(p, start, today, to)) {
        const time = promptTime(prefs);
        const at = zonedToUtc(tz, pr.date, time);
        if (at.getTime() > now) prompts.push({ kind: pr.kind, prescriptionId: p.id, name: p.name, date: pr.date, time, at });
      }
    }
    res.json({
      timezone: tz,
      from: today,
      to,
      doseTimes: [...groups.values()].sort((a, b) => a.at.getTime() - b.at.getTime()),
      prompts: prompts.sort((a, b) => a.at.getTime() - b.at.getTime()),
    });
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
      include: { prescription: true },
    });
    const { tz, prefs } = await timingOf(userId);
    res.json(reminderDto(updated, tz, prefs));
  }),
);

medicineRouter.get(
  '/medicine/adherence',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const { tz, prefs } = await timingOf(userId);
    const today = localParts(tz).date;
    // This week, Monday → Sunday, in the person's own time zone.
    const dow = (dateOnly(today).getUTCDay() + 6) % 7;
    const monday = ymd(addDays(dateOnly(today), -dow));
    const sunday = ymd(addDays(dateOnly(monday), 6));
    await ensureReminders(userId, tz, monday, today);
    const rows = await prisma.medicineReminder.findMany({
      where: { prescription: { userId }, scheduledFor: { gte: zonedTime(monday, '00:00', tz), lt: zonedTime(ymd(addDays(dateOnly(sunday), 1)), '00:00', tz) } },
      orderBy: { scheduledFor: 'asc' },
      include: { prescription: true },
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
      lastMissed: lastMissed ? reminderDto(lastMissed, tz, prefs) : null,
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
