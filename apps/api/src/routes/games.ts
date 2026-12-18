/**
 * The Games section (Echoes of Joy, MindWord, Candy Bloom, Fresh Slash, MoodCanvas).
 *   GET  /games                       active games in hub order: title, colours, modes, "good for", content
 *   GET  /games/:id/config            one game's content, with an ETag (clients cache and re-download only changes)
 *   POST /games/sessions              a batch of sessions (offline queue); idempotent by client id
 *   GET  /games/sessions              the person's history across every game, retired ones labelled
 *   GET  /games/progress              per-game progress, synced between phone and web
 *   PUT  /games/progress/:gameId      save progress (last write wins by the client's timestamp)
 *   GET  /games/settings  PUT         sound, volumes, haptics, per-game options; how many "How do you feel now?"
 *                                     prompts are left today (at most two a day across all games)
 *   POST /games/:id/sessions          one session (older app versions); 410 for a retired game
 *   GET  /games/:id/sessions          one game's sessions
 * Free text a game accepts (Echoes of Joy's reflection) goes through the crisis pipeline. Nothing from the games
 * is ever sent to Gemini.
 */
import { createHash } from 'crypto';
import { Router } from 'express';
import { z } from 'zod';
import type { Game, Prisma } from '@prisma/client';
import { normalizeUserText } from '../lib/normalize';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth } from '../middleware/auth';
import { decrypt, encrypt } from '../lib/crypto';
import { assessText } from '../lib/crisisPipeline';
import { createSupportEvent, pushSupportBackup, type SupportEventDto } from '../lib/support';
import { isLateNight } from '../scoring';
import { recomputeTodaySafe } from '../risk/engine';
import { localParts } from '../lib/time';
import { emergencyPayload } from './support';
import { modeAllowed, modeLabel } from '../lib/games';
import { CANDY_MODES } from '../lib/candyBloom';
import { FRESH_MODES, fivesIn, needsComfort } from '../lib/freshSlash';
import { MINDWORD_CATEGORIES, MINDWORD_DIFFICULTIES } from '../lib/mindword';
import { moodCanvasMetrics, withDesigns } from '../lib/moodCanvas';

export const gamesRouter = Router();
gamesRouter.use('/games', requireAuth);

/** Games whose free text (Echoes of Joy's reflection) goes through the crisis pipeline. */
export const FREE_TEXT_GAMES = new Set(['echoes_of_joy']);

/** "How do you feel now?" after a game: at most this many prompts a day across all games. */
export const FEELING_PROMPTS_PER_DAY = 2;

const RETIRED_MESSAGE = 'This game has been retired. Try one of our new ones!';

const catalogueDto = (g: Game) => ({
  id: g.id, title: g.title, titleBn: g.titleBn, config: g.config, updatedAt: g.updatedAt,
  sortOrder: g.sortOrder, colorTokens: g.colorTokens, thumbnailKey: g.thumbnailKey, modes: g.modes, goodFor: g.goodFor,
});

gamesRouter.get(
  '/games',
  asyncHandler(async (_req, res) => {
    const games = await prisma.game.findMany({ where: { isActive: true }, orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }] });
    res.json(await Promise.all(games.map(async (g) => catalogueDto({ ...g, config: (await gameConfig(g)) as Prisma.JsonValue }))));
  }),
);

/** A game's content as the clients get it: MoodCanvas's also lists its switched-on coloring designs. */
async function gameConfig(g: Game): Promise<unknown> {
  return g.id === 'mood_canvas' ? withDesigns(g.config) : g.config;
}

/** The game if it exists; 410 if it has been retired, 404 if it never existed. */
async function playableGame(id: string) {
  const game = await prisma.game.findUnique({ where: { id } });
  if (!game) throw new HttpError(404, 'Game not found', 'not_found');
  if (!game.isActive) throw new HttpError(410, RETIRED_MESSAGE, 'game_retired');
  return game;
}

gamesRouter.get(
  '/games/:id/config',
  asyncHandler(async (req, res) => {
    const game = await playableGame(req.params.id);
    const config = await gameConfig(game);
    const etag = `"${createHash('sha1').update(JSON.stringify(config)).update(game.updatedAt.toISOString()).digest('base64url')}"`;
    res.set({ ETag: etag, 'Cache-Control': 'private, no-cache' });
    if (req.headers['if-none-match'] === etag) return res.status(304).end();
    res.json({ id: game.id, version: etag.slice(1, -1), updatedAt: game.updatedAt, config });
  }),
);

// ───────────── Sessions ─────────────

