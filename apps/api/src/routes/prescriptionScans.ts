/**
 * Prescription scans: the patient photographs a prescription from their own doctor; MindPulse reads it (Gemini,
 * server-side) and shows what it read; the patient checks, edits and confirms each medicine.
 *
 * - The patient confirms; the app never decides. A scan creates NO medicine and NO reminder until
 *   POST …/confirm, and confirm is refused while any flagged field is unchecked.
 * - Only the owner can see a scan, its photos or what was read. Everyone else (other patients, admins,
 *   pharmacists) gets 404. There is no staff endpoint for any of it.
 * - Never logged: photos, signed links, medicine names, what was read.
 *
 * Also here: GET/PUT /me/medicine-settings (daily times, meal offsets, keep photos, scan consent).
 */
import { createHash, randomBytes, randomUUID } from 'crypto';
import { Router, type NextFunction, type Request, type Response } from 'express';
import jwt from 'jsonwebtoken';
import multer from 'multer';
import { z } from 'zod';
import { waitUntil } from '@vercel/functions';
import { Prisma, type PrescriptionScan } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, patientOnly } from '../middleware/auth';
import { decrypt, encrypt } from '../lib/crypto';
import { env } from '../lib/env';
import { storage, deleteStored } from '../lib/storage';
import { notifyUser } from '../lib/realtime';
import { notifyUser as pushToUser } from '../lib/push';
import { refreshReminders, timingOf } from './medicine';
import { localParts, dateOnly, ymd } from '../lib/time';
import { cleanFile, pdfPageCount, RX_EXT, sniff, type RxMime } from '../lib/rxFiles';
import { buildExtraction, getReader, readingSchema, type DraftField, type Extraction } from '../lib/rxReader';
import {
  FORMS, dailyTimesOf, dailyTimesSchema, doseMissing, endDateOf, mealOffsetsOf, mealOffsetsSchema, phasesSchema, type Phase,
} from '../lib/rxSchedule';

export const prescriptionScanRouter = Router();

/** Vercel accepts at most 4.5 MB per request; all pages of one scan travel together. */
export const MAX_SCAN_BYTES = 4 * 1024 * 1024;
export const MAX_PAGES = 3;
/** One reading (both tries) must finish well inside the 60 s serverless limit. */
const READ_BUDGET_MS = 50_000;
/** A scan still "processing" after this long was cut off (the function stopped): read it again. */
const STUCK_AFTER_MS = 90_000;
const MAX_ATTEMPTS = 3;

const guard = [requireAuth, patientOnly];
const noStore = (_req: Request, res: Response, next: NextFunction) => {
  res.set('Cache-Control', 'private, no-store');
  next();
};

async function ownScan(id: string, userId: string) {
  const parsed = z.string().uuid().safeParse(id);
  const scan = parsed.success ? await prisma.prescriptionScan.findUnique({ where: { id: parsed.data } }) : null;
  // Someone else's scan, or a discarded one: the same answer as no scan at all.
  if (!scan || scan.userId !== userId || scan.status === 'discarded') throw new HttpError(404, 'Not found', 'not_found');
  return scan;
}

const extractionOf = (s: PrescriptionScan): Extraction | null => (s.extraction ? (JSON.parse(decrypt(s.extraction)) as Extraction) : null);

function scanDto(s: PrescriptionScan, withDraft = false) {
  const ex = withDraft && s.status === 'needs_review' ? extractionOf(s) : null;
  return {
    id: s.id,
    status: s.status,
    errorCode: s.errorCode,
    pages: s.imageKeys.length,
    photosDeleted: !!s.imageDeletedAt,
    /** When the photo of a scan that was never checked is deleted (null when that doesn't apply). */
    photoExpiresAt: photoExpiresAt(s),
    doctorName: s.doctorNameNote,
    prescribedOn: s.prescribedOn ? ymd(s.prescribedOn) : null,
    createdAt: s.createdAt,
    confirmedAt: s.confirmedAt,
    draft: ex && {
      doctorName: ex.doctorName,
      dateWritten: ex.dateWritten,
      prescribedOn: ex.prescribedOn,
      unreadableLines: ex.unreadableLines,
      medicines: ex.medicines.map(({ written: _w, ...m }) => m),
    },
  };
}

