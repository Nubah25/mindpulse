/**
 * Music for your mood (patients only).
 *   GET    /music/moods                         the six moods + a suggestion (the last Music pick, if recent)
 *   GET    /music/mix?mood=&instrumental=       a 20-track mood mix (Jamendo, else the bundled tracks)
 *   GET    /music/search?q=&page=               free catalogue search (with cursor=: the new paged shape)
 *   GET    /music/categories/:id/tracks         GET /music/trending · GET /music/tracks/:ref (new shape, by ref)
 *   POST   /music/tracks/resolve                new-shape songs as playable rows · POST /music/tracks/:ref/playback
 *   GET    /music/library                       My Library (paged, newest / A–Z, filter) · PUT|POST /music/library(/:ref) · DELETE /music/library/:ref
 *   GET    /music/recent                        Recently Played (50) · POST /music/recent · DELETE /music/recent
 *   POST   /music/youtube                       save a YouTube link as a favourite (plays in YouTube's player)
 *   GET    /music/favorites                     POST /music/favorites · DELETE /music/favorites/:trackId
 *   GET    /music/playlists                     POST (create / copy a starter / save a mix)
 *   GET    /music/playlists/:id                 PATCH · DELETE
 *   POST   /music/playlists/:id/items           DELETE /music/playlists/:id/items/:trackId (by trackId or ref)
 *   PATCH  /music/playlists/:id/items/:itemId/position   move one song (one row changes) · PUT .../order (older clients)
 *   POST   /music/playlists/:id/restore         Undo a delete (within a day)
 *   POST   /music/tracks/:id/opinion            helped / not for me / clear
 *   POST   /music/sessions                      PATCH /music/sessions/:id (mood after, tracks played)
 *   GET    /music/insights                      "calm music helped you 4 of the last 5 times…"
 *   DELETE /music/history                       delete listening sessions and opinions
 *
 * Audio never passes through this API: it streams from Jamendo, YouTube's player, or the app's own files.
 */
import { Router, type ErrorRequestHandler, type Request } from 'express';
import rateLimit, { ipKeyGenerator } from 'express-rate-limit';
import { z } from 'zod';
import { Prisma, type MusicMood, type MusicTrack } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, requireRole } from '../middleware/auth';
import { BUNDLED, MOODS, MOOD_CONFIG, STARTERS, buildMix, bundledFor, improved, type CatalogueTrack } from '../lib/music';
import { jamendoEnabled, moodTracks } from '../lib/jamendo';
import { keywordAssessment } from '../lib/crisisPipeline';
import { addDays } from '../lib/time';
import { blockedRefs, categoryPage, forClient, lookup, playback, refOf, searchPage, trackDetails, trendingPage, type ListResult } from '../music/catalog';
import { musicConfig } from '../music/config';
import { CATEGORY_IDS, ProviderDownError, ProviderLimitedError, TrackUnavailableError, parseRef, type ProviderTrack } from '../music/types';

export const musicRouter = Router();
musicRouter.use('/music', requireAuth, requireRole('patient'));

export const LIMITS = { playlists: 50, items: 500, favourites: 1000 } as const;
const uuid = z.string().uuid();
const mood = z.enum(MOODS);
const notFound = () => new HttpError(404, 'Not found', 'not_found');
const limit = (what: string) => new HttpError(409, `You've reached the limit for ${what}.`, 'limit_reached');

/** Per-person limits (per minute): searches and playback links. Settable for tests and load. */
const perMinute = (name: string, env: string, d: number) =>
  rateLimit({
    windowMs: 60_000,
    limit: () => Number(process.env[env] ?? d) || d,
    keyGenerator: (req: Request) => req.user?.id ?? ipKeyGenerator(req.ip ?? ''),
    standardHeaders: 'draft-7',
    legacyHeaders: false,
    identifier: name,
    message: { error: { code: 'RATE_LIMITED', message: 'Let’s slow down a little — try again in a minute.' } },
  });
const searchLimiter = perMinute('music-search', 'MUSIC_SEARCHES_PER_MINUTE', 30);
const playbackLimiter = perMinute('music-playback', 'MUSIC_PLAYBACKS_PER_MINUTE', 120);

/** A song reference from the URL ("audius:D7KyD"), or 404. */
const refParam = (raw: string) => {
  const r = parseRef(raw);
  if (!r) throw new HttpError(404, 'This song isn’t available any more.', 'TRACK_UNAVAILABLE');
  return `${r.provider}:${r.id}`;
};

/** A list in the new shape, with each song's library heart. */
async function listJson(userId: string, r: ListResult) {
  return { items: await forClient(userId, r.items), nextCursor: r.nextCursor, partial: r.partial };
}

// ───────────── Tracks ─────────────

/** Sources whose details are fetched live (only a reference and a label are kept in the database). */
const PROVIDER_SOURCES = new Set<string>(['jamendo', 'audius']);
type Stored = Omit<CatalogueTrack, 'title' | 'artist'> & { title: string | null; artist: string | null };

/**
 * Live details of provider songs this server instance has seen recently, for the old song shape (which
 * carries a stream link). Memory only, short-lived and bounded: never written to the database.
 */
type Live = { title: string; artist: string; durationSec: number | null; artworkUrl: string | null; streamUrl: string | null; licence: string | null; pageUrl: string | null };
const live = new Map<string, { at: number; v: Live | null }>();
const LIVE_MAX = 3000;
const liveTtl = () => Math.max(60, musicConfig.browseCacheSeconds()) * 1000;
export const _forgetLiveTracks = () => live.clear();
function remember(t: CatalogueTrack) {
  if (!PROVIDER_SOURCES.has(t.source)) return;
  const k = `${t.source}:${t.externalId}`;
  live.delete(k);
  if (live.size >= LIVE_MAX) live.delete(live.keys().next().value!);
  live.set(k, { at: Date.now(), v: { title: t.title, artist: t.artist, durationSec: t.durationSec, artworkUrl: t.artworkUrl, streamUrl: t.streamUrl, licence: t.licence, pageUrl: t.pageUrl } });
}
const liveFor = (t: MusicTrack) => {
  const e = live.get(`${t.source}:${t.externalId}`);
  return e && Date.now() - e.at < liveTtl() ? e : null;
};

/** The old song shape's stream link for a live song (Audius's public stream link carries no key). */
const legacyStream = (t: ProviderTrack) =>
  t.provider === 'audius' ? `https://api.audius.co/v1/tracks/${encodeURIComponent(t.id)}/stream?app_name=MindPulse`
    : t.provider === 'jamendo' ? (t.audioUrl ?? null)
      : `/music/${t.id}.mp3`;