/** What the shared game shell adds to every session. */
const shellMetrics = { sessionLengthS: z.number().int().min(0).max(24 * 3600).optional() };

/**
 * The metrics each game may log — checked strictly, so a game can't store anything unexpected. New games add
 * their schema here when they're built.
 */
export const METRIC_SCHEMAS: Record<string, z.ZodTypeAny> = {
  echoes_of_joy: z
    .object({
      ...shellMetrics,
      pairsFound: z.number().int().min(0).max(100),
      mismatches: z.number().int().min(0).max(1000),
      pairsPerMinute: z.number().min(0).max(1000),
      favourite: z.string().max(40).optional(),
      gridSize: z.string().max(10).optional(),
    })
    .strict(),
  mindword: z
    .object({
      ...shellMetrics,
      mode: z.enum(['clue', 'relax', 'review']),
      category: z.enum(MINDWORD_CATEGORIES).optional(),
      difficulty: z.enum(MINDWORD_DIFFICULTIES).optional(),
      wordsAttempted: z.number().int().min(0).max(1000),
      wordsSolved: z.number().int().min(0).max(1000),
      hintsUsed: z.number().int().min(0).max(10_000),
      revealsUsed: z.number().int().min(0).max(1000),
      wrongLettersMean: z.number().min(0).max(26),
      timePerWordMsMean: z.number().min(0).max(24 * 3600 * 1000),
      timePerWordMsStd: z.number().min(0).max(24 * 3600 * 1000),
      wordsSaved: z.number().int().min(0).max(1000),
    })
    .strict()
    .refine((m) => m.wordsSolved <= m.wordsAttempted, { message: 'wordsSolved cannot be more than wordsAttempted', path: ['wordsSolved'] }),
  // One session per garden attempt (Garden Levels), or one per visit (Zen Garden: no level, score or stars).
  candy_bloom: z
    .object({
      ...shellMetrics,
      mode: z.enum(CANDY_MODES),
      levelId: z.number().int().min(1).max(9999).optional(),
      movesUsed: z.number().int().min(0).max(100_000),
      extraMovesUsed: z.number().int().min(0).max(5).optional(),
      score: z.number().int().min(0).max(10_000_000).optional(),
      matches: z.number().int().min(0).max(1_000_000),
      cascadesMax: z.number().int().min(0).max(1000),
      specialsCreated: z.number().int().min(0).max(100_000),
      invalidSwaps: z.number().int().min(0).max(100_000),
      hintsShown: z.number().int().min(0).max(100_000),
      timeBetweenMovesMsMean: z.number().min(0).max(24 * 3600 * 1000),
      timeBetweenMovesMsStd: z.number().min(0).max(24 * 3600 * 1000),
      stars: z.number().int().min(0).max(3).optional(),
      bloomsGrown: z.number().int().min(0).max(10_000_000),
    })
    .strict()
    .refine((m) => (m.mode === 'levels') === (m.levelId !== undefined), { message: 'levelId is for Garden Levels only', path: ['levelId'] })
    .refine((m) => m.mode === 'levels' || (m.score === undefined && m.stars === undefined), { message: 'Zen Garden keeps no score or stars', path: ['score'] }),
  fresh_slash: z
    .object({
      ...shellMetrics,
      mode: z.enum(FRESH_MODES),
      frustrationBefore: z.number().int().min(1).max(5).optional(),
      frustrationAfter: z.number().int().min(1).max(5).optional(),
      frustrationDelta: z.number().int().min(-4).max(4).optional(),
      fruitsSliced: z.number().int().min(0).max(1_000_000),
      fruitsMissed: z.number().int().min(0).max(1_000_000),
      combos: z.number().int().min(0).max(100_000),
      maxCombo: z.number().int().min(0).max(1000),
      swipes: z.number().int().min(0).max(1_000_000),
      meanSwipeSpeedPxS: z.number().min(0).max(1_000_000),
      swipeSpeedStd: z.number().min(0).max(1_000_000),
    })
    .strict()
    .refine((m) => m.mode === 'release' || (m.frustrationBefore === undefined && m.frustrationAfter === undefined), { message: 'Only Release asks how tense you feel', path: ['frustrationBefore'] })
    .refine(
      (m) => m.frustrationDelta === (m.frustrationBefore !== undefined && m.frustrationAfter !== undefined ? m.frustrationAfter - m.frustrationBefore : undefined),
      { message: 'frustrationDelta is after − before (and only when both are answered)', path: ['frustrationDelta'] },
    ),
  // One session per visit to Free Painting or to one coloring page. Never the picture itself.
  mood_canvas: moodCanvasMetrics,
};

