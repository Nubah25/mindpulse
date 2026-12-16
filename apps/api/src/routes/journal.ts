/**
 * The journal (spec §7.2, as changed by the voice-journal update; see docs/voice-journal.md).
 *
 * Text entries: encrypted at rest, crisis-checked before saving, as before.
 * Voice entries: the patient's own recording, kept byte for byte until they delete it. A recording is never
 * transcribed, summarised or sent to any outside service, so nothing can check it for crisis words: the apps show
 * "Get support now" on every voice screen instead, the optional typed title is crisis-checked, and the lowest mood
 * face offers the comfort card. Voice entries never enter the staff moderation queue.
 */
import { randomUUID } from 'crypto';
import { Router, type Request, type Response, type NextFunction } from 'express';
import multer from 'multer';
import { Prisma, type JournalEntry } from '@prisma/client';
import { z } from 'zod';
import { normalizeUserText } from '../lib/normalize';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, requireRole } from '../middleware/auth';
import { decrypt, encrypt, sha256Bytes } from '../lib/crypto';
import { assessText } from '../lib/crisisPipeline';
import { createSupportEvent, pushSupportBackup, type SupportEventDto } from '../lib/support';
import { moodTag, textFeatures, type MoodTag } from '../lib/textFeatures';
import { recomputeTodaySafe } from '../risk/engine';
import { emergencyPayload } from './support';
import { env } from '../lib/env';
import { cleanWaveform, makePlaybackCopy, needsPlaybackCopy, sniffAudio } from '../lib/audio';
import { deleteStored, retryStorageDeletions, storage } from '../lib/storage';
import { AUDIO_LINK_SECONDS, signAudioToken, verifyAudioToken } from '../lib/audioUrl';

export const journalRouter = Router();
journalRouter.use('/journal', requireAuth, requireRole('patient'));

const maxSeconds = () => env.VOICE_JOURNAL_MAX_SECONDS;
/** Generous for any normal voice codec (≈256 kbps), and under Vercel's 4.5 MB request limit. */
const maxBytes = () => Math.min(4 * 1024 * 1024, maxSeconds() * 32_000 + 512 * 1024);

/** A voice entry's mood face (1–5) as the list's calm / okay / low label. */
const feelingTag = (f: number | null): MoodTag => (f == null ? 'okay' : f <= 2 ? 'low' : f === 3 ? 'okay' : 'calm');
const mimeOfKey = (key: string) => (key.endsWith('.webm') ? 'audio/webm' : key.endsWith('.ogg') ? 'audio/ogg' : 'audio/mp4');

export function entryDto(e: JournalEntry) {
  const voice = e.type === 'voice';
  const status = voice ? e.audioStatus ?? 'missing' : null;
  // Voice notes have no words. An older voice entry whose audio wasn't kept still shows its text: it's the
  // patient's only copy.
  const text = !voice ? decrypt(e.text ?? e.transcript) ?? '' : status === 'missing' ? decrypt(e.transcript ?? e.text) ?? '' : '';
  return {
    id: e.id,
    type: e.type,
    text,
    title: decrypt(e.title),
    mood: voice ? feelingTag(e.mood) : moodTag(e.sentimentScore),
    feeling: e.mood,
    hasAudio: status === 'ready',
    audioStatus: status,
    audioMime: voice ? e.audioMime : null,
    durationMs: e.audioDurationMs,
    waveform: (e.waveform as number[] | null) ?? null,
    recordedAt: e.recordedAt,
    clientEntryId: e.clientEntryId,
    crisisFlag: e.crisisFlag,
    createdAt: e.createdAt,
  };
}

async function textEntry(userId: string, body: string, source: 'mobile' | 'web') {
  const [assessment, features] = [await assessText(body), textFeatures(body)];
  const crisis = assessment.level === 'crisis';
  let supportEvent: SupportEventDto | null = null;
  const entry = await prisma.$transaction(async (tx) => {
    const e = await tx.journalEntry.create({ data: { userId, type: 'text', source, crisisFlag: crisis, ...features, text: encrypt(body) } });
    if (crisis) {
      supportEvent = await createSupportEvent(tx, userId, { level: 'emergency', trigger: 'crisis_words' }, { source: 'journal', entryId: e.id });
      await tx.moderationFlag.create({ data: { userId, sourceType: 'journal', sourceId: e.id, reason: 'crisis' } });
    }
    return e;
  });
  pushSupportBackup(userId, supportEvent);
  await recomputeTodaySafe(userId);
  return {
    entry: entryDto(entry),
    riskLevel: assessment.level,
    supportEvent,
    support: crisis || assessment.level === 'concern' ? await emergencyPayload(userId) : null,
  };
}