export function legacyTrack(t: ProviderTrack): CatalogueTrack {
  return {
    source: t.provider === 'local' ? 'bundled' : t.provider,
    externalId: t.id, title: t.title, artist: t.artist, durationSec: t.durationSec || null,
    artworkUrl: t.artworkUrl, streamUrl: legacyStream(t), licence: t.licence?.label ?? null, pageUrl: t.providerUrl,
    moodTags: [], energy: 2, instrumental: t.instrumental ?? false,
  };
}

/**
 * The old song shape needs Jamendo's direct audio link, which the shared cache doesn't keep: fill any
 * missing ones with one bulk lookup.
 */
async function withAudio(items: ProviderTrack[]): Promise<ProviderTrack[]> {
  const missing = items.filter((t) => t.provider === 'jamendo' && !t.audioUrl);
  if (!missing.length) return items;
  const found = await lookup(missing.map((t) => t.ref)).catch(() => new Map());
  return items.map((t) => {
    const v = found.get(t.ref);
    return v && typeof v === 'object' ? { ...t, audioUrl: v.audioUrl } : t;
  });
}

/** Fetch live details for provider rows this instance doesn't have (one bulk call per provider). */
async function hydrate(rows: MusicTrack[]) {
  const missing = rows.filter((t) => PROVIDER_SOURCES.has(t.source) && !liveFor(t));
  if (!missing.length) return;
  const found = await lookup(missing.map((t) => refOf(t.source, t.externalId)));
  for (const t of missing) {
    const v = found.get(refOf(t.source, t.externalId));
    if (v && typeof v === 'object') remember(legacyTrack(v));
    else if (v === 'unavailable') live.set(`${t.source}:${t.externalId}`, { at: Date.now(), v: null });
    // 'unknown' (provider unreachable): nothing remembered, the song shows without a stream for now.
  }
}

/**
 * Save catalogue tracks and return their rows, in order — ONE SQL statement (insert new ones; a known track
 * found again for another mood picks up that mood). Each database round trip costs ~0.4 s from a serverless
 * function, so this matters: a mix brings in 30–40 tracks.
 */
async function upsertRows(list: CatalogueTrack[]): Promise<MusicTrack[]> {
  if (!list.length) return [];
  // One row per track (the same Jamendo track can come back for two stages): merge their moods.
  // Provider songs keep only a reference and (optionally) a title/artist label: never audio links,
  // covers, lengths or licences, which are fetched live (docs/music-licences.md).
  const unique = new Map<string, Stored>();
  for (const t0 of list) {
    remember(t0);
    const t = PROVIDER_SOURCES.has(t0.source)
      ? { ...t0, durationSec: null, artworkUrl: null, streamUrl: null, licence: null, ...(musicConfig.storeLabels() ? {} : { title: null, artist: null }) }
      : t0;
    const k = `${t.source}:${t.externalId}`;
    const prev = unique.get(k);
    unique.set(k, prev ? { ...prev, moodTags: [...new Set([...prev.moodTags, ...t.moodTags])] } : t);
  }
  const rows = await prisma.$queryRaw<(Omit<MusicTrack, 'moodTags' | 'source'> & { moodTags: string[]; source: string })[]>`
    INSERT INTO music_tracks (id, source, external_id, title, artist, duration_sec, artwork_url, stream_url, licence, page_url, mood_tags, energy, instrumental, created_at, updated_at)
    SELECT gen_random_uuid(), r.source::"MusicSource", r."externalId", r.title, r.artist, r."durationSec", r."artworkUrl", r."streamUrl", r.licence, r."pageUrl",
           r."moodTags"::"MusicMood"[], r.energy, r.instrumental, now(), now()
    FROM json_to_recordset(${JSON.stringify([...unique.values()])}::json) AS r(
      source text, "externalId" text, title text, artist text, "durationSec" int, "artworkUrl" text, "streamUrl" text,
      licence text, "pageUrl" text, "moodTags" text[], energy int, instrumental boolean)
    ON CONFLICT (source, external_id) DO UPDATE
      SET mood_tags = ARRAY(SELECT DISTINCT m FROM unnest(music_tracks.mood_tags || EXCLUDED.mood_tags) AS m),
          updated_at = CASE WHEN EXCLUDED.mood_tags <@ music_tracks.mood_tags THEN music_tracks.updated_at ELSE now() END
    RETURNING id, source::text AS source, external_id AS "externalId", title, artist, duration_sec AS "durationSec",
              artwork_url AS "artworkUrl", stream_url AS "streamUrl", licence, page_url AS "pageUrl",
              mood_tags::text[] AS "moodTags", energy, instrumental, created_at AS "createdAt", updated_at AS "updatedAt"`;
  const byKey = new Map(rows.map((r) => [`${r.source}:${r.externalId}`, r as unknown as MusicTrack]));
  return list.map((t) => byKey.get(`${t.source}:${t.externalId}`)!).filter((r, i, a) => r && a.indexOf(r) === i);
}

/**
 * Tracks this server instance already knows are saved (with their moods). A warm instance then answers a
 * mix without writing anything; only new tracks, or known ones found for a new mood, go to the database.
 * Catalogue rows are never deleted, so a remembered row stays valid.
 */
const known = new Map<string, MusicTrack>();
const KNOWN_MAX = 5000;
export const _forgetKnownTracks = () => known.clear();

export async function upsertTracks(list: CatalogueTrack[]): Promise<MusicTrack[]> {
  const key = (t: { source: string; externalId: string }) => `${t.source}:${t.externalId}`;
  const todo = list.filter((t) => {
    const k = known.get(key(t));
    return !k || t.moodTags.some((m) => !k.moodTags.includes(m));
  });
  if (todo.length) {
    for (const r of await upsertRows(todo)) {
      if (known.size >= KNOWN_MAX) known.delete(known.keys().next().value!);
      known.set(key(r), r);
    }
  }
  const out: MusicTrack[] = [];
  for (const t of list) {
    const r = known.get(key(t));
    if (r && !out.includes(r)) out.push(r);
  }
  return out;
}

type Personal = { favourites: Set<string>; opinions: Map<string, string> };
async function personal(userId: string, trackIds: string[]): Promise<Personal> {
  const [fav, ops] = await Promise.all([
    prisma.favoriteTrack.findMany({ where: { userId, trackId: { in: trackIds } }, select: { trackId: true } }),
    prisma.trackOpinion.findMany({ where: { userId, trackId: { in: trackIds } }, select: { trackId: true, opinion: true } }),
  ]);
  return { favourites: new Set(fav.map((f) => f.trackId)), opinions: new Map(ops.map((o) => [o.trackId, o.opinion])) };
}

