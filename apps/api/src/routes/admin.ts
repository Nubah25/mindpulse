/**
 * Admin console API (phase 3 subset): crisis keywords, helplines, game content.
 * Every write is audit-logged. Admin screens never expose an individual's data.
 */
import { Router } from 'express';
import { SECTION_GAMES, assertCalmText, isSectionGame } from '../lib/games';
import { checkCandyBloomConfig } from '../lib/candyBloom';
import { checkMindwordConfig } from '../lib/mindword';
import { z } from 'zod';
import { Prisma } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, requireRole } from '../middleware/auth';
import { audit } from '../lib/audit';
import { invalidateKeywordCache } from '../lib/crisisPipeline';
import { normalizeText } from '../lib/crisis';

export const adminRouter = Router();
adminRouter.use('/admin', requireAuth, requireRole('admin'));

const uuid = z.string().uuid();

function uniqueViolation(e: unknown): never {
  if (e instanceof Prisma.PrismaClientKnownRequestError && e.code === 'P2002') {
    throw new HttpError(409, 'That entry already exists', 'duplicate');
  }
  if (e instanceof Prisma.PrismaClientKnownRequestError && e.code === 'P2025') {
    throw new HttpError(404, 'Not found', 'not_found');
  }
  throw e;
}

// ───────────── Crisis keywords ─────────────

const keywordBody = z.object({
  phrase: z.string().trim().min(2).max(120).transform((p) => normalizeText(p)).refine((p) => p.length >= 2, 'Phrase is empty after normalising'),
  language: z.enum(['en', 'bn']),
  severity: z.number().int().min(1).max(3),
});

adminRouter.get(
  '/admin/crisis-keywords',
  asyncHandler(async (_req, res) => {
    res.json(await prisma.crisisKeyword.findMany({ orderBy: [{ language: 'asc' }, { severity: 'desc' }, { phrase: 'asc' }] }));
  }),
);

adminRouter.post(
  '/admin/crisis-keywords',
  asyncHandler(async (req, res) => {
    const data = keywordBody.parse(req.body);
    const row = await prisma.crisisKeyword.create({ data }).catch(uniqueViolation);
    invalidateKeywordCache();
    await audit(req, 'create', 'crisis_keyword', row.id, data);
    res.status(201).json(row);
  }),
);

adminRouter.put(
  '/admin/crisis-keywords/:id',
  asyncHandler(async (req, res) => {
    const id = uuid.parse(req.params.id);
    const data = keywordBody.partial().parse(req.body);
    const before = await prisma.crisisKeyword.findUnique({ where: { id } });
    const row = await prisma.crisisKeyword.update({ where: { id }, data }).catch(uniqueViolation);
    invalidateKeywordCache();
    await audit(req, 'update', 'crisis_keyword', id, { before, after: data });
    res.json(row);
  }),
);

adminRouter.delete(
  '/admin/crisis-keywords/:id',
  asyncHandler(async (req, res) => {
    const id = uuid.parse(req.params.id);
    const row = await prisma.crisisKeyword.delete({ where: { id } }).catch(uniqueViolation);
    invalidateKeywordCache();
    await audit(req, 'delete', 'crisis_keyword', id, { phrase: row.phrase, language: row.language });
    res.status(204).end();
  }),
);

// ───────────── Helplines ─────────────

const helplineBody = z.object({
  country: z.string().length(2).transform((c) => c.toUpperCase()),
  name: z.string().trim().min(2).max(120),
  phone: z.string().trim().regex(/^\+?[0-9 ()-]{3,20}$/, 'Enter a valid phone number'),
  hours: z.string().trim().min(1).max(80),
  isActive: z.boolean().default(true),
  verified: z.boolean().default(false),
});

adminRouter.get(
  '/admin/helplines',
  asyncHandler(async (_req, res) => {
    res.json(await prisma.helpline.findMany({ orderBy: [{ country: 'asc' }, { name: 'asc' }] }));
  }),
);

adminRouter.post(
  '/admin/helplines',
  asyncHandler(async (req, res) => {
    const data = helplineBody.parse(req.body);
    const row = await prisma.helpline.create({ data });
    await audit(req, 'create', 'helpline', row.id, data);
    res.status(201).json(row);
  }),
);

adminRouter.put(
  '/admin/helplines/:id',
  asyncHandler(async (req, res) => {
    const id = uuid.parse(req.params.id);
    // .partial() wraps fields in optional, so defaults are NOT applied to omitted fields here.
    const data = helplineBody.partial().parse(req.body);
    const before = await prisma.helpline.findUnique({ where: { id } });
    const row = await prisma.helpline.update({ where: { id }, data }).catch(uniqueViolation);
    await audit(req, 'update', 'helpline', id, { before, after: data });
    res.json(row);
  }),
);

adminRouter.delete(
  '/admin/helplines/:id',
  asyncHandler(async (req, res) => {
    const id = uuid.parse(req.params.id);
    const row = await prisma.helpline.delete({ where: { id } }).catch(uniqueViolation);
    await audit(req, 'delete', 'helpline', id, { name: row.name, phone: row.phone });
    res.status(204).end();
  }),
);

// ───────────── Game content ─────────────

adminRouter.get(
  '/admin/games',
  asyncHandler(async (_req, res) => {
    // Only the Games section's five games; retired games have no editor.
    res.json(await prisma.game.findMany({ where: { id: { in: [...SECTION_GAMES] } }, orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }] }));
  }),
);

/**
 * Replace a game's content. The new config must keep every top-level key the
 * current one has, with the same JSON type, so the games on both clients keep working.
 */
adminRouter.put(
  '/admin/games/:id/config',
  asyncHandler(async (req, res) => {
    const game = await prisma.game.findUnique({ where: { id: req.params.id } });
    if (!game) throw new HttpError(404, 'Game not found', 'not_found');
    if (!isSectionGame(game.id)) throw new HttpError(410, 'This game has been retired', 'game_retired');
    let { config } = z.object({ config: z.record(z.string(), z.unknown()) }).parse(req.body);
    const typeOf = (v: unknown) => (Array.isArray(v) ? 'array' : v === null ? 'null' : typeof v);
    const current = game.config as Record<string, unknown>;
    for (const [k, v] of Object.entries(current)) {
      if (!(k in config)) throw new HttpError(400, `Missing "${k}" — the games need it`, 'invalid_config');
      if (typeOf(config[k]) !== typeOf(v)) throw new HttpError(400, `"${k}" must be ${typeOf(v) === 'array' ? 'a list' : `a ${typeOf(v)}`}`, 'invalid_config');
      // MindWord's lists are optional extras on top of its built-in words, so they may be emptied again.
      if (game.id !== 'mindword' && Array.isArray(v) && v.length > 0 && (config[k] as unknown[]).length === 0) {
        throw new HttpError(400, `"${k}" cannot be empty`, 'invalid_config');
      }
    }
    if (JSON.stringify(config).length > 50_000) throw new HttpError(400, 'Config is too large', 'invalid_config');
    // MindWord's words have their own shape and calm-theme rules.
    if (game.id === 'mindword') config = await checkMindwordConfig(config);
    // Candy Bloom's gardens must read in the game's engine (shape, goals that fit the board).
    if (game.id === 'candy_bloom') config = checkCandyBloomConfig(config);
    await assertCalmText(config);
    const updated = await prisma.game.update({ where: { id: game.id }, data: { config: config as Prisma.InputJsonValue } });
    await audit(req, 'update', 'game_config', game.id, { before: current, after: config });
    res.json(updated);
  }),
);