const sourceSchema = z.enum(['mobile', 'web']).default('web');
const titleSchema = z
  .string()
  .transform(normalizeUserText)
  .pipe(z.string().max(80, 'A title can be up to 80 characters'))
  .transform((t) => t || null);

journalRouter.post(
  '/journal/text',
  asyncHandler(async (req, res) => {
    const { text, source } = z.object({ text: z.string().transform(normalizeUserText).pipe(z.string().min(1).max(8000)), source: sourceSchema }).parse(req.body);
    res.status(201).json(await textEntry(req.user!.id, text, source));
  }),
);

journalRouter.get('/journal/settings', (_req, res) => res.json({ maxSeconds: maxSeconds() }));

/** multipart/form-data with the recording in `audio`; a too-big file is a clear 413. */
function receiveAudio(req: Request, res: Response, next: NextFunction) {
  if (req.is('application/json')) {
    // Apps from before this update send a transcript. Voice notes are recordings now.
    return next(new HttpError(410, 'Update MindPulse to save voice notes as recordings.', 'update_app'));
  }
  multer({ storage: multer.memoryStorage(), limits: { fileSize: maxBytes(), files: 1, fields: 12, fieldSize: 16 * 1024 } }).single('audio')(req, res, (err: unknown) => {
    if (err instanceof multer.MulterError && err.code === 'LIMIT_FILE_SIZE') {
      return next(new HttpError(413, `The recording is too large (up to ${Math.round(maxBytes() / 1024 / 1024)} MB).`, 'too_large'));
    }
    if (err) return next(new HttpError(400, 'The recording could not be read. Please try again.', 'bad_upload'));
    next();
  });
}

const voiceFields = () =>
  z.object({
    clientEntryId: z.string().uuid(),
    durationMs: z.coerce
      .number()
      .int()
      .min(300, 'The recording is too short')
      .max(maxSeconds() * 1000 + 1000, `A voice note can be up to ${maxSeconds()} seconds`),
    recordedAt: z.coerce.date().refine((d) => d.getTime() <= Date.now() + 5 * 60_000, 'recordedAt is in the future'),
    sha256: z.string().regex(/^[0-9a-f]{64}$/i).transform((s) => s.toLowerCase()),
    title: titleSchema.optional(),
    mood: z.coerce.number().int().min(1).max(5).optional(),
    waveform: z.string().max(8000).optional(),
    source: sourceSchema,
  });

journalRouter.post(
  '/journal/voice',
  receiveAudio,
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const secs = Number(req.body?.durationMs) / 1000;
    if (secs > maxSeconds() + 1) throw new HttpError(400, `A voice note can be up to ${maxSeconds()} seconds.`, 'too_long');
    const f = voiceFields().parse(req.body);
    const audio = req.file?.buffer;
    if (!audio?.length) throw new HttpError(400, 'Add the recording', 'no_audio');
    const kind = sniffAudio(audio);
    if (!kind) throw new HttpError(415, "That doesn't look like a voice recording (M4A, WebM or Ogg).", 'unsupported_audio');

    // A retry of an upload that already arrived: the same entry, not a second one.
    const existing = await prisma.journalEntry.findUnique({ where: { userId_clientEntryId: { userId, clientEntryId: f.clientEntryId } } });
    if (existing) return res.status(200).json({ entry: entryDto(existing), riskLevel: 'none', supportEvent: null, support: null });

    if (sha256Bytes(audio) !== f.sha256) throw new HttpError(422, "The recording didn't arrive intact. Please try again.", 'checksum_mismatch');
    const key = `journal/${userId}/${randomUUID()}.${kind.ext}`;
    await storage().put(key, audio, { mimeType: kind.mime, userId });
    // Read it back: what we keep must be exactly what was recorded.
    const kept = await storage().get(key).catch(() => null);
    if (!kept || sha256Bytes(kept) !== f.sha256) {
      await deleteStored(key);
      throw new HttpError(422, "The recording didn't arrive intact. Please try again.", 'checksum_mismatch');
    }

    // Only the typed title can be checked for crisis words; the recording never is.
    const assessment = f.title ? await assessText(f.title) : null;
    const crisis = assessment?.level === 'crisis';
    let entry: JournalEntry;
    try {
      entry = await prisma.journalEntry.create({
        data: {
          userId, type: 'voice', source: f.source, crisisFlag: crisis,
          title: encrypt(f.title ?? null), mood: f.mood ?? null,
          audioKey: key, audioMime: kind.mime, audioSizeBytes: audio.length, audioDurationMs: f.durationMs, audioSha256: f.sha256,
          audioStatus: 'ready', waveform: cleanWaveform(f.waveform) ?? Prisma.DbNull, clientEntryId: f.clientEntryId, recordedAt: f.recordedAt,
        },
      });
    } catch (e) {
      await deleteStored(key); // never a file without an entry
      if (e instanceof Prisma.PrismaClientKnownRequestError && e.code === 'P2002') {
        const dup = await prisma.journalEntry.findUniqueOrThrow({ where: { userId_clientEntryId: { userId, clientEntryId: f.clientEntryId } } });
        return res.status(200).json({ entry: entryDto(dup), riskLevel: 'none', supportEvent: null, support: null });
      }
      throw e;
    }

    let supportEvent: SupportEventDto | null = null;
    try {
      if (crisis) supportEvent = await createSupportEvent(prisma, userId, { level: 'emergency', trigger: 'crisis_words' }, { source: 'journal_title', entryId: entry.id });
      // The lowest mood face: the comfort card, after the note is safely saved.
      else if (f.mood === 1) supportEvent = await createSupportEvent(prisma, userId, { level: 'comfort', trigger: 'voice_low_mood' }, { source: 'journal', entryId: entry.id });
    } catch {
      /* support is offered again by the apps' Get support now button; the note is saved either way */
    }
    pushSupportBackup(userId, supportEvent);

    if (needsPlaybackCopy(audio, kind)) {
      const copy = await makePlaybackCopy(audio, kind);
      if (copy) {
        const pkey = `journal/${userId}/${randomUUID()}.${copy.kind.ext}`;
        try {
          await storage().put(pkey, copy.bytes, { mimeType: copy.kind.mime, userId });
          entry = await prisma.journalEntry.update({ where: { id: entry.id }, data: { audioPlaybackKey: pkey } });
        } catch {
          await deleteStored(pkey);
        }
      }
    }
    await recomputeTodaySafe(userId);
    res.status(201).json({
      entry: entryDto(entry),
      riskLevel: assessment?.level ?? 'none',
      supportEvent,
      support: supportEvent ? await emergencyPayload(userId) : null,
    });
  }),
);