const sessionBase = z.object({
  startedAt: z.coerce.date(),
  endedAt: z.coerce.date().optional(),
  completed: z.boolean(),
  localHour: z.number().int().min(0).max(23),
  metrics: z.record(z.string().max(40), z.unknown()).refine((m) => Object.keys(m).length <= 40, 'Too many metrics'),
  freeText: z.string().transform(normalizeUserText).pipe(z.string().max(1000)).optional(),
  mode: z.string().max(30).optional(),
  feelingAfter: z.number().int().min(1).max(5).optional(),
  source: z.enum(['mobile', 'web']).default('mobile'),
});
const checkTimes = <T extends { startedAt: Date; endedAt?: Date }>(s: T, ctx: z.RefinementCtx) => {
  if (s.endedAt && s.endedAt < s.startedAt) ctx.addIssue({ code: 'custom', message: 'endedAt must be after startedAt', path: ['endedAt'] });
  if (s.startedAt.getTime() > Date.now() + 5 * 60_000) ctx.addIssue({ code: 'custom', message: 'startedAt is in the future', path: ['startedAt'] });
};
const singleSchema = sessionBase.superRefine(checkTimes);
const batchItem = sessionBase.extend({ clientId: z.string().uuid(), gameId: z.string().max(40) }).superRefine(checkTimes);
const batchSchema = z.object({ sessions: z.array(batchItem).min(1).max(50) });

type SessionInput = z.infer<typeof sessionBase> & { clientId?: string };

function checkMetrics(gameId: string, metrics: Record<string, unknown>) {
  const schema = METRIC_SCHEMAS[gameId];
  if (!schema) throw new HttpError(400, `No metrics are defined for ${gameId}`, 'validation_error');
  const r = schema.safeParse(metrics);
  if (!r.success) throw new HttpError(400, `Invalid metrics for ${gameId}: ${r.error.issues.map((i) => `${i.path.join('.') || '(root)'} ${i.message}`).join('; ')}`, 'validation_error');
  return r.data as Record<string, unknown>;
}

/** Stores one session (crisis-checking any free text); returns the response fields for it. */
/**
 * Fresh Slash: a 5 after the round that's higher than before, or a second 5 in a day, quietly logs a comfort support
 * event. No push and nothing shown in the game: games stay a calm space, with no pop-up.
 * "A day" here is the last 24 hours.
 */
async function frustrationComfort(tx: Prisma.TransactionClient, userId: string, sessionId: string, m: Record<string, unknown>) {
  const before = typeof m.frustrationBefore === 'number' ? m.frustrationBefore : undefined;
  const after = typeof m.frustrationAfter === 'number' ? m.frustrationAfter : undefined;
  if (before === undefined && after === undefined) return null;
  let fives = fivesIn(m);
  if (fives > 0) {
    const earlier = await tx.gameSession.findMany({
      where: { userId, gameId: 'fresh_slash', mode: 'release', id: { not: sessionId }, createdAt: { gte: new Date(Date.now() - 24 * 3600 * 1000) } },
      select: { metrics: true },
    });
    fives += earlier.reduce((n, e) => n + fivesIn(e.metrics), 0);
  }
  if (!needsComfort(before, after, fives)) return null;
  return createSupportEvent(tx, userId, { level: 'comfort', trigger: 'game_frustration' }, { source: 'game', gameId: 'fresh_slash', sessionId, frustrationBefore: before ?? null, frustrationAfter: after ?? null });
}