export function trackDto(t: MusicTrack, p?: Personal) {
  // Provider songs: details from the live overlay (hydrate() first); an unavailable one has no stream.
  const l = PROVIDER_SOURCES.has(t.source) ? (liveFor(t)?.v ?? null) : null;
  const provider = PROVIDER_SOURCES.has(t.source);
  // Unavailable: the provider said the song is gone (never because it was merely unreachable).
  const gone = t.availability === 'unavailable' || (provider && liveFor(t) !== null && l === null);
  return {
    id: t.id,
    ref: refOf(t.source, t.externalId),
    available: !gone,
    source: t.source,
    externalId: t.externalId,
    title: l?.title ?? t.title ?? '',
    artist: l?.artist ?? t.artist ?? '',
    durationSec: provider ? (l?.durationSec ?? null) : t.durationSec,
    artworkUrl: provider ? (l?.artworkUrl ?? null) : t.artworkUrl,
    streamUrl: provider ? (l?.streamUrl ?? null) : t.streamUrl,
    licence: provider ? (l?.licence ?? null) : t.licence,
    pageUrl: l?.pageUrl ?? t.pageUrl,
    moodTags: t.moodTags,
    energy: t.energy,
    instrumental: t.instrumental,
    favourite: p?.favourites.has(t.id) ?? false,
    opinion: (p?.opinions.get(t.id) ?? null) as 'helped' | 'not_for_me' | null,
  };
}
async function withPersonal(userId: string, tracks: MusicTrack[]) {
  const [p] = await Promise.all([personal(userId, tracks.map((t) => t.id)), hydrate(tracks)]);
  return tracks.map((t) => trackDto(t, p));
}

async function ensureTrack(id: string) {
  const t = await prisma.musicTrack.findUnique({ where: { id } });
  if (!t) throw notFound();
  return t;
}

// ───────────── Safety gate ─────────────

/** An unacknowledged emergency in the last day: show support first, not music. */
async function needsSupport(userId: string) {
  const e = await prisma.supportEvent.findFirst({
    where: { userId, level: 'emergency', acknowledgedAt: null, createdAt: { gte: addDays(new Date(), -1) } },
    select: { id: true },
  });
  return e ? { supportEventId: e.id } : null;
}

// ───────────── Moods & mix ─────────────

/** The mood picked last time in Music (within 14 days), so the page starts where the person left off. */
async function suggestedMood(userId: string): Promise<MusicMood | null> {
  const last = await prisma.listenSession.findFirst({
    where: { userId, startedAt: { gte: addDays(new Date(), -14) } },
    orderBy: { startedAt: 'desc' },
    select: { mood: true },
  });
  return last?.mood ?? null;
}

musicRouter.get(
  '/music/moods',
  asyncHandler(async (req, res) => {
    const suggested = await suggestedMood(req.user!.id);
    res.json({
      moods: MOODS.map((m) => ({ key: m, emoji: MOOD_CONFIG[m].emoji, instrumental: MOOD_CONFIG[m].instrumental })),
      suggested,
      suggestedFrom: suggested ? 'last_pick' : null,
      catalogue: jamendoEnabled() ? 'jamendo' : 'bundled',
    });
  }),
);

/** Live catalogue for a mood (in stage order), or null when Jamendo is off, slow or failing. */
async function liveCatalogue(m: MusicMood, instrumental: boolean): Promise<CatalogueTrack[] | null> {
  if (!jamendoEnabled()) return null;
  try {
    const stages = MOOD_CONFIG[m].stages;
    const per = Math.ceil(30 / stages.length);
    const lists = await Promise.all(stages.map((s) => moodTracks(m, s.tags, s.energy, instrumental, per)));
    const all = lists.flat();
    return all.length ? all : null;
  } catch (e) {
    console.warn(JSON.stringify({ event: 'music_fallback', reason: String((e as Error).message).slice(0, 120) }));
    return null;
  }
}

musicRouter.get(
  '/music/mix',
  asyncHandler(async (req, res) => {
    const q = z.object({ mood, instrumental: z.enum(['true', 'false']).optional() }).parse(req.query);
    const userId = req.user!.id;
    const instrumental = q.instrumental ? q.instrumental === 'true' : MOOD_CONFIG[q.mood].instrumental;
    // Timing only (no user data), to see where a slow mix spends its time on the live site.
    const t0 = Date.now();
    const marks: Record<string, number> = {};
    const mark = <T>(name: string, p: Promise<T>) => p.finally(() => { marks[name] = Date.now() - t0; });
    // Everything in one parallel round (the support check included); Jamendo is fetched alongside.
    const [support, live, favRows, opRows, recentRows] = await Promise.all([
      mark('support', needsSupport(userId)),
      mark('jamendo', liveCatalogue(q.mood, instrumental)),
      prisma.favoriteTrack.findMany({ where: { userId }, include: { track: true }, orderBy: { createdAt: 'desc' }, take: 300 }),
      prisma.trackOpinion.findMany({ where: { userId }, include: { track: true } }),
      prisma.listenSession.findMany({ where: { userId }, orderBy: { startedAt: 'desc' }, take: 3, select: { trackIds: true } }),
    ]);
    if (support) return res.json({ mood: q.mood, instrumental, source: 'fallback', tracks: [], support });
    // Live tracks first; bundled ones fill any gap (and are the whole catalogue in fallback mode).
    marks.context = Date.now() - t0;
    const catalogue = await upsertTracks([...(live ?? []), ...bundledFor(q.mood, instrumental)]);
    marks.upsert = Date.now() - t0;
    // YouTube tracks can't play in a queue, so they stay out of mixes; nor do songs an admin blocked.
    const blocked = await blockedRefs();
    const playable = (t: MusicTrack) => t.source !== 'youtube' && !blocked.has(refOf(t.source, t.externalId));
    const mix = buildMix({
      mood: q.mood,
      instrumental,
      catalogue: catalogue.filter(playable),
      favourites: favRows.map((f) => f.track).filter(playable),
      helped: opRows.filter((o) => o.opinion === 'helped').map((o) => o.track).filter(playable),
      notForMe: new Set(opRows.filter((o) => o.opinion === 'not_for_me').map((o) => o.trackId)),
      recent: new Set(recentRows.flatMap((r) => r.trackIds)),
    });
    res.set('Cache-Control', 'private, no-store');
    const tracks = await withPersonal(userId, mix);
    marks.total = Date.now() - t0;
    console.log(JSON.stringify({ event: 'music_timing', mood: q.mood, instrumental, source: live ? 'live' : 'fallback', live: live?.length ?? 0, ...marks }));
    res.json({ mood: q.mood, instrumental, source: live ? 'live' : 'fallback', tracks, support: null });
  }),
);

/**
 * Search. With a `cursor` parameter (empty for the first page) it answers the new shape
 * `{ items, nextCursor, partial, support }`; without one, the old `{ source, tracks }` for current clients.
 * Search words are never logged.
 */