// ───────────── reading (runs after the upload has answered) ─────────────

/** In-flight readings, so tests (and only tests) can wait for them. */
export const scanJobs = new Set<Promise<void>>();

function runInBackground(scanId: string) {
  // Anything unexpected (storage, database) ends the scan as failed rather than leaving it "processing".
  // The error itself is not logged: it can carry what was read.
  const job = processScan(scanId).catch(async () => {
    const s = await prisma.prescriptionScan.findUnique({ where: { id: scanId }, select: { userId: true } }).catch(() => null);
    if (s && (await failScan(scanId, 'internal').catch(() => 0))) notifyUser(s.userId, 'medicine');
  });
  scanJobs.add(job);
  void job.finally(() => scanJobs.delete(job));
  waitUntil(job); // keeps a serverless function alive until it finishes; a plain promise elsewhere
}

async function failScan(id: string, errorCode: string) {
  const r = await prisma.prescriptionScan.updateMany({ where: { id, status: 'processing' }, data: { status: 'failed', errorCode } });
  return r.count;
}

/**
 * Reads one scan: claims it, sends its pages to the reader (one retry on invalid output), validates, proposes
 * schedules, and leaves it in needs_review. Never creates medicines or reminders.
 */
export async function processScan(scanId: string): Promise<void> {
  const scan = await prisma.prescriptionScan.findUnique({ where: { id: scanId } });
  if (!scan || scan.status !== 'processing') return;
  if (scan.attempts >= MAX_ATTEMPTS) {
    if (await failScan(scanId, 'timeout')) notifyUser(scan.userId, 'medicine');
    return;
  }
  // Claim it: two overlapping runs (a GET finding it stuck while the first is still going) never both read.
  const claimed = await prisma.prescriptionScan.updateMany({ where: { id: scanId, status: 'processing', attempts: scan.attempts }, data: { attempts: { increment: 1 } } });
  if (claimed.count !== 1) return;

  const done = () => notifyUser(scan.userId, 'medicine'); // the patient's other screens refresh
  const reader = getReader();
  if (!reader) {
    await failScan(scanId, 'reader_unavailable');
    return void done();
  }
  const pages: { mime: string; data: Buffer }[] = [];
  for (const [i, key] of scan.imageKeys.entries()) {
    const data = await storage().get(key);
    if (!data) {
      await failScan(scanId, 'image_missing');
      return void done();
    }
    pages.push({ mime: scan.imageMimes[i], data });
  }

  const deadline = Date.now() + READ_BUDGET_MS;
  let reading: z.infer<typeof readingSchema> | null = null;
  let model: string | null = null;
  let modelVersion: string | null = null;
  let errorCode = 'invalid_output';
  for (let attempt = 0; attempt < 2 && !reading; attempt++) {
    const left = deadline - Date.now();
    if (left < 5_000) {
      errorCode = 'timeout';
      break;
    }
    try {
      const r = await reader.read(pages, AbortSignal.timeout(left));
      model = r.model;
      modelVersion = r.modelVersion;
      const v = readingSchema.safeParse(r.json);
      if (v.success) reading = v.data;
      else errorCode = 'invalid_output';
    } catch {
      errorCode = 'reader_error'; // the reason is not logged: it can echo what was sent
    }
  }

  if (!reading) {
    await prisma.prescriptionScan.updateMany({ where: { id: scanId, status: 'processing' }, data: { status: 'failed', errorCode, modelName: model, modelVersion } });
    return void done();
  }
  if (!reading.is_prescription || reading.medicines.length === 0) {
    const code = reading.is_prescription ? 'nothing_read' : 'not_prescription';
    await prisma.prescriptionScan.updateMany({ where: { id: scanId, status: 'processing' }, data: { status: 'failed', errorCode: code, modelName: model, modelVersion } });
    return void done();
  }
  const extraction = buildExtraction(reading);
  await prisma.prescriptionScan.updateMany({
    where: { id: scanId, status: 'processing' },
    data: { status: 'needs_review', errorCode: null, extraction: encrypt(JSON.stringify(extraction)), modelName: model, modelVersion },
  });
  done();
}

// ───────────── upload ─────────────