async function storeSession(userId: string, game: Game, body: SessionInput) {
  if (!modeAllowed(game.id, body.mode)) throw new HttpError(400, `${body.mode} is no longer offered in ${game.title}`, 'validation_error');
  const metrics = checkMetrics(game.id, body.metrics);
  const freeText = FREE_TEXT_GAMES.has(game.id) && body.freeText ? body.freeText : undefined;
  const assessment = freeText ? await assessText(freeText) : null;
  const level = assessment?.level ?? 'none';
  const lateNight = isLateNight(body.localHour);

  let supportEvent: SupportEventDto | null = null;
  const session = await prisma.$transaction(async (tx) => {
    const s = await tx.gameSession.create({
      data: {
        userId, gameId: game.id, startedAt: body.startedAt, endedAt: body.endedAt ?? null, completed: body.completed,
        localHour: body.localHour, metrics: { ...metrics, lateNight } as Prisma.InputJsonValue,
        freeText: freeText ? encrypt(freeText) : null, crisisFlag: level === 'crisis', source: body.source,
        clientId: body.clientId ?? null, mode: body.mode ?? null, feelingAfter: body.feelingAfter ?? null,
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
    if (!supportEvent && game.id === 'fresh_slash' && (metrics as { mode?: string }).mode === 'release') {
      supportEvent = await frustrationComfort(tx, userId, s.id, metrics as Record<string, unknown>);
    }
    return s;
  });
  const ev = supportEvent as SupportEventDto | null;
  if (ev?.trigger !== 'game_frustration') pushSupportBackup(userId, ev);
  return {
    session: { id: session.id, gameId: session.gameId, startedAt: session.startedAt, completed: session.completed, mode: session.mode },
    riskLevel: level,
    supportEvent: supportEvent as SupportEventDto | null,
  };
}

gamesRouter.post(
  '/games/sessions',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const { sessions } = batchSchema.parse(req.body);
    const results = [];
    let anySupport = false;
    for (const item of sessions) {
      // Uploaded before (offline retry): the same session, stored once.
      const existing = await prisma.gameSession.findUnique({ where: { userId_clientId: { userId, clientId: item.clientId } } });
      if (existing) {
        results.push({ clientId: item.clientId, status: 'duplicate' as const, session: { id: existing.id, gameId: existing.gameId, startedAt: existing.startedAt, completed: existing.completed, mode: existing.mode }, riskLevel: 'none', supportEvent: null });
        continue;
      }
      const game = await prisma.game.findUnique({ where: { id: item.gameId } });
      if (!game) {
        results.push({ clientId: item.clientId, status: 'rejected' as const, error: 'not_found' });
        continue;
      }
      if (!game.isActive) {
        results.push({ clientId: item.clientId, status: 'rejected' as const, error: 'game_retired' });
        continue;
      }
      try {
        const r = await storeSession(userId, game, item);
        if (r.supportEvent) anySupport = true;
        results.push({ clientId: item.clientId, status: 'created' as const, ...r });
      } catch (e) {
        if (e instanceof HttpError && e.status === 400) {
          results.push({ clientId: item.clientId, status: 'rejected' as const, error: 'validation_error', message: e.message });
          continue;
        }
        throw e;
      }
    }
    await recomputeTodaySafe(userId);
    res.status(201).json({ results, support: anySupport ? await emergencyPayload(userId) : null });
  }),
);

/** One session at a time (older app versions). A retired game answers 410 with a friendly message. */
gamesRouter.post(
  '/games/:id/sessions',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const game = await playableGame(req.params.id);
    const body = singleSchema.parse(req.body);
    const r = await storeSession(userId, game, body);
    await recomputeTodaySafe(userId);
    res.status(201).json({ ...r, support: r.supportEvent ? await emergencyPayload(userId) : null });
  }),
);

const sessionDto = (s: { id: string; gameId: string; startedAt: Date; endedAt: Date | null; completed: boolean; localHour: number; metrics: Prisma.JsonValue; freeText: string | null; source: string; mode: string | null; feelingAfter: number | null }) => ({
  id: s.id, gameId: s.gameId, startedAt: s.startedAt, endedAt: s.endedAt, completed: s.completed, localHour: s.localHour,
  metrics: s.metrics, freeText: s.freeText ? decrypt(s.freeText) : null, source: s.source, mode: s.mode, modeLabel: modeLabel(s.gameId, s.mode), feelingAfter: s.feelingAfter,
});

/** History across every game — including retired ones, labelled, so nothing a person did disappears. */
gamesRouter.get(
  '/games/sessions',
  asyncHandler(async (req, res) => {
    const { limit } = z.object({ limit: z.coerce.number().int().min(1).max(200).default(50) }).parse(req.query);
    const rows = await prisma.gameSession.findMany({
      where: { userId: req.user!.id },
      orderBy: { startedAt: 'desc' },
      take: limit,
      include: { game: { select: { title: true, titleBn: true, isActive: true } } },
    });
    res.json(rows.map((s) => ({ ...sessionDto(s), title: s.game.title, titleBn: s.game.titleBn, retired: !s.game.isActive })));
  }),
);

gamesRouter.get(
  '/games/:id/sessions',
  asyncHandler(async (req, res) => {
    const game = await prisma.game.findUnique({ where: { id: req.params.id } });
    if (!game) throw new HttpError(404, 'Game not found', 'not_found');
    const { limit } = z.object({ limit: z.coerce.number().int().min(1).max(200).default(50) }).parse(req.query);
    const rows = await prisma.gameSession.findMany({ where: { userId: req.user!.id, gameId: game.id }, orderBy: { startedAt: 'desc' }, take: limit });
    res.json(rows.map(sessionDto));
  }),
);

