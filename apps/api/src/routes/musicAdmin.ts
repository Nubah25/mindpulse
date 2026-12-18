/**
 * Music settings for admins.
 *   GET    /admin/music/categories          the categories (defaults + any saved change), with the handpicked songs' names
 *   GET    /admin/music/search?q=           find songs to handpick (admins can't use the patients' search)
 *   PUT    /admin/music/categories/:id      change one (genres, moods, words, tags, exclusions…)
 *   DELETE /admin/music/categories/:id      back to the default
 *   GET    /admin/music/blocked             blocked songs
 *   POST   /admin/music/blocked             block a song by reference ("audius:D7KyD")
 *   DELETE /admin/music/blocked/:ref        unblock
 *
 * A blocked song never appears in categories, trending, search or mixes, and can't be played.
 * Mounted before adminRouter; it has its own admin guard.
 */
import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, requireRole } from '../middleware/auth';
import { categories, categoryConfigSchema, DEFAULT_CATEGORIES, invalidateCategories } from '../music/categories';
import { invalidateBlocked, lookup, pinnedTracks, refOf, searchPage } from '../music/catalog';
import { musicConfig } from '../music/config';
import { CATEGORY_IDS, ProviderDownError, parseRef, type ProviderTrack } from '../music/types';

export const musicAdminRouter = Router();
musicAdminRouter.use('/admin/music', requireAuth, requireRole('admin'));

const categoryId = z.enum(CATEGORY_IDS);
const refOrThrow = (raw: string) => {
  const r = parseRef(raw);
  if (!r) throw new HttpError(400, 'Use a song reference such as audius:D7KyD.', 'invalid_ref');
  return r;
};

musicAdminRouter.get(
  '/admin/music/categories',
  asyncHandler(async (_req, res) => {
    const [current, saved] = await Promise.all([categories(), prisma.musicCategory.findMany({ select: { id: true } })]);
    const changed = new Set(saved.map((s) => s.id));
    // Names for the handpicked songs (one lookup for all; a source that can't be reached leaves names empty).
    const refs = [...new Set(CATEGORY_IDS.flatMap((id) => current[id].pinned))];
    const live = new Map((await pinnedTracks(refs).catch(() => [] as ProviderTrack[])).map((t) => [t.ref, t]));
    const named = (ref: string) => {
      const t = live.get(ref);
      return { ref, title: t?.title ?? null, artist: t?.artist ?? null, providerName: t?.providerName ?? null, available: !!t };
    };
    res.json({
      categories: CATEGORY_IDS.map((id) => ({ id, config: current[id], changed: changed.has(id), default: DEFAULT_CATEGORIES[id], pinnedTracks: current[id].pinned.map(named) })),
    });
  }),
);

musicAdminRouter.get(
  '/admin/music/search',
  asyncHandler(async (req, res) => {
    const { q } = z.object({ q: z.string().trim().min(1).max(100) }).parse(req.query);
    try {
      const r = await searchPage({ q, settled: true }, undefined, 20);
      res.json({ items: r.items.map((t) => ({ ref: t.ref, title: t.title, artist: t.artist, providerName: t.providerName, durationSec: t.durationSec })) });
    } catch (e) {
      if (!(e instanceof ProviderDownError)) throw e;
      throw new HttpError(503, 'Music search is not available right now. Try again in a minute.', 'PROVIDER_DOWN');
    }
  }),
);

musicAdminRouter.put(
  '/admin/music/categories/:id',
  asyncHandler(async (req, res) => {
    const id = categoryId.parse(req.params.id);
    const config = categoryConfigSchema.parse(req.body);
    await prisma.musicCategory.upsert({ where: { id }, create: { id, config }, update: { config } });
    invalidateCategories();
    res.json({ id, config, changed: true });
  }),
);

musicAdminRouter.delete(
  '/admin/music/categories/:id',
  asyncHandler(async (req, res) => {
    const id = categoryId.parse(req.params.id);
    await prisma.musicCategory.deleteMany({ where: { id } });
    invalidateCategories();
    res.status(204).end();
  }),
);

musicAdminRouter.get(
  '/admin/music/blocked',
  asyncHandler(async (_req, res) => {
    const rows = await prisma.musicTrack.findMany({
      where: { isBlocked: true },
      orderBy: { blockedAt: 'desc' },
      select: { source: true, externalId: true, title: true, artist: true, blockedAt: true },
    });
    res.json({ items: rows.map((r) => ({ ref: refOf(r.source, r.externalId), title: r.title, artist: r.artist, blockedAt: r.blockedAt })) });
  }),
);

musicAdminRouter.post(
  '/admin/music/blocked',
  asyncHandler(async (req, res) => {
    const { ref } = z.object({ ref: z.string().max(80) }).parse(req.body);
    const r = refOrThrow(ref);
    const source = r.provider === 'local' ? 'bundled' : r.provider;
    // A label so the list stays readable (looked up live; none if the song is gone or labels are off).
    let title: string | null = null;
    let artist: string | null = null;
    if (musicConfig.storeLabels()) {
      const v = (await lookup([`${r.provider}:${r.id}`]).catch(() => new Map())).get(`${r.provider}:${r.id}`);
      if (v && typeof v === 'object') ({ title, artist } = v);
    }
    const now = new Date();
    await prisma.musicTrack.upsert({
      where: { source_externalId: { source, externalId: r.id } },
      create: { source, externalId: r.id, title, artist, isBlocked: true, blockedAt: now },
      update: { isBlocked: true, blockedAt: now },
    });
    invalidateBlocked();
    res.status(201).json({ ref: `${r.provider}:${r.id}`, title, artist, blockedAt: now });
  }),
);

musicAdminRouter.delete(
  '/admin/music/blocked/:ref',
  asyncHandler(async (req, res) => {
    const r = refOrThrow(req.params.ref);
    await prisma.musicTrack.updateMany({
      where: { source: r.provider === 'local' ? 'bundled' : r.provider, externalId: r.id },
      data: { isBlocked: false, blockedAt: null },
    });
    invalidateBlocked();
    res.status(204).end();
  }),
);