function receivePages(req: Request, res: Response, next: NextFunction) {
  multer({ storage: multer.memoryStorage(), limits: { fileSize: MAX_SCAN_BYTES, files: MAX_PAGES, fields: 4, fieldSize: 1024 } }).array('images', MAX_PAGES)(req, res, (err: unknown) => {
    if (err instanceof multer.MulterError) {
      if (err.code === 'LIMIT_FILE_SIZE') return next(new HttpError(413, 'This photo is too big. Please choose a smaller one.', 'too_large'));
      if (err.code === 'LIMIT_FILE_COUNT' || err.code === 'LIMIT_UNEXPECTED_FILE') return next(new HttpError(400, `Up to ${MAX_PAGES} pages per prescription.`, 'too_many_pages'));
      return next(new HttpError(400, 'The upload could not be read.', 'bad_upload'));
    }
    next(err as Error | undefined);
  });
}

prescriptionScanRouter.post(
  '/medicine/prescription-scans',
  ...guard,
  noStore,
  receivePages,
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const clientScanId = z.string().uuid().parse(req.body?.clientScanId);

    const profile = await prisma.patientProfile.findUnique({ where: { userId }, select: { rxScanConsentAt: true } });
    if (!profile?.rxScanConsentAt) throw new HttpError(403, 'Please agree to how scanning works first.', 'consent_required');

    // A retried upload: the scan it already made, no new files.
    const existing = await prisma.prescriptionScan.findUnique({ where: { userId_clientScanId: { userId, clientScanId } } });
    if (existing && existing.status !== 'discarded') return res.status(200).json(scanDto(existing));
    if (existing) throw new HttpError(409, 'This scan was removed. Please start a new one.', 'scan_discarded');

    const files = (req.files as Express.Multer.File[] | undefined) ?? [];
    if (!files.length) throw new HttpError(400, 'Add a photo of the prescription.', 'no_images');
    if (files.reduce((n, f) => n + f.size, 0) > MAX_SCAN_BYTES) throw new HttpError(413, 'These photos are too big together. Please choose smaller ones.', 'too_large');

    const pages: { mime: RxMime; bytes: Buffer }[] = [];
    let pageCount = 0;
    for (const f of files) {
      const kind = sniff(f.buffer);
      if (kind === 'image/heic') throw new HttpError(415, 'Please choose a JPG or PNG photo, or a PDF.', 'heic_not_supported');
      if (!kind) throw new HttpError(415, 'Please choose a photo (JPG or PNG) or a PDF.', 'unsupported_type');
      pageCount += kind === 'application/pdf' ? Math.max(1, pdfPageCount(f.buffer)) : 1;
      let bytes: Buffer;
      try {
        bytes = cleanFile(f.buffer, kind);
      } catch {
        throw new HttpError(415, 'This file looks damaged. Please try another photo.', 'damaged_file');
      }
      pages.push({ mime: kind, bytes });
    }
    if (pageCount > MAX_PAGES) throw new HttpError(400, `Up to ${MAX_PAGES} pages per prescription.`, 'too_many_pages');

    // Random keys only: never the patient's filename.
    const stored: string[] = [];
    try {
      for (const p of pages) {
        const key = `prescriptions/${userId}/${randomUUID()}.${RX_EXT[p.mime]}`;
        await storage().put(key, p.bytes, { mimeType: p.mime, userId });
        stored.push(key);
      }
      const scan = await prisma.prescriptionScan.create({
        data: {
          userId, clientScanId, imageKeys: stored, imageMimes: pages.map((p) => p.mime),
          imageSha256: pages.map((p) => createHash('sha256').update(p.bytes).digest('hex')), status: 'processing',
        },
      });
      res.status(202).json(scanDto(scan));
      runInBackground(scan.id);
    } catch (e) {
      // No orphans: whatever was stored goes again.
      await Promise.all(stored.map((k) => deleteStored(k)));
      if (e instanceof Prisma.PrismaClientKnownRequestError && e.code === 'P2002') {
        const again = await prisma.prescriptionScan.findUnique({ where: { userId_clientScanId: { userId, clientScanId } } });
        if (again) return res.status(200).json(scanDto(again));
      }
      throw e;
    }
  }),
);

// ───────────── read back ─────────────