// ───────────── Progress (synced between phone and web) ─────────────

const MAX_PROGRESS_BYTES = 64 * 1024;

const progressDto = (p: { gameId: string; state: Prisma.JsonValue; platform: string; clientUpdatedAt: Date; updatedAt: Date }) => ({
  gameId: p.gameId, state: p.state, platform: p.platform, updatedAt: p.clientUpdatedAt,
});

gamesRouter.get(
  '/games/progress',
  asyncHandler(async (req, res) => {
    const rows = await prisma.gameProgress.findMany({ where: { userId: req.user!.id }, orderBy: { gameId: 'asc' } });
    res.json(rows.map(progressDto));
  }),
);

const progressSchema = z.object({
  state: z.record(z.string(), z.unknown()).refine((s) => JSON.stringify(s).length <= MAX_PROGRESS_BYTES, 'Progress is too large'),
  updatedAt: z.coerce.date(),
  platform: z.enum(['mobile', 'web']).default('mobile'),
});

gamesRouter.put(
  '/games/progress/:gameId',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const game = await playableGame(req.params.gameId);
    const body = progressSchema.parse(req.body);
    const existing = await prisma.gameProgress.findUnique({ where: { userId_gameId: { userId, gameId: game.id } } });
    // Last write wins: an older change (e.g. an offline phone catching up) never overwrites a newer one.
    if (existing && existing.clientUpdatedAt > body.updatedAt) return res.json({ ...progressDto(existing), applied: false });
    const row = await prisma.gameProgress.upsert({
      where: { userId_gameId: { userId, gameId: game.id } },
      create: { userId, gameId: game.id, state: body.state as Prisma.InputJsonValue, platform: body.platform, clientUpdatedAt: body.updatedAt },
      update: { state: body.state as Prisma.InputJsonValue, platform: body.platform, clientUpdatedAt: body.updatedAt },
    });
    res.json({ ...progressDto(row), applied: true });
  }),
);

// ───────────── Settings ─────────────

const optionsSchema = z.object({ tapToSlice: z.boolean().optional(), canvasSync: z.boolean().optional() }).strict();
// One sound setting: on/off and one volume. Fields sent by older app versions (effectsVolume, musicVolume) are
// ignored, so those apps keep working.
const settingsSchema = z.object({
  soundOn: z.boolean().optional(),
  volume: z.number().min(0).max(1).optional(),
  hapticsOn: z.boolean().optional(),
  options: optionsSchema.optional(),
});

async function settingsDto(userId: string) {
  const [s, profile] = await Promise.all([
    prisma.gameSettings.findUnique({ where: { userId } }),
    prisma.patientProfile.findUnique({ where: { userId }, select: { timezone: true } }),
  ]);
  // "How do you feel now?" prompts answered today (the person's own day).
  const tz = profile?.timezone || 'Asia/Dhaka';
  const today = localParts(tz).date;
  const recent = await prisma.gameSession.findMany({
    where: { userId, feelingAfter: { not: null }, startedAt: { gte: new Date(Date.now() - 36 * 3600_000) } },
    select: { startedAt: true },
  });
  const asked = recent.filter((r) => localParts(tz, r.startedAt).date === today).length;
  return {
    soundOn: s?.soundOn ?? true,
    volume: s?.volume ?? 0.6,
    hapticsOn: s?.hapticsOn ?? true,
    options: { tapToSlice: false, canvasSync: false, ...((s?.options ?? {}) as Record<string, unknown>) },
    feelingPromptsLeftToday: Math.max(0, FEELING_PROMPTS_PER_DAY - asked),
    // Deprecated, read-only: phone apps installed before the one-volume change still read these.
    effectsVolume: s?.volume ?? 0.6,
    musicVolume: 0,
  };
}

gamesRouter.get('/games/settings', asyncHandler(async (req, res) => res.json(await settingsDto(req.user!.id))));

gamesRouter.put(
  '/games/settings',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const body = settingsSchema.parse(req.body);
    const current = await prisma.gameSettings.findUnique({ where: { userId } });
    const before = (current?.options ?? {}) as Record<string, unknown>;
    const options = { ...before, ...(body.options ?? {}) } as Prisma.InputJsonValue;
    const data = { ...body, options };
    await prisma.gameSettings.upsert({ where: { userId }, create: { userId, ...data }, update: data });
    // MoodCanvas sync turned off: the pictures kept here go (each device still has its own).
    if (body.options?.canvasSync === false) await prisma.moodCanvasArtwork.deleteMany({ where: { userId } });
    res.json(await settingsDto(userId));
  }),
);