journalRouter.get(
  '/journal',
  asyncHandler(async (req, res) => {
    const q = z
      .object({
        limit: z.coerce.number().int().min(1).max(100).default(20),
        type: z.enum(['all', 'text', 'voice']).default('all'),
        cursor: z.string().uuid().optional(),
      })
      .parse(req.query);
    const userId = req.user!.id;
    const where: Prisma.JournalEntryWhereInput = { userId, deletedAt: null, ...(q.type !== 'all' ? { type: q.type } : {}) };
    if (q.cursor) {
      // The next page: entries after the last one shown (newest first).
      const c = await prisma.journalEntry.findFirst({ where: { id: q.cursor, userId }, select: { createdAt: true, id: true } });
      if (c) where.OR = [{ createdAt: { lt: c.createdAt } }, { createdAt: c.createdAt, id: { lt: c.id } }];
    }
    const rows = await prisma.journalEntry.findMany({ where, orderBy: [{ createdAt: 'desc' }, { id: 'desc' }], take: q.limit });
    res.json(rows.map(entryDto));
  }),
);

async function ownEntry(req: Request) {
  const id = z.string().uuid().safeParse(req.params.id);
  const e = id.success ? await prisma.journalEntry.findUnique({ where: { id: id.data } }) : null;
  if (!e || e.userId !== req.user!.id || e.deletedAt) throw new HttpError(404, 'Entry not found', 'not_found');
  return e;
}

journalRouter.get('/journal/:id', asyncHandler(async (req, res) => res.json(entryDto(await ownEntry(req)))));

journalRouter.patch(
  '/journal/:id',
  asyncHandler(async (req, res) => {
    const e = await ownEntry(req);
    if (e.type !== 'voice') throw new HttpError(400, 'Only voice notes have a title and mood', 'not_voice');
    const body = z.object({ title: titleSchema.nullable().optional(), mood: z.number().int().min(1).max(5).nullable().optional() }).strict().parse(req.body);
    const assessment = body.title ? await assessText(body.title) : null;
    const crisis = assessment?.level === 'crisis';
    const updated = await prisma.journalEntry.update({
      where: { id: e.id },
      data: {
        ...(body.title !== undefined ? { title: encrypt(body.title) } : {}),
        ...(body.mood !== undefined ? { mood: body.mood } : {}),
        ...(crisis ? { crisisFlag: true } : {}),
      },
    });
    let supportEvent: SupportEventDto | null = null;
    if (crisis) {
      supportEvent = await createSupportEvent(prisma, e.userId, { level: 'emergency', trigger: 'crisis_words' }, { source: 'journal_title', entryId: e.id });
      pushSupportBackup(e.userId, supportEvent);
    }
    res.json({ ...entryDto(updated), ...(supportEvent ? { supportEvent } : {}) });
  }),
);

