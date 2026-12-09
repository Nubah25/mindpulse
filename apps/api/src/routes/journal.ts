/**
 * Voice & text journaling (spec §7.2). Text and transcripts are encrypted at rest.
 * Every entry runs through the crisis pipeline before it is saved; a crisis result
 * opens Emergency Support (returned as `supportEvent`) and flags it for review.
 *
 * Voice on the web: the browser transcribes on the device and sends the transcript.
 * Audio is never uploaded from the web portal, so nothing needs deleting later.
 */
import { Router } from 'express';
import { z } from 'zod';
import { normalizeUserText } from '../lib/normalize';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, requireRole } from '../middleware/auth';
import { decrypt, encrypt } from '../lib/crypto';
import { assessText } from '../lib/crisisPipeline';
import { createSupportEvent, pushSupportBackup, type SupportEventDto } from '../lib/support';
import { moodTag, textFeatures } from '../lib/textFeatures';
import { recomputeTodaySafe } from '../risk/engine';
import { emergencyPayload } from './support';

export const journalRouter = Router();
journalRouter.use('/journal', requireAuth, requireRole('patient'));

type Row = { id: string; type: 'text' | 'voice'; text: string | null; transcript: string | null; sentimentScore: number | null; crisisFlag: boolean; createdAt: Date; audioUrl: string | null };

const entryDto = (e: Row) => {
  const body = decrypt(e.type === 'voice' ? e.transcript ?? e.text : e.text ?? e.transcript) ?? '';
  return {
    id: e.id,
    type: e.type,
    text: body,
    mood: moodTag(e.sentimentScore),
    hasAudio: !!e.audioUrl,
    crisisFlag: e.crisisFlag,
    createdAt: e.createdAt,
  };
};

async function saveEntry(userId: string, type: 'text' | 'voice', body: string, source: 'mobile' | 'web') {
  const [assessment, features] = [await assessText(body), textFeatures(body)];
  const crisis = assessment.level === 'crisis';
  let supportEvent: SupportEventDto | null = null;
  const entry = await prisma.$transaction(async (tx) => {
    const e = await tx.journalEntry.create({
      data: {
        userId, type, source, crisisFlag: crisis, ...features,
        ...(type === 'voice' ? { transcript: encrypt(body) } : { text: encrypt(body) }),
      },
    });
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

journalRouter.post(
  '/journal/text',
  asyncHandler(async (req, res) => {
    const { text, source } = z.object({ text: z.string().transform(normalizeUserText).pipe(z.string().min(1).max(8000)), source: sourceSchema }).parse(req.body);
    res.status(201).json(await saveEntry(req.user!.id, 'text', text, source));
  }),
);

journalRouter.post(
  '/journal/voice',
  asyncHandler(async (req, res) => {
    const { transcript, source } = z
      .object({
        transcript: z.string().transform(normalizeUserText).pipe(z.string().min(1, 'We could not hear anything — try again or use Text').max(8000)),
        durationSec: z.number().min(0).max(120).optional(),
        source: sourceSchema,
      })
      .parse(req.body);
    res.status(201).json(await saveEntry(req.user!.id, 'voice', transcript, source));
  }),
);

journalRouter.get(
  '/journal',
  asyncHandler(async (req, res) => {
    const { limit } = z.object({ limit: z.coerce.number().int().min(1).max(100).default(20) }).parse(req.query);
    const rows = await prisma.journalEntry.findMany({
      where: { userId: req.user!.id, deletedAt: null },
      orderBy: { createdAt: 'desc' },
      take: limit,
      select: { id: true, type: true, text: true, transcript: true, sentimentScore: true, crisisFlag: true, createdAt: true, audioUrl: true },
    });
    res.json(rows.map(entryDto));
  }),
);

journalRouter.delete(
  '/journal/:id',
  asyncHandler(async (req, res) => {
    const id = z.string().uuid().parse(req.params.id);
    const e = await prisma.journalEntry.findUnique({ where: { id } });
    if (!e || e.userId !== req.user!.id || e.deletedAt) throw new HttpError(404, 'Entry not found', 'not_found');
    // Soft delete, and drop the content straight away.
    await prisma.journalEntry.update({ where: { id }, data: { deletedAt: new Date(), text: null, transcript: null, summary: null, audioUrl: null } });
    res.status(204).end();
  }),
);