prescriptionScanRouter.get(
  '/medicine/prescription-scans',
  ...guard,
  noStore,
  asyncHandler(async (req, res) => {
    const rows = await prisma.prescriptionScan.findMany({ where: { userId: req.user!.id, status: { not: 'discarded' } }, orderBy: { createdAt: 'desc' }, take: 50 });
    res.json(rows.map((s) => scanDto(s)));
  }),
);

prescriptionScanRouter.get(
  '/medicine/prescription-scans/:id',
  ...guard,
  noStore,
  asyncHandler(async (req, res) => {
    let scan = await ownScan(req.params.id, req.user!.id);
    // Cut off mid-reading (a serverless function stopped): read it again, or give up after a few tries.
    if (scan.status === 'processing' && Date.now() - scan.updatedAt.getTime() > STUCK_AFTER_MS) {
      runInBackground(scan.id);
      scan = await prisma.prescriptionScan.findUniqueOrThrow({ where: { id: scan.id } });
    }
    res.json(scanDto(scan, true));
  }),
);

// ───────────── photos (short-lived signed links) ─────────────

const IMAGE_AUDIENCE = 'prescription-image';
const imageSecret = () => `${env.JWT_SECRET}:${IMAGE_AUDIENCE}`;
export const IMAGE_LINK_SECONDS = 10 * 60;

prescriptionScanRouter.get(
  '/medicine/prescription-scans/:id/image-url',
  ...guard,
  noStore,
  asyncHandler(async (req, res) => {
    const scan = await ownScan(req.params.id, req.user!.id);
    const { page } = z.object({ page: z.coerce.number().int().min(1).max(MAX_PAGES).default(1) }).parse(req.query);
    const key = scan.imageKeys[page - 1];
    if (!key || scan.imageDeletedAt) throw new HttpError(404, 'This photo is no longer kept.', 'no_image');
    const exp = Math.floor(Date.now() / 1000) + IMAGE_LINK_SECONDS;
    const token = jwt.sign({ s: scan.id, u: scan.userId, k: key, exp }, imageSecret(), { audience: IMAGE_AUDIENCE, algorithm: 'HS256', noTimestamp: true, jwtid: randomBytes(6).toString('base64url') });
    res.json({
      url: `${req.protocol}://${req.get('host')}/api/v1/medicine/prescription-image/${token}`,
      mimeType: scan.imageMimes[page - 1],
      expiresAt: new Date(exp * 1000).toISOString(),
    });
  }),
);

/** The photo itself, for an <img> that can't send a bearer token. Checked against the database every time. */
prescriptionScanRouter.get(
  '/medicine/prescription-image/:token',
  asyncHandler(async (req, res) => {
    let claims: { s: string; u: string; k: string };
    try {
      claims = jwt.verify(req.params.token, imageSecret(), { audience: IMAGE_AUDIENCE, algorithms: ['HS256'] }) as typeof claims;
    } catch {
      throw new HttpError(404, 'Not found', 'not_found');
    }
    const scan = await prisma.prescriptionScan.findUnique({ where: { id: claims.s } });
    const i = scan ? scan.imageKeys.indexOf(claims.k) : -1;
    if (!scan || scan.userId !== claims.u || i < 0 || scan.imageDeletedAt || scan.status === 'discarded') throw new HttpError(404, 'Not found', 'not_found');
    const bytes = await storage().get(claims.k);
    if (!bytes) throw new HttpError(404, 'Not found', 'not_found');
    // same-site: the web app (and its dev server on another port) may show it; other sites may not.
    res.set({ 'Cache-Control': 'private, no-store', 'Content-Type': scan.imageMimes[i], 'X-Content-Type-Options': 'nosniff', 'Content-Disposition': 'inline', 'Cross-Origin-Resource-Policy': 'same-site' });
    res.send(bytes);
  }),
);

// ───────────── confirm ─────────────

const FIELDS = ['name', 'strength', 'form', 'dose', 'frequency', 'meal', 'duration', 'weekday'] as const;
const YMD = z.string().regex(/^\d{4}-\d{2}-\d{2}$/).refine((s) => !Number.isNaN(Date.parse(`${s}T00:00:00Z`)), 'Use YYYY-MM-DD');

