/**
 * MoodCanvas (phase 6).
 *   GET    /games/mood-canvas/designs?category=   switched-on coloring designs (built-in ones without their SVG)
 *   GET    /games/mood-canvas/designs/:id         one design's SVG
 *   GET    /games/mood-canvas/artworks            the person's synced pictures (no pixels: id, title, dates, thumb)
 *   GET    /games/mood-canvas/artworks/:id        one synced picture (PNG + the steps to keep editing it)
 *   PUT    /games/mood-canvas/artworks/:id        save a picture — only while "Keep my artwork in sync" is on
 *   DELETE /games/mood-canvas/artworks/:id
 * Pictures are private: encrypted at rest, only ever returned to their owner, never analysed, never sent to
 * Gemini. Turning sync off (PUT /games/settings) deletes the server copies; the device keeps its own.
 */
import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth } from '../middleware/auth';
import { decrypt, encrypt } from '../lib/crypto';
import { MAX_ARTWORK_BYTES, MOOD_CANVAS_CATEGORIES, MOOD_CANVAS_DIFFICULTIES, MOOD_CANVAS_MODES, designIndex, ensureBuiltInDesigns } from '../lib/moodCanvas';

export const moodCanvasRouter = Router();
moodCanvasRouter.use('/games/mood-canvas', requireAuth);

moodCanvasRouter.get(
  '/games/mood-canvas/designs',
  asyncHandler(async (req, res) => {
    const { category } = z.object({ category: z.enum(MOOD_CANVAS_CATEGORIES).optional() }).parse(req.query);
    res.json(await designIndex(category));
  }),
);

moodCanvasRouter.get(
  '/games/mood-canvas/designs/:id',
  asyncHandler(async (req, res) => {
    await ensureBuiltInDesigns();
    const d = await prisma.moodCanvasDesign.findUnique({ where: { id: req.params.id }, select: { svg: true, isActive: true } });
    if (!d || !d.isActive) throw new HttpError(404, 'Design not found', 'not_found');
    // Shown as a picture only: no scripts, nothing loaded from elsewhere.
    res.set({ 'Content-Type': 'image/svg+xml; charset=utf-8', 'Content-Security-Policy': "default-src 'none'; style-src 'unsafe-inline'; sandbox", 'Cache-Control': 'private, max-age=300' });
    res.send(d.svg);
  }),
);

// ───────────── Synced pictures ─────────────

const b64 = z.string().regex(/^[A-Za-z0-9+/]*={0,2}$/, 'Not base64');
const bytesOf = (s: string) => Math.floor((s.length * 3) / 4) - (s.endsWith('==') ? 2 : s.endsWith('=') ? 1 : 0);
const isPng = (s: string) => s.startsWith('iVBORw0KGgo');

const artworkId = z.string().regex(/^[A-Za-z0-9_-]{4,64}$/, 'Bad picture id');

const artworkBody = z
  .object({
    mode: z.enum(MOOD_CANVAS_MODES),
    title: z.string().trim().min(1).max(120),
    designId: z.string().max(80).optional(),
    category: z.enum(MOOD_CANVAS_CATEGORIES).optional(),
    difficulty: z.enum(MOOD_CANVAS_DIFFICULTIES).optional(),
    completed: z.boolean().default(false),
    progress: z.number().min(0).max(1).default(0),
    createdAt: z.coerce.date(),
    updatedAt: z.coerce.date(),
    png: b64.refine(isPng, 'The picture must be a PNG').refine((s) => bytesOf(s) <= MAX_ARTWORK_BYTES, 'The picture is larger than 5 MB'),
    thumb: b64.refine(isPng, 'The thumbnail must be a PNG').refine((s) => bytesOf(s) <= 256 * 1024, 'The thumbnail is too large').optional(),
    state: z.record(z.string(), z.unknown()).refine((s) => JSON.stringify(s).length <= 2_500_000, 'The picture is too long to sync'),
  })
  .strict();