/** A link the player can stream from (about 10 minutes). `original` is the file as recorded (Download). */
journalRouter.get(
  '/journal/:id/audio-url',
  asyncHandler(async (req, res) => {
    const e = await ownEntry(req);
    const { variant } = z.object({ variant: z.enum(['playback', 'original']).default('playback') }).parse(req.query);
    if (e.type !== 'voice' || e.audioStatus !== 'ready' || !e.audioKey) throw new HttpError(404, "This entry's audio isn't available", 'no_audio');
    const key = variant === 'playback' ? e.audioPlaybackKey ?? e.audioKey : e.audioKey;
    const token = signAudioToken({ entryId: e.id, userId: e.userId, key });
    res.set('Cache-Control', 'private, no-store');
    res.json({
      url: `${req.protocol}://${req.get('host')}/api/v1/journal-audio/${token}${variant === 'original' ? '?download=1' : ''}`,
      mimeType: key === e.audioKey ? e.audioMime : mimeOfKey(key),
      expiresAt: new Date(Date.now() + AUDIO_LINK_SECONDS * 1000).toISOString(),
    });
  }),
);

journalRouter.delete(
  '/journal/:id',
  asyncHandler(async (req, res) => {
    const e = await ownEntry(req);
    // Soft delete; the content and every copy of the audio go straight away.
    await prisma.journalEntry.update({
      where: { id: e.id },
      data: {
        deletedAt: new Date(), text: null, transcript: null, summary: null, audioUrl: null, title: null, waveform: Prisma.DbNull,
        audioKey: null, audioPlaybackKey: null, ...(e.type === 'voice' ? { audioStatus: 'deleted' as const } : {}),
      },
    });
    await deleteStored(e.audioKey);
    await deleteStored(e.audioPlaybackKey);
    void retryStorageDeletions().catch(() => undefined);
    res.status(204).end();
  }),
);

// ───────────── Streaming the audio (signed link; no bearer token, so <audio> can use it) ─────────────

export const journalAudioRouter = Router();

/** Parses one `bytes=` range. Null: the whole file; 'bad': unsatisfiable. */
function parseRange(header: string | undefined, size: number): { start: number; end: number } | null | 'bad' {
  if (!header) return null;
  const m = /^bytes=(\d*)-(\d*)$/.exec(header.trim());
  if (!m || (m[1] === '' && m[2] === '')) return 'bad';
  let start: number;
  let end: number;
  if (m[1] === '') {
    start = Math.max(0, size - Number(m[2]));
    end = size - 1;
  } else {
    start = Number(m[1]);
    end = m[2] === '' ? size - 1 : Math.min(Number(m[2]), size - 1);
  }
  return start > end || start >= size ? 'bad' : { start, end };
}

journalAudioRouter.get(
  '/journal-audio/:token',
  asyncHandler(async (req, res) => {
    const v = verifyAudioToken(req.params.token);
    if (!v.ok) throw v.reason === 'expired' ? new HttpError(410, 'This link has expired', 'link_expired') : new HttpError(403, 'Not allowed', 'forbidden');
    const { entryId, userId, key } = v.claims;
    const e = await prisma.journalEntry.findFirst({ where: { id: entryId, userId, deletedAt: null, audioStatus: 'ready' } });
    if (!e || (e.audioKey !== key && e.audioPlaybackKey !== key)) throw new HttpError(404, 'Not found', 'not_found');
    const bytes = await storage().get(key);
    if (!bytes) throw new HttpError(404, 'Not found', 'not_found');

    res.set({
      'Content-Type': key === e.audioKey ? e.audioMime ?? mimeOfKey(key) : mimeOfKey(key),
      'Accept-Ranges': 'bytes',
      'Cache-Control': 'private, no-store',
      'Cross-Origin-Resource-Policy': 'cross-origin',
    });
    if (req.query.download === '1') {
      const day = (e.recordedAt ?? e.createdAt).toISOString().slice(0, 10);
      res.set('Content-Disposition', `attachment; filename="voice-note-${day}.${key.split('.').pop()}"`);
    }
    const range = parseRange(req.header('range'), bytes.length);
    if (range === 'bad') {
      res.set('Content-Range', `bytes */${bytes.length}`);
      return res.status(416).end();
    }
    if (!range) {
      res.set('Content-Length', String(bytes.length));
      return res.status(200).end(bytes);
    }
    res.set({ 'Content-Range': `bytes ${range.start}-${range.end}/${bytes.length}`, 'Content-Length': String(range.end - range.start + 1) });
    res.status(206).end(bytes.subarray(range.start, range.end + 1));
  }),
);

