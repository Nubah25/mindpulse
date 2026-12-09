import { Router } from 'express';
import { z } from 'zod';
import { normalizeUserText } from '../lib/normalize';
import type { Prisma } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth } from '../middleware/auth';
import { decrypt, encrypt } from '../lib/crypto';
import { assessText } from '../lib/crisisPipeline';
import { createSupportEvent, pushSupportBackup, type SupportEventDto } from '../lib/support';
import { isLateNight } from '../scoring';
import { recomputeTodaySafe } from '../risk/engine';
import { emergencyPayload } from './support';

export const gamesRouter = Router();
gamesRouter.use('/games', requireAuth);

/** Games whose free text (worry, reflection, note) goes through the crisis pipeline. */
export const FREE_TEXT_GAMES = new Set(['lantern_drift', 'perspective_lens', 'echoes_of_joy', 'gratitude_constellation']);

/** Game catalogue + admin-editable content (games fetch this at launch and cache it). */
gamesRouter.get(
  '/games',
  asyncHandler(async (_req, res) => {
    const games = await prisma.game.findMany({
      where: { isActive: true },
      orderBy: { createdAt: 'asc' },
      select: { id: true, title: true, titleBn: true, config: true, updatedAt: true },
    });
    res.json(games);
  }),
);

const metricValue = z.union([z.number().finite(), z.string().max(200), z.boolean(), z.array(z.union([z.number(), z.string().max(60)])).max(50)]);

const sessionSchema = z
  .object({
    startedAt: z.coerce.date(),
    endedAt: z.coerce.date().optional(),
    completed: z.boolean(),
    localHour: z.number().int().min(0).max(23),
    metrics: z.record(z.string().max(40), metricValue).refine((m) => Object.keys(m).length <= 40, 'Too many metrics'),
    freeText: z.string().transform(normalizeUserText).pipe(z.string().max(1000)).optional(),
    source: z.enum(['mobile', 'web']).default('mobile'),
  })
  .refine((s) => !s.endedAt || s.endedAt >= s.startedAt, { message: 'endedAt must be after startedAt', path: ['endedAt'] })
  .refine((s) => s.startedAt.getTime() <= Date.now() + 5 * 60_000, { message: 'startedAt is in the future', path: ['startedAt'] });

async function activeGame(id: string) {
  const game = await prisma.game.findUnique({ where: { id } });
  if (!game || !game.isActive) throw new HttpError(404, 'Game not found', 'not_found');
  return game;
}

gamesRouter.post(
  '/games/:id/sessions',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const game = await activeGame(req.params.id);
    const body = sessionSchema.parse(req.body);
    const freeText = FREE_TEXT_GAMES.has(game.id) && body.freeText ? body.freeText : undefined;

    const assessment = freeText ? await assessText(freeText) : null;
    const level = assessment?.level ?? 'none';
    const lateNight = isLateNight(body.localHour);

    let supportEvent: SupportEventDto | null = null;
    const session = await prisma.$transaction(async (tx) => {
      const s = await tx.gameSession.create({
        data: {
          userId, gameId: game.id, startedAt: body.startedAt, endedAt: body.endedAt ?? null, completed: body.completed,
          localHour: body.localHour, metrics: { ...body.metrics, lateNight } as Prisma.InputJsonValue,
          freeText: freeText ? encrypt(freeText) : null, crisisFlag: level === 'crisis', source: body.source,
        },
      });
      if (level === 'crisis') {
        supportEvent = await createSupportEvent(tx, userId, { level: 'emergency', trigger: 'crisis_words' }, { source: 'game', gameId: game.id, sessionId: s.id });
        await tx.moderationFlag.create({ data: { userId, sourceType: 'game', sourceId: s.id, reason: 'crisis' } });
      } else if (level === 'concern') {
        supportEvent = await createSupportEvent(
          tx, userId,
          { level: 'comfort', trigger: lateNight ? 'late_night_distress' : 'crisis_words' },
          { source: 'game', gameId: game.id, sessionId: s.id },
        );
      }
      return s;
    });
    pushSupportBackup(userId, supportEvent);
    await recomputeTodaySafe(userId);

    res.status(201).json({
      session: { id: session.id, gameId: session.gameId, startedAt: session.startedAt, completed: session.completed },
      riskLevel: level,
      supportEvent,
      support: supportEvent ? await emergencyPayload(userId) : null,
    });
  }),
);

gamesRouter.get(
  '/games/:id/sessions',
  asyncHandler(async (req, res) => {
    const game = await activeGame(req.params.id);
    const { limit } = z.object({ limit: z.coerce.number().int().min(1).max(200).default(50) }).parse(req.query);
    const rows = await prisma.gameSession.findMany({
      where: { userId: req.user!.id, gameId: game.id },
      orderBy: { startedAt: 'desc' },
      take: limit,
    });
    res.json(
      rows.map((s) => ({
        id: s.id, startedAt: s.startedAt, endedAt: s.endedAt, completed: s.completed, localHour: s.localHour,
        metrics: s.metrics, freeText: s.freeText ? decrypt(s.freeText) : null, source: s.source,
      })),
    );
  }),
);