const metaDto = (a: { id: string; mode: string; title: string; designId: string | null; category: string | null; difficulty: string | null; completed: boolean; progress: number; thumb: string | null; sizeBytes: number; clientCreatedAt: Date; clientUpdatedAt: Date }) => ({
  id: a.id,
  mode: a.mode,
  title: decrypt(a.title),
  designId: a.designId,
  category: a.category,
  difficulty: a.difficulty,
  completed: a.completed,
  progress: a.progress,
  thumb: a.thumb ? decrypt(a.thumb) : null,
  sizeBytes: a.sizeBytes,
  createdAt: a.clientCreatedAt,
  updatedAt: a.clientUpdatedAt,
});

async function syncOn(userId: string) {
  const s = await prisma.gameSettings.findUnique({ where: { userId }, select: { options: true } });
  return (s?.options as Record<string, unknown> | null)?.canvasSync === true;
}

moodCanvasRouter.get(
  '/games/mood-canvas/artworks',
  asyncHandler(async (req, res) => {
    const rows = await prisma.moodCanvasArtwork.findMany({
      where: { userId: req.user!.id },
      orderBy: { clientUpdatedAt: 'desc' },
      select: { id: true, mode: true, title: true, designId: true, category: true, difficulty: true, completed: true, progress: true, thumb: true, sizeBytes: true, clientCreatedAt: true, clientUpdatedAt: true },
    });
    res.json(rows.map(metaDto));
  }),
);

moodCanvasRouter.get(
  '/games/mood-canvas/artworks/:id',
  asyncHandler(async (req, res) => {
    const id = artworkId.parse(req.params.id);
    const a = await prisma.moodCanvasArtwork.findUnique({ where: { userId_id: { userId: req.user!.id, id } } });
    if (!a) throw new HttpError(404, 'Not found', 'not_found');
    res.set('Cache-Control', 'private, no-store');
    res.json({ ...metaDto(a), png: decrypt(a.png), state: JSON.parse(decrypt(a.state)) });
  }),
);

moodCanvasRouter.put(
  '/games/mood-canvas/artworks/:id',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const id = artworkId.parse(req.params.id);
    if (!(await syncOn(userId))) throw new HttpError(409, 'Turn on "Keep my artwork in sync" to keep pictures on MindPulse', 'sync_off');
    const b = artworkBody.parse(req.body);
    if (b.mode === 'free' && (b.designId || b.category || b.difficulty)) throw new HttpError(400, 'Free painting has no design', 'validation_error');
    const existing = await prisma.moodCanvasArtwork.findUnique({ where: { userId_id: { userId, id } }, select: { clientUpdatedAt: true } });
    // Last write wins: an older copy (an offline device catching up) never replaces a newer one.
    if (existing && existing.clientUpdatedAt > b.updatedAt) return res.json({ id, applied: false });
    const data = {
      mode: b.mode,
      title: encrypt(b.title),
      designId: b.designId ?? null,
      category: b.category ?? null,
      difficulty: b.difficulty ?? null,
      completed: b.completed,
      progress: b.progress,
      png: encrypt(b.png),
      thumb: b.thumb ? encrypt(b.thumb) : null,
      state: encrypt(JSON.stringify(b.state)),
      sizeBytes: bytesOf(b.png),
      clientCreatedAt: b.createdAt,
      clientUpdatedAt: b.updatedAt,
    };
    await prisma.moodCanvasArtwork.upsert({ where: { userId_id: { userId, id } }, create: { userId, id, ...data }, update: data });
    res.status(existing ? 200 : 201).json({ id, applied: true });
  }),
);

moodCanvasRouter.delete(
  '/games/mood-canvas/artworks/:id',
  asyncHandler(async (req, res) => {
    const id = artworkId.parse(req.params.id);
    await prisma.moodCanvasArtwork.deleteMany({ where: { userId: req.user!.id, id } });
    res.status(204).end();
  }),
);