/** One medicine as the patient confirmed it. The same rules as a medicine typed in by hand. */
export const confirmedMedicineSchema = z
  .object({
    /** The review card it came from; absent for a medicine the patient added. */
    draftId: z.string().uuid().optional(),
    name: z.string().trim().min(1).max(120),
    form: z.enum(FORMS).nullable().default(null),
    strengthText: z.string().trim().max(60).default(''),
    doseText: z.string().trim().max(120).default(''),
    instructionsText: z.string().trim().max(240).default(''),
    phases: phasesSchema,
    /** The patient pressed "Looks right". */
    confirmed: z.literal(true),
    /** The flagged fields the patient looked at or changed. */
    checked: z.array(z.enum(FIELDS)).default([]),
  })
  .superRefine((m, ctx) => {
    // A dose must be somewhere: on the medicine, or for every scheduled time.
    if (doseMissing(m.doseText, m.phases as Phase[])) ctx.addIssue({ code: 'custom', message: 'Add the dose as written on the prescription', path: ['doseText'] });
  });

prescriptionScanRouter.post(
  '/medicine/prescription-scans/:id/confirm',
  ...guard,
  noStore,
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const scan = await ownScan(req.params.id, userId);
    if (scan.status === 'confirmed') throw new HttpError(409, 'This prescription is already saved.', 'already_confirmed');
    if (scan.status !== 'needs_review') throw new HttpError(409, 'This prescription is not ready to check yet.', 'not_ready');
    const b = z
      .object({
        medicines: z.array(confirmedMedicineSchema).min(1).max(20),
        startDate: YMD,
        doctorName: z.string().trim().max(200).optional().nullable(),
        prescribedOn: YMD.optional().nullable(),
      })
      .parse(req.body);

    // Every flagged field on every card from the reading must have been looked at.
    const drafts = new Map((extractionOf(scan)?.medicines ?? []).map((m) => [m.id, m]));
    const seen = new Set<string>();
    for (const m of b.medicines) {
      if (!m.draftId) continue;
      const d = drafts.get(m.draftId);
      if (!d || seen.has(m.draftId)) throw new HttpError(400, 'A medicine on this list was not part of the reading.', 'unknown_draft');
      seen.add(m.draftId);
      const unchecked = d.flags.filter((f: DraftField) => !m.checked.includes(f));
      if (unchecked.length) throw new HttpError(422, 'Please check the highlighted details first.', 'unchecked_fields', { draftId: m.draftId, fields: unchecked });
    }

    const tz = (await prisma.patientProfile.findUnique({ where: { userId }, select: { timezone: true } }))?.timezone || 'Asia/Dhaka';
    const created = await prisma.$transaction(async (tx) => {
      const claimed = await tx.prescriptionScan.updateMany({
        where: { id: scan.id, status: 'needs_review' },
        data: { status: 'confirmed', confirmedAt: new Date(), doctorNameNote: b.doctorName || null, prescribedOn: b.prescribedOn ? dateOnly(b.prescribedOn) : null },
      });
      if (claimed.count !== 1) throw new HttpError(409, 'This prescription is already saved.', 'already_confirmed');
      const rows = [];
      for (const m of b.medicines) {
        const end = endDateOf(m.phases as Phase[], b.startDate);
        rows.push(
          await tx.userPrescription.create({
            data: {
              userId, source: 'scan', scanId: scan.id, name: m.name, form: m.form, strengthText: m.strengthText || null, doseText: m.doseText,
              instructionsText: m.instructionsText || null, phases: m.phases as Prisma.InputJsonValue, startDate: dateOnly(b.startDate),
              endDate: end ? dateOnly(end) : null, status: 'active', prescribedByNote: b.doctorName || null,
              // The legacy schedule carries no clock times: scanned medicines are timed from their phases.
              schedule: { times: [], note: m.instructionsText || null },
            },
            select: { id: true, name: true, startDate: true, endDate: true },
          }),
        );
      }
      // The reminders, in the same transaction: nothing is set until the patient confirmed, and then all of it is.
      await refreshReminders(userId, tz, tx, rows.map((r) => r.id));
      return rows;
    });

    // Photos not to be kept: removed now that the scan is saved.
    const profile = await prisma.patientProfile.findUnique({ where: { userId }, select: { keepPrescriptionPhotos: true } });
    if (profile && !profile.keepPrescriptionPhotos) await removePhotos(scan.id, scan.imageKeys);

    const after = await prisma.prescriptionScan.findUniqueOrThrow({ where: { id: scan.id } });
    res.status(201).json({
      scan: scanDto(after),
      medicines: created.map((r) => ({ id: r.id, name: r.name, startDate: r.startDate ? ymd(r.startDate) : null, endDate: r.endDate ? ymd(r.endDate) : null })),
      today: localParts(tz).date,
    });
  }),
);