musicRouter.get(
  '/music/search',
  searchLimiter,
  asyncHandler(async (req, res) => {
    res.set('Cache-Control', 'private, no-store');
    if ('cursor' in req.query) {
      const q = z.object({
        q: z.string().trim().min(1).max(100),
        genre: z.string().trim().max(40).optional(),
        mood: z.string().trim().max(40).optional(),
        instrumental: z.enum(['true', 'false']).optional(),
        category: z.enum(CATEGORY_IDS).optional(),
        settled: z.enum(['true', 'false']).optional(),
        cursor: z.string().max(20_000),
        limit: z.coerce.number().int().min(1).max(50).default(20),
      }).parse(req.query);
      const settled = q.settled === 'true' || !!q.cursor;
      // Settled searches (Enter, a pause, a later page) get the crisis keyword check (no model call, nothing
      // recorded). A crisis phrase gets the support card instead of songs.
      const level = settled ? (await keywordAssessment(q.q)).level : 'none';
      if (level === 'crisis') return res.json({ items: [], nextCursor: null, partial: false, support: true });
      const r = await searchPage({ q: q.q, genre: q.genre, mood: q.mood, instrumental: q.instrumental === 'true', category: q.category, settled }, q.cursor || undefined, q.limit);
      return res.json({ ...(await listJson(req.user!.id, r)), support: level === 'concern' });
    }
    const q = z.object({ q: z.string().trim().min(1).max(100), page: z.coerce.number().int().min(1).max(20).default(1) }).parse(req.query);
    let found: ProviderTrack[] = [];
    let source: 'live' | 'fallback' = 'live';
    try {
      // The old contract pages by number: walk the cursor (each page is cached for a few minutes).
      let cursor: string | undefined;
      for (let n = 1; n <= q.page; n++) {
        const r = await searchPage({ q: q.q, settled: true }, cursor, 20);
        found = n === q.page ? r.items : [];
        if (r.items.every((t) => t.provider === 'local') && r.items.length) source = 'fallback';
        if (!r.nextCursor) break;
        cursor = r.nextCursor;
      }
    } catch (e) {
      if (!(e instanceof ProviderDownError)) throw e;
      source = 'fallback';
    }
    res.json({ source, tracks: await withPersonal(req.user!.id, await upsertTracks((await withAudio(found)).map(legacyTrack))) });
  }),
);

const listQuery = z.object({ cursor: z.string().max(20_000).optional(), limit: z.coerce.number().int().min(1).max(50).default(20) });

musicRouter.get(
  '/music/categories/:id/tracks',
  asyncHandler(async (req, res) => {
    const id = z.enum(CATEGORY_IDS).safeParse(req.params.id);
    if (!id.success) throw notFound();
    const q = listQuery.parse(req.query);
    res.set('Cache-Control', 'private, no-store');
    res.json(await listJson(req.user!.id, await categoryPage(id.data, q.cursor || undefined, q.limit)));
  }),
);

musicRouter.get(
  '/music/trending',
  asyncHandler(async (req, res) => {
    const q = listQuery.parse(req.query);
    res.set('Cache-Control', 'private, no-store');
    res.json(await listJson(req.user!.id, await trendingPage(q.cursor || undefined, q.limit)));
  }),
);

/** One song with its credits (live from the provider). */
musicRouter.get(
  '/music/tracks/:ref',
  asyncHandler(async (req, res) => {
    const ref = refParam(req.params.ref);
    const [t] = await forClient(req.user!.id, [await trackDetails(ref)]);
    res.set('Cache-Control', 'private, no-store');
    res.json(t);
  }),
);

/**
 * A link to play one song, fetched when it's needed. The client plays it without our token; it never
 * contains a key or secret, and nothing about it is stored.
 */
musicRouter.post(
  '/music/tracks/:ref/playback',
  playbackLimiter,
  asyncHandler(async (req, res) => {
    const ref = refParam(req.params.ref);
    const p = parseRef(ref)!;
    const userId = req.user!.id;
    const source = p.provider === 'local' ? 'bundled' : p.provider;
    // Saved songs keep playing when Jamendo's monthly budget is nearly used up.
    const saved = p.provider === 'jamendo' && !!(await prisma.musicTrack.findFirst({
      where: { source, externalId: p.id, OR: [{ favorites: { some: { userId } } }, { items: { some: { playlist: { userId } } } }] },
      select: { id: true },
    }));
    res.set('Cache-Control', 'private, no-store');
    res.json(await playback(ref, saved));
  }),
);

/**
 * Songs in the new shape (by `ref`) as rows the current players and library use, in the order asked.
 * Songs a provider says are gone (or blocked) are left out; when a provider can't be reached, its songs
 * are left out for now too (nothing is marked unavailable).
 */
async function rowsForRefs(refs: string[]): Promise<MusicTrack[]> {
  const found = await lookup(refs);
  const live = refs.map((r) => found.get(r)).filter((v): v is ProviderTrack => !!v && typeof v === 'object');
  return upsertTracks((await withAudio(live)).map(legacyTrack));
}

const refList = z.object({ refs: z.array(z.string().max(120)).min(1).max(50) });

/**
 * Bridge for the new home, category and search lists: their songs (by `ref`) in the shape the players
 * play from (one bulk lookup per provider). Phase 3's player will use the playback endpoint instead.
 */
musicRouter.post(
  '/music/tracks/resolve',
  asyncHandler(async (req, res) => {
    const refs = [...new Set(refList.parse(req.body).refs.map((r) => parseRef(r)).filter((p) => !!p).map((p) => `${p!.provider}:${p!.id}`))];
    res.set('Cache-Control', 'private, no-store');
    res.json({ tracks: refs.length ? await withPersonal(req.user!.id, await rowsForRefs(refs)) : [] });
  }),
);

/** Save a song (by ref) to My Library, the same list as Favourites. Saving twice keeps one row. */
async function saveToLibrary(userId: string, ref: string) {
  const [row] = await rowsForRefs([ref]);
  if (!row) throw new TrackUnavailableError();
  if (!(await prisma.favoriteTrack.findUnique({ where: { userId_trackId: { userId, trackId: row.id } } }))
    && (await prisma.favoriteTrack.count({ where: { userId } })) >= LIMITS.favourites) throw limit('favourites');
  await prisma.favoriteTrack.createMany({ data: [{ userId, trackId: row.id }], skipDuplicates: true });
  return { ref, trackId: row.id, inLibrary: true };
}

/** ♡ on a song in the new shape (older clients). */
musicRouter.post(
  '/music/library',
  asyncHandler(async (req, res) => {
    const ref = refParam(z.object({ ref: z.string().max(120) }).parse(req.body).ref);
    res.status(201).json(await saveToLibrary(req.user!.id, ref));
  }),
);

/** ♡: safe to repeat. */
musicRouter.put(
  '/music/library/:ref',
  asyncHandler(async (req, res) => {
    res.json(await saveToLibrary(req.user!.id, refParam(req.params.ref)));
  }),
);

/**
 * My Library: saved songs, newest first or A–Z, with an optional filter on the name or artist. A song the
 * provider removed stays, marked `available: false`, until the person removes it.
 */
musicRouter.get(
  '/music/library',
  asyncHandler(async (req, res) => {
    const q = z.object({
      sort: z.enum(['newest', 'az']).default('newest'),
      q: z.string().trim().max(100).optional(),
      cursor: z.string().regex(/^\d{1,5}$/).optional(),
      limit: z.coerce.number().int().min(1).max(50).default(50),
    }).parse(req.query);
    const userId = req.user!.id;
    const offset = Number(q.cursor ?? 0);
    const text = q.q ? { contains: q.q, mode: 'insensitive' as const } : undefined;
    const where: Prisma.FavoriteTrackWhereInput = { userId, ...(text ? { track: { OR: [{ title: text }, { artist: text }] } } : {}) };
    const [rows, total] = await Promise.all([
      prisma.favoriteTrack.findMany({
        where,
        include: { track: true },
        orderBy: q.sort === 'az' ? [{ track: { title: 'asc' } }, { createdAt: 'desc' }] : [{ createdAt: 'desc' }, { trackId: 'asc' }],
        skip: offset,
        take: q.limit + 1,
      }),
      prisma.favoriteTrack.count({ where }),
    ]);
    const page = rows.slice(0, q.limit);
    res.set('Cache-Control', 'private, no-store');
    res.json({
      items: await withPersonal(userId, page.map((r) => r.track)),
      nextCursor: rows.length > q.limit ? String(offset + q.limit) : null,
      partial: false,
      total,
    });
  }),
);

/**
 * Just which songs are in My Library (at most LIMITS.favourites): lets a phone or browser put the right
 * hearts on lists it already shows after the library changed on another device.
 */
musicRouter.get(
  '/music/library/refs',
  asyncHandler(async (req, res) => {
    const rows = await prisma.favoriteTrack.findMany({
      where: { userId: req.user!.id },
      select: { track: { select: { source: true, externalId: true } } },
      take: LIMITS.favourites,
    });
    res.set('Cache-Control', 'private, no-store');
    res.json({ refs: rows.map((r) => refOf(r.track.source, r.track.externalId)) });
  }),
);

musicRouter.delete(
  '/music/library/:ref',
  asyncHandler(async (req, res) => {
    const p = parseRef(refParam(req.params.ref))!;
    const source = p.provider === 'local' ? 'bundled' : p.provider;
    await prisma.favoriteTrack.deleteMany({ where: { userId: req.user!.id, track: { source, externalId: p.id } } });
    res.status(204).end();
  }),
);

// ───────────── Recently Played ─────────────

export const RECENT_MAX = 50;

musicRouter.get(
  '/music/recent',
  asyncHandler(async (req, res) => {
    const { limit } = z.object({ limit: z.coerce.number().int().min(1).max(RECENT_MAX).default(RECENT_MAX) }).parse(req.query);
    const userId = req.user!.id;
    const rows = await prisma.musicRecent.findMany({ where: { userId }, include: { track: true }, orderBy: { lastPlayedAt: 'desc' }, take: limit });
    res.set('Cache-Control', 'private, no-store');
    const items = await withPersonal(userId, rows.map((r) => r.track));
    res.json({ items: items.map((t, i) => ({ ...t, playedAt: rows[i].lastPlayedAt })), nextCursor: null, partial: false });
  }),
);

/**
 * A song was listened to (30 s, or half of a song under a minute — the app decides). One row per song: its
 * time moves to now; anything past the latest 50 is removed in the same transaction.
 */
musicRouter.post(
  '/music/recent',
  asyncHandler(async (req, res) => {
    const ref = refParam(z.object({ ref: z.string().max(120) }).parse(req.body).ref);
    const userId = req.user!.id;
    const p = parseRef(ref)!;
    const source = p.provider === 'local' ? 'bundled' : p.provider;
    // A song already saved, played or in a playlist needs no provider lookup.
    const row = (await prisma.musicTrack.findUnique({ where: { source_externalId: { source, externalId: p.id } } })) ?? (await rowsForRefs([ref]))[0];
    if (!row) throw new TrackUnavailableError();
    const now = new Date();
    await prisma.$transaction([
      prisma.musicRecent.upsert({ where: { userId_trackId: { userId, trackId: row.id } }, create: { userId, trackId: row.id, lastPlayedAt: now }, update: { lastPlayedAt: now } }),
      prisma.$executeRaw`
        DELETE FROM music_recent WHERE user_id = ${userId}::uuid AND track_id IN (
          SELECT track_id FROM music_recent WHERE user_id = ${userId}::uuid ORDER BY last_played_at DESC, track_id OFFSET ${RECENT_MAX})`,
    ]);
    // No live "data changed" push for this one: every song would make the person's other screens reload
    // everything (and reshuffle their lists). They pick it up when they come back to the foreground.
    res.locals.quiet = true;
    res.status(201).json({ ref, trackId: row.id, playedAt: now });
  }),
);

/** Clear history (Recently Played only; mood sessions have their own delete). */
musicRouter.delete(
  '/music/recent',
  asyncHandler(async (req, res) => {
    await prisma.musicRecent.deleteMany({ where: { userId: req.user!.id } });
    res.status(204).end();
  }),
);

// ───────────── YouTube links ─────────────

const YT_HOSTS = new Set(['youtube.com', 'www.youtube.com', 'm.youtube.com', 'music.youtube.com', 'youtu.be', 'www.youtu.be']);
/** The 11-character video id from a YouTube URL, or null (other hosts, playlists without a video, junk). */
export function youtubeId(raw: string): string | null {
  let u: URL;
  try {
    u = new URL(raw.trim());
  } catch {
    return null;
  }
  if (!['https:', 'http:'].includes(u.protocol) || !YT_HOSTS.has(u.hostname.toLowerCase())) return null;
  const id = u.hostname.endsWith('youtu.be')
    ? u.pathname.split('/')[1]
    : u.pathname === '/watch'
      ? u.searchParams.get('v')
      : u.pathname.match(/^\/(shorts|embed|live)\/([^/]+)/)?.[2];
  return id && /^[A-Za-z0-9_-]{11}$/.test(id) ? id : null;
}