// ───────────── delete ─────────────

async function removePhotos(scanId: string, keys: string[]) {
  await Promise.all(keys.map((k) => deleteStored(k)));
  await prisma.prescriptionScan.update({ where: { id: scanId }, data: { imageKeys: [], imageMimes: [], imageSha256: [], imageDeletedAt: new Date() } });
}

/** Removes the photo(s); the medicines and what was read stay. */
prescriptionScanRouter.delete(
  '/medicine/prescription-scans/:id/images',
  ...guard,
  noStore,
  asyncHandler(async (req, res) => {
    const scan = await ownScan(req.params.id, req.user!.id);
    await removePhotos(scan.id, scan.imageKeys);
    res.status(204).end();
  }),
);

/**
 * Discards a scan and its photos. For a saved (confirmed) scan the patient chooses what happens to its
 * medicines: ?stopMedicines=true stops them (no more reminders; past answers kept), false keeps them.
 */
prescriptionScanRouter.delete(
  '/medicine/prescription-scans/:id',
  ...guard,
  noStore,
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const scan = await ownScan(req.params.id, userId);
    const { stopMedicines } = z.object({ stopMedicines: z.enum(['true', 'false']).optional() }).parse(req.query);
    if (scan.status === 'confirmed' && stopMedicines === undefined) {
      throw new HttpError(400, 'Choose whether to also stop the medicines from this prescription.', 'choose_stop_medicines');
    }
    await Promise.all(scan.imageKeys.map((k) => deleteStored(k)));
    await prisma.$transaction(async (tx) => {
      if (stopMedicines === 'true') {
        const meds = await tx.userPrescription.findMany({ where: { scanId: scan.id, userId }, select: { id: true } });
        await tx.medicineReminder.deleteMany({ where: { prescriptionId: { in: meds.map((m) => m.id) }, status: 'pending' } });
        await tx.userPrescription.updateMany({ where: { scanId: scan.id, userId }, data: { status: 'stopped', active: false } });
      }
      await tx.prescriptionScan.update({
        where: { id: scan.id },
        data: { status: 'discarded', extraction: null, imageKeys: [], imageMimes: [], imageSha256: [], imageDeletedAt: scan.imageDeletedAt ?? new Date() },
      });
    });
    res.status(204).end();
  }),
);

// ───────────── medicine settings ─────────────

async function settingsOf(userId: string) {
  const p = await prisma.patientProfile.findUnique({
    where: { userId },
    select: { medDailyTimes: true, medMealOffsets: true, wakeTime: true, bedtime: true, keepPrescriptionPhotos: true, rxScanConsentAt: true, medTimesCheckedAt: true },
  });
  if (!p) throw new HttpError(404, 'Not found', 'not_found');
  return {
    dailyTimes: dailyTimesOf(p),
    mealOffsets: mealOffsetsOf(p),
    keepPrescriptionPhotos: p.keepPrescriptionPhotos,
    scanConsentAt: p.rxScanConsentAt,
    timesCheckedAt: p.medTimesCheckedAt,
  };
}

prescriptionScanRouter.get(
  '/me/medicine-settings',
  ...guard,
  asyncHandler(async (req, res) => {
    res.json(await settingsOf(req.user!.id));
  }),
);