musicRouter.post(
  '/music/youtube',
  asyncHandler(async (req, res) => {
    const body = z.object({ url: z.string().max(500), mood: mood.optional() }).parse(req.body);
    const userId = req.user!.id;
    const id = youtubeId(body.url);
    if (!id) throw new HttpError(400, 'That doesn’t look like a YouTube video link.', 'invalid_link');
    let title = 'YouTube video';
    let artist = 'YouTube';
    let artworkUrl: string | null = `https://i.ytimg.com/vi/${id}/hqdefault.jpg`;
    try {
      const r = await fetch(`https://www.youtube.com/oembed?format=json&url=${encodeURIComponent(`https://www.youtube.com/watch?v=${id}`)}`, { signal: AbortSignal.timeout(4000) });
      if (r.status === 404 || r.status === 401 || r.status === 400) throw new HttpError(400, 'This video can’t be played outside YouTube, or it doesn’t exist.', 'invalid_link');
      if (r.ok) {
        const o = (await r.json()) as { title?: string; author_name?: string; thumbnail_url?: string };
        title = (o.title ?? title).slice(0, 200);
        artist = (o.author_name ?? artist).slice(0, 200);
        artworkUrl = o.thumbnail_url ?? artworkUrl;
      }
    } catch (e) {
      if (e instanceof HttpError) throw e; // otherwise YouTube is unreachable: keep the defaults
    }
    if ((await prisma.favoriteTrack.count({ where: { userId } })) >= LIMITS.favourites) throw limit('favourites');
    const [track] = await upsertTracks([{
      source: 'youtube', externalId: id, title, artist, durationSec: null, artworkUrl, streamUrl: null, licence: 'YouTube',
      pageUrl: `https://www.youtube.com/watch?v=${id}`, moodTags: body.mood ? [body.mood] : [], energy: 2, instrumental: false,
    }]);
    await prisma.favoriteTrack.createMany({ data: [{ userId, trackId: track.id }], skipDuplicates: true });
    res.status(201).json(trackDto(track, { favourites: new Set([track.id]), opinions: new Map() }));
  }),
);

// ───────────── Favourites ─────────────

musicRouter.get(
  '/music/favorites',
  asyncHandler(async (req, res) => {
    const rows = await prisma.favoriteTrack.findMany({ where: { userId: req.user!.id }, include: { track: true }, orderBy: { createdAt: 'desc' } });
    res.json(await withPersonal(req.user!.id, rows.map((r) => r.track)));
  }),
);

musicRouter.post(
  '/music/favorites',
  asyncHandler(async (req, res) => {
    const { trackId } = z.object({ trackId: uuid }).parse(req.body);
    const userId = req.user!.id;
    await ensureTrack(trackId);
    if ((await prisma.favoriteTrack.count({ where: { userId } })) >= LIMITS.favourites) throw limit('favourites');
    await prisma.favoriteTrack.createMany({ data: [{ userId, trackId }], skipDuplicates: true });
    res.status(201).json({ trackId, favourite: true });
  }),
);

musicRouter.delete(
  '/music/favorites/:trackId',
  asyncHandler(async (req, res) => {
    const trackId = uuid.parse(req.params.trackId);
    await prisma.favoriteTrack.deleteMany({ where: { userId: req.user!.id, trackId } });
    res.status(204).end();
  }),
);

// ───────────── Playlists ─────────────

const playlistFields = {
  name: z.string().trim().min(1).max(60),
  description: z.string().trim().max(200).nullable().optional(),
  mood: mood.nullable().optional(),
  coverEmoji: z.string().trim().max(8).nullable().optional(),
};

/** The crisis keyword check on a playlist name: the name is kept, and the app offers support alongside. */
const nameNeedsSupport = async (name: string) => (await keywordAssessment(name)).level !== 'none';

/** Positions are spaced out, so moving one song changes only its own row (see the position route). */
const GAP = 1024;
const playlistNotFound = () => new HttpError(404, 'This playlist doesn’t exist any more.', 'PLAYLIST_NOT_FOUND');

async function ownPlaylist(userId: string, id: string, { deleted = false } = {}) {
  const p = await prisma.playlist.findUnique({ where: { id } });
  // 404, never 403: don't reveal other people's playlists. A deleted one is only found to restore it.
  if (!p || p.userId !== userId || (p.deletedAt !== null) !== deleted) throw playlistNotFound();
  return p;
}

const summary = (p: { id: string; name: string; description: string | null; mood: MusicMood | null; coverEmoji: string | null; updatedAt: Date; createdAt: Date; _count: { items: number } }) => ({
  id: p.id, name: p.name, description: p.description, mood: p.mood, coverEmoji: p.coverEmoji, trackCount: p._count.items, createdAt: p.createdAt, updatedAt: p.updatedAt,
});

/** `?ref=` (a song) marks the playlists it is already in (the ✓ in "Add to playlist"). */
musicRouter.get(
  '/music/playlists',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const { ref } = z.object({ ref: z.string().max(120).optional() }).parse(req.query);
    const song = ref ? parseRef(ref) : null;
    const [rows, bundled, containing] = await Promise.all([
      prisma.playlist.findMany({ where: { userId, deletedAt: null }, orderBy: { updatedAt: 'desc' }, include: { _count: { select: { items: true } } } }),
      upsertTracks(BUNDLED),
      song
        ? prisma.playlistItem.findMany({
          where: { playlist: { userId, deletedAt: null }, track: { source: song.provider === 'local' ? 'bundled' : song.provider, externalId: song.id } },
          select: { playlistId: true },
        })
        : Promise.resolve(null),
    ]);
    const has = containing ? new Set(containing.map((c) => c.playlistId)) : null;
    const byExt = new Map(bundled.map((t) => [t.externalId, t]));
    const p = await personal(userId, bundled.map((t) => t.id));
    res.json({
      playlists: rows.map((r) => (has ? { ...summary(r), hasSong: has.has(r.id) } : summary(r))),
      starters: STARTERS.map((s) => ({ key: s.key, name: s.name, nameBn: s.nameBn, coverEmoji: s.emoji, mood: s.mood, tracks: s.trackIds.map((x) => trackDto(byExt.get(x)!, p)) })),
    });
  }),
);

musicRouter.post(
  '/music/playlists',
  asyncHandler(async (req, res) => {
    const body = z
      .object({ ...playlistFields, fromStarter: z.string().max(40).optional(), trackIds: z.array(uuid).max(LIMITS.items).optional() })
      .parse(req.body);
    const userId = req.user!.id;
    if ((await prisma.playlist.count({ where: { userId, deletedAt: null } })) >= LIMITS.playlists) throw limit('playlists');
    let trackIds = [...new Set(body.trackIds ?? [])];
    let { mood: m, coverEmoji } = body;
    if (body.fromStarter) {
      const s = STARTERS.find((x) => x.key === body.fromStarter);
      if (!s) throw notFound();
      const rows = await upsertTracks(BUNDLED.filter((t) => s.trackIds.includes(t.externalId)));
      const byExt = new Map(rows.map((r) => [r.externalId, r.id]));
      trackIds = s.trackIds.map((x) => byExt.get(x)!);
      m ??= s.mood;
      coverEmoji ??= s.emoji;
    }
    if (trackIds.length && (await prisma.musicTrack.count({ where: { id: { in: trackIds } } })) !== trackIds.length) throw notFound();
    const p = await prisma.playlist.create({
      data: { userId, name: body.name, description: body.description ?? null, mood: m ?? null, coverEmoji: coverEmoji ?? null, items: { create: trackIds.map((trackId, i) => ({ trackId, position: i * GAP })) } },
      include: { _count: { select: { items: true } } },
    });
    res.status(201).json({ ...summary(p), support: await nameNeedsSupport(body.name) });
  }),
);

musicRouter.get(
  '/music/playlists/:id',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const p = await ownPlaylist(userId, uuid.parse(req.params.id));
    const items = await prisma.playlistItem.findMany({ where: { playlistId: p.id }, orderBy: [{ position: 'asc' }, { addedAt: 'asc' }], include: { track: true } });
    res.json({ ...summary({ ...p, _count: { items: items.length } }), tracks: await withPersonal(userId, items.map((i) => i.track)) });
  }),
);

musicRouter.patch(
  '/music/playlists/:id',
  asyncHandler(async (req, res) => {
    const body = z.object({ ...playlistFields, name: playlistFields.name.optional() }).parse(req.body);
    const p = await ownPlaylist(req.user!.id, uuid.parse(req.params.id));
    const updated = await prisma.playlist.update({ where: { id: p.id }, data: body, include: { _count: { select: { items: true } } } });
    res.json({ ...summary(updated), support: body.name ? await nameNeedsSupport(body.name) : false });
  }),
);

/** Delete: hidden at once and restorable for a day (Undo). Songs stay in My Library. */
musicRouter.delete(
  '/music/playlists/:id',
  asyncHandler(async (req, res) => {
    const p = await ownPlaylist(req.user!.id, uuid.parse(req.params.id));
    await prisma.playlist.update({ where: { id: p.id }, data: { deletedAt: new Date() } });
    res.status(204).end();
  }),
);

musicRouter.post(
  '/music/playlists/:id/restore',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const p = await ownPlaylist(userId, uuid.parse(req.params.id), { deleted: true });
    if ((await prisma.playlist.count({ where: { userId, deletedAt: null } })) >= LIMITS.playlists) throw limit('playlists');
    const r = await prisma.playlist.update({ where: { id: p.id }, data: { deletedAt: null }, include: { _count: { select: { items: true } } } });
    res.json(summary(r));
  }),
);

/** Nightly: playlists deleted more than a day ago go for good. */
export const purgeDeletedPlaylists = () => prisma.playlist.deleteMany({ where: { deletedAt: { lt: addDays(new Date(), -1) } } });

musicRouter.post(
  '/music/playlists/:id/items',
  asyncHandler(async (req, res) => {
    // By the song's row id (older clients) or its ref (catalogue songs, saved on first use).
    const body = z.union([z.object({ trackId: uuid }), z.object({ ref: z.string().max(120) })]).parse(req.body);
    const p = await ownPlaylist(req.user!.id, uuid.parse(req.params.id));
    let trackId: string;
    if ('trackId' in body) trackId = (await ensureTrack(body.trackId)).id;
    else {
      const [row] = await rowsForRefs([refParam(body.ref)]);
      if (!row) throw new TrackUnavailableError();
      trackId = row.id;
    }
    if ((await prisma.playlistItem.count({ where: { playlistId: p.id } })) >= LIMITS.items) throw limit('songs in a playlist');
    // Appended at the end in one statement; adding a track that's already there does nothing.
    const added = await prisma.$executeRaw`
      INSERT INTO playlist_items (playlist_id, track_id, position)
      SELECT ${p.id}::uuid, ${trackId}::uuid, COALESCE(MAX(position), ${-GAP}) + ${GAP} FROM playlist_items WHERE playlist_id = ${p.id}::uuid
      ON CONFLICT DO NOTHING`;
    await prisma.playlist.update({ where: { id: p.id }, data: { updatedAt: new Date() } });
    res.status(201).json({ trackId, added: added > 0 });
  }),
);

musicRouter.delete(
  '/music/playlists/:id/items/:trackId',
  asyncHandler(async (req, res) => {
    const p = await ownPlaylist(req.user!.id, uuid.parse(req.params.id));
    const trackId = await itemTrackId(p.id, req.params.trackId);
    if (trackId) await prisma.playlistItem.deleteMany({ where: { playlistId: p.id, trackId } });
    await prisma.playlist.update({ where: { id: p.id }, data: { updatedAt: new Date() } });
    res.status(204).end();
  }),
);

/** A playlist item: its song row id, or the song's ref ("audius:x"). Null when it isn't in the playlist. */
async function itemTrackId(playlistId: string, raw: string): Promise<string | null> {
  if (uuid.safeParse(raw).success) return raw;
  const r = parseRef(raw);
  if (!r) return null;
  const item = await prisma.playlistItem.findFirst({
    where: { playlistId, track: { source: r.provider === 'local' ? 'bundled' : r.provider, externalId: r.id } },
    select: { trackId: true },
  });
  return item?.trackId ?? null;
}

/**
 * Move one song to `index` (0 = first). It takes a position between its new neighbours, so only its own
 * row changes; when they have no room left between them, the whole list is spaced out again once.
 */
musicRouter.patch(
  '/music/playlists/:id/items/:itemId/position',
  asyncHandler(async (req, res) => {
    const { index } = z.object({ index: z.number().int().min(0).max(LIMITS.items) }).parse(req.body);
    const p = await ownPlaylist(req.user!.id, uuid.parse(req.params.id));
    const trackId = await itemTrackId(p.id, req.params.itemId);
    const items = await prisma.playlistItem.findMany({ where: { playlistId: p.id }, orderBy: [{ position: 'asc' }, { addedAt: 'asc' }], select: { trackId: true, position: true } });
    if (!trackId || !items.some((i) => i.trackId === trackId)) throw notFound();
    const others = items.filter((i) => i.trackId !== trackId);
    const at = Math.min(index, others.length);
    const before = others[at - 1];
    const after = others[at];
    let position: number | null;
    if (!before && !after) position = 0;
    else if (!before) position = after!.position - GAP;
    else if (!after) position = before.position + GAP;
    else position = after.position - before.position > 1 ? Math.floor((before.position + after.position) / 2) : null;
    if (position !== null) {
      await prisma.playlistItem.update({ where: { playlistId_trackId: { playlistId: p.id, trackId } }, data: { position } });
    } else {
      const order = [...others.slice(0, at).map((i) => i.trackId), trackId, ...others.slice(at).map((i) => i.trackId)];
      await prisma.$executeRaw`
        UPDATE playlist_items p SET position = (v.pos - 1) * ${GAP}
        FROM unnest(${order}::uuid[]) WITH ORDINALITY AS v(track_id, pos)
        WHERE p.playlist_id = ${p.id}::uuid AND p.track_id = v.track_id`;
    }
    await prisma.playlist.update({ where: { id: p.id }, data: { updatedAt: new Date() } });
    res.status(204).end();
  }),
);