prescriptionScanRouter.put(
  '/me/medicine-settings',
  ...guard,
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const b = z
      .object({
        dailyTimes: dailyTimesSchema.optional(),
        mealOffsets: mealOffsetsSchema.optional(),
        keepPrescriptionPhotos: z.boolean().optional(),
        /** true: agree to send prescription photos to Gemini for reading; false: withdraw. */
        scanConsent: z.boolean().optional(),
        /** The patient looked at their daily times (asked once, the first time a scan is saved). */
        timesChecked: z.literal(true).optional(),
      })
      .strict()
      .parse(req.body);
    const current = await prisma.patientProfile.findUnique({ where: { userId }, select: { rxScanConsentAt: true } });
    if (!current) throw new HttpError(404, 'Not found', 'not_found');
    const retime = !!(b.dailyTimes || b.mealOffsets);
    await prisma.patientProfile.update({
      where: { userId },
      data: {
        ...(b.dailyTimes && { medDailyTimes: b.dailyTimes }),
        ...(b.mealOffsets && { medMealOffsets: b.mealOffsets }),
        ...(b.keepPrescriptionPhotos !== undefined && { keepPrescriptionPhotos: b.keepPrescriptionPhotos }),
        ...(b.scanConsent === true && !current.rxScanConsentAt && { rxScanConsentAt: new Date() }),
        ...(b.scanConsent === false && { rxScanConsentAt: null }),
        ...(b.timesChecked && { medTimesCheckedAt: new Date() }),
      },
    });
    // New daily times or meal offsets: upcoming reminders move with them (answers are kept).
    if (retime) await refreshReminders(userId, (await timingOf(userId)).tz);
    res.json(await settingsOf(userId));
  }),
);

// ───────────── photos of scans that were never checked ─────────────

export const UNCHECKED_PHOTO_DAYS = 30;
export const PHOTO_NOTICE_DAYS = 3;
const DAY_MS = 86_400_000;

/** A scan left "ready to check" or "couldn't read" keeps its photo for 30 days; then the photo is deleted. */
export function photoExpiresAt(s: Pick<PrescriptionScan, 'status' | 'createdAt' | 'imageDeletedAt' | 'imageKeys'>): Date | null {
  if ((s.status !== 'needs_review' && s.status !== 'failed') || s.imageDeletedAt || s.imageKeys.length === 0) return null;
  return new Date(s.createdAt.getTime() + UNCHECKED_PHOTO_DAYS * DAY_MS);
}

const PHOTO_NOTICE = {
  en: { title: 'A prescription photo will be deleted soon', body: "You haven't checked a scanned prescription. Its photo will be deleted within 3 days. Open Medicine to check it." },
  bn: { title: 'একটি প্রেসক্রিপশনের ছবি শিগগিরই মুছে যাবে', body: 'একটি স্ক্যান করা প্রেসক্রিপশন এখনো দেখা হয়নি। ৩ দিনের মধ্যে এর ছবি মুছে যাবে। দেখতে ওষুধ অংশটি খুলুন।' },
};

/**
 * Daily (the cron endpoint and the job runner): deletes the photos of scans that were never checked within 30 days,
 * and 3 days before tells the patient (a push, in their language; never what the prescription says). The app also
 * shows the date on the scan. Each scan is noticed once (cleanupNoticeAt), so a missed day only delays the notice.
 * What was read stays until the patient discards the scan; only the photo goes.
 */
export async function runScanPhotoCleanup(now = new Date()) {
  const statuses = { in: ['needs_review', 'failed'] as PrescriptionScan['status'][] };
  const expired = new Date(now.getTime() - UNCHECKED_PHOTO_DAYS * DAY_MS);
  const due = await prisma.prescriptionScan.findMany({
    where: {
      status: statuses, imageDeletedAt: null, cleanupNoticeAt: null, NOT: { imageKeys: { isEmpty: true } },
      createdAt: { lte: new Date(now.getTime() - (UNCHECKED_PHOTO_DAYS - PHOTO_NOTICE_DAYS) * DAY_MS), gt: expired },
    },
    select: { id: true, userId: true, user: { select: { profile: { select: { language: true } } } } },
  });
  const told = new Set<string>();
  for (const d of due) {
    if (told.has(d.userId)) continue; // one push per person, however many scans
    told.add(d.userId);
    const words = d.user.profile?.language === 'bn' ? PHOTO_NOTICE.bn : PHOTO_NOTICE.en;
    await pushToUser(d.userId, { ...words, data: { type: 'prescription_photo_expiring' } });
  }
  if (due.length) await prisma.prescriptionScan.updateMany({ where: { id: { in: due.map((d) => d.id) } }, data: { cleanupNoticeAt: now } });
  const old = await prisma.prescriptionScan.findMany({
    where: { status: statuses, imageDeletedAt: null, createdAt: { lte: expired } },
    select: { id: true, imageKeys: true },
  });
  for (const sc of old) await removePhotos(sc.id, sc.imageKeys);
  return { noticed: told.size, deleted: old.length };
}