musicRouter.put(
  '/music/playlists/:id/order',
  asyncHandler(async (req, res) => {
    const { trackIds } = z.object({ trackIds: z.array(uuid).max(LIMITS.items) }).parse(req.body);
    const p = await ownPlaylist(req.user!.id, uuid.parse(req.params.id));
    const current = await prisma.playlistItem.findMany({ where: { playlistId: p.id }, select: { trackId: true } });
    const have = new Set(current.map((c) => c.trackId));
    if (new Set(trackIds).size !== trackIds.length || trackIds.length !== have.size || trackIds.some((t) => !have.has(t))) {
      throw new HttpError(400, 'The new order must list every song in the playlist exactly once.', 'invalid_order');
    }
    // One statement, so the order is never half-applied.
    await prisma.$executeRaw`
      UPDATE playlist_items p SET position = (v.pos - 1) * ${GAP}
      FROM unnest(${trackIds}::uuid[]) WITH ORDINALITY AS v(track_id, pos)
      WHERE p.playlist_id = ${p.id}::uuid AND p.track_id = v.track_id`;
    await prisma.playlist.update({ where: { id: p.id }, data: { updatedAt: new Date() } });
    res.status(204).end();
  }),
);

// ───────────── Opinions, sessions, insights ─────────────

musicRouter.post(
  '/music/tracks/:id/opinion',
  asyncHandler(async (req, res) => {
    const trackId = uuid.parse(req.params.id);
    const body = z.object({ opinion: z.enum(['helped', 'not_for_me']).nullable(), mood: mood.optional() }).parse(req.body);
    const userId = req.user!.id;
    const t = await ensureTrack(trackId);
    if (body.opinion === null) await prisma.trackOpinion.deleteMany({ where: { userId, trackId } });
    else await prisma.trackOpinion.upsert({ where: { userId_trackId: { userId, trackId } }, create: { userId, trackId, opinion: body.opinion }, update: { opinion: body.opinion } });
    // "This helped when I felt X" teaches the catalogue that mood too.
    if (body.opinion === 'helped' && body.mood && !t.moodTags.includes(body.mood)) {
      await prisma.musicTrack.update({ where: { id: trackId }, data: { moodTags: { push: body.mood } } });
    }
    res.json({ trackId, opinion: body.opinion });
  }),
);

musicRouter.post(
  '/music/sessions',
  asyncHandler(async (req, res) => {
    const body = z.object({ mood, fallback: z.boolean().default(false) }).parse(req.body);
    const s = await prisma.listenSession.create({ data: { userId: req.user!.id, mood: body.mood, fallback: body.fallback }, select: { id: true, mood: true, startedAt: true } });
    res.status(201).json(s);
  }),
);

musicRouter.patch(
  '/music/sessions/:id',
  asyncHandler(async (req, res) => {
    const id = uuid.parse(req.params.id);
    const body = z
      .object({ moodAfter: mood.nullable().optional(), trackIds: z.array(uuid).max(200).optional(), seconds: z.number().int().min(0).max(24 * 3600).optional(), ended: z.boolean().optional() })
      .parse(req.body);
    const s = await prisma.listenSession.findUnique({ where: { id } });
    if (!s || s.userId !== req.user!.id) throw notFound();
    const updated = await prisma.listenSession.update({
      where: { id },
      data: {
        ...(body.moodAfter !== undefined ? { moodAfter: body.moodAfter } : {}),
        ...(body.trackIds ? { trackIds: [...new Set(body.trackIds)] } : {}),
        ...(body.seconds !== undefined ? { seconds: body.seconds } : {}),
        ...(body.ended ? { endedAt: new Date() } : {}),
      },
      select: { id: true, mood: true, moodAfter: true, seconds: true, endedAt: true },
    });
    res.json({ ...updated, improved: updated.moodAfter ? improved(updated.mood, updated.moodAfter) : null });
  }),
);

/** At least this many before/after answers before we say anything about what helps. */
export const MIN_INSIGHT = 3;

musicRouter.get(
  '/music/insights',
  asyncHandler(async (req, res) => {
    const rows = await prisma.listenSession.findMany({
      where: { userId: req.user!.id, moodAfter: { not: null } },
      orderBy: { startedAt: 'desc' },
      take: 60,
      select: { mood: true, moodAfter: true },
    });
    const byMood = new Map<MusicMood, { total: number; helped: number }>();
    for (const r of rows) {
      const x = byMood.get(r.mood) ?? { total: 0, helped: 0 };
      if (x.total >= 10) continue; // "the last 10 times"
      x.total++;
      if (improved(r.mood, r.moodAfter!)) x.helped++;
      byMood.set(r.mood, x);
    }
    const best = [...byMood.entries()].filter(([, x]) => x.total >= MIN_INSIGHT).sort((a, b) => b[1].total - a[1].total)[0];
    res.json({ insight: best ? { mood: best[0], helped: best[1].helped, total: best[1].total } : null, sessions: rows.length });
  }),
);

musicRouter.delete(
  '/music/history',
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    await prisma.$transaction([prisma.listenSession.deleteMany({ where: { userId } }), prisma.trackOpinion.deleteMany({ where: { userId } })]);
    res.status(204).end();
  }),
);

/** Provider problems as the app's music error codes (unknown errors still reach the main handler). */
const musicErrors: ErrorRequestHandler = (err, _req, _res, next) => {
  if (err instanceof TrackUnavailableError) return next(new HttpError(410, 'This song isn’t available any more.', 'TRACK_UNAVAILABLE'));
  if (err instanceof ProviderLimitedError || err instanceof ProviderDownError) {
    return next(new HttpError(503, 'Music is having trouble right now. Please try again in a moment.', 'PROVIDER_DOWN'));
  }
  next(err);
};
musicRouter.use(musicErrors);

/** Aggregate music numbers for the admin Analytics page (no individual's songs, ever). */
export async function musicAnalytics(from: Date) {
  const rows = await prisma.$queryRaw<{ mood: MusicMood; sessions: bigint; users: bigint; answered: bigint; fallback: bigint }[]>(Prisma.sql`
    SELECT mood, COUNT(*)::bigint AS sessions, COUNT(DISTINCT user_id)::bigint AS users,
           COUNT(*) FILTER (WHERE mood_after IS NOT NULL)::bigint AS answered,
           COUNT(*) FILTER (WHERE fallback)::bigint AS fallback
    FROM listen_sessions WHERE started_at >= ${from} GROUP BY mood`);
  const [pairs, users] = await Promise.all([
    prisma.listenSession.findMany({ where: { startedAt: { gte: from }, moodAfter: { not: null } }, select: { mood: true, moodAfter: true, userId: true } }),
    prisma.listenSession.findMany({ where: { startedAt: { gte: from } }, distinct: ['userId'], select: { userId: true } }),
  ]);
  return {
    rows,
    users: users.length,
    answeredUsers: new Set(pairs.map((p) => p.userId)).size,
    improvedCount: pairs.filter((p) => improved(p.mood, p.moodAfter!)).length,
    answeredCount: pairs.length,
  };
}
