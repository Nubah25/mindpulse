/**
 * The live catalogue: categories, search and trending across the providers (Audius first, Jamendo second,
 * our bundled tracks last), with one opaque cursor per list.
 *
 * A list is made of "streams" (one provider query each). Every page takes the next block from each stream,
 * so a category keeps going as long as its streams do, and pages never repeat a song: the cursor remembers
 * what was already sent (normalised title + artist + duration ±2 s). Nothing here is stored except the
 * short shared page cache (cache.ts) — never audio, and no catalogue copy.
 */
import crypto from 'node:crypto';
import type { MusicSource } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { allowed, type Purpose } from './budget';
import { cached } from './cache';
import { categories, detectTerms, TRENDING, type CategoryConfig } from './categories';
import { DEFAULT_PAGE, MAX_PAGE, musicConfig } from './config';
import { audius } from './providers/audius';
import { jamendo } from './providers/jamendo';
import { local, localCategory } from './providers/local';
import {
  ProviderDownError, TrackUnavailableError, parseRef, toClient,
  type CategoryId, type MusicProvider, type ProviderId, type ProviderPage, type ProviderTrack, type SearchQuery, type Track,
} from './types';

export const PROVIDERS: Record<ProviderId, MusicProvider> = { audius, jamendo, local };
const SOURCE: Record<ProviderId, MusicSource> = { audius: 'audius', jamendo: 'jamendo', local: 'bundled' };
export const refOf = (source: MusicSource, externalId: string) =>
  `${source === 'bundled' ? 'local' : source}:${externalId}`;

// ───────────── Streams and cursors ─────────────

interface Stream {
  provider: ProviderId;
  kind: 'search' | 'trending';
  q: SearchQuery;
  genre?: string;
  /** Only fetched once `lateOk` (e.g. Jamendo in search: after Enter / a pause, or past the Audius results). */
  late?: boolean;
  purpose: Purpose;
}

interface Cursor {
  /** Which list this cursor belongs to (a cursor from another list starts over). */
  k: string;
  /** Next offset per stream; -1 = that stream is finished. */
  o: number[];
  /** Songs already sent ("hash.duration"), most recent last. */
  h: string[];
  /** The day the list started (UTC), so its order stays the same through a scroll. */
  d: string;
}

const SEEN_MAX = 300;
const sig = (streams: Stream[], extra: string) =>
  crypto.createHash('sha256').update(JSON.stringify([streams.map((s) => [s.provider, s.kind, s.q, s.genre]), extra])).digest('base64url').slice(0, 10);
const today = () => new Date().toISOString().slice(0, 10);

export function encodeCursor(c: Cursor) {
  return Buffer.from(JSON.stringify(c)).toString('base64url');
}
export function decodeCursor(raw: string | undefined, k: string, n: number): Cursor {
  const fresh = { k, o: Array(n).fill(0), h: [], d: today() };
  if (!raw) return fresh;
  try {
    const c = JSON.parse(Buffer.from(raw, 'base64url').toString('utf8')) as Cursor;
    const valid = c && c.k === k && Array.isArray(c.o) && c.o.length === n && c.o.every((x) => Number.isInteger(x) && x >= -1 && x < 100_000) &&
      Array.isArray(c.h) && c.h.every((x) => typeof x === 'string' && x.length < 40) && typeof c.d === 'string';
    return valid ? { ...c, h: c.h.slice(-SEEN_MAX) } : fresh;
  } catch {
    return fresh;
  }
}

const norm = (s: string) => s.toLowerCase().normalize('NFKC').replace(/\(.*?\)|\[.*?\]/g, ' ').replace(/[^\p{L}\p{N}]+/gu, ' ').trim();
const dupKey = (t: ProviderTrack) => crypto.createHash('sha1').update(`${norm(t.title)}|${norm(t.artist)}`).digest('base64url').slice(0, 8);

/** A small seeded random generator (the day's order). */
function seeded(seed: string) {
  let a = crypto.createHash('sha1').update(seed).digest().readUInt32LE(0);
  return () => {
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
function shuffle<T>(xs: T[], rnd: () => number) {
  const a = [...xs];
  for (let i = a.length - 1; i > 0; i--) {
    const j = Math.floor(rnd() * (i + 1));
    [a[i], a[j]] = [a[j], a[i]];
  }
  return a;
}

// ───────────── Blocklist and library ─────────────

let blockedCache: { at: number; refs: Set<string> } | null = null;
export async function blockedRefs(): Promise<Set<string>> {
  if (blockedCache && Date.now() - blockedCache.at < 60_000) return blockedCache.refs;
  const rows = await prisma.musicTrack.findMany({ where: { isBlocked: true }, select: { source: true, externalId: true } });
  blockedCache = { at: Date.now(), refs: new Set(rows.map((r) => refOf(r.source, r.externalId))) };
  return blockedCache.refs;
}
export const invalidateBlocked = () => {
  blockedCache = null;
};

/** Which of these songs are in the person's library (one query). */
export async function libraryRefs(userId: string, refs: string[]): Promise<Set<string>> {
  const by = new Map<MusicSource, string[]>();
  for (const r of refs) {
    const p = parseRef(r);
    if (p) by.set(SOURCE[p.provider], [...(by.get(SOURCE[p.provider]) ?? []), p.id]);
  }
  if (!by.size) return new Set();
  const rows = await prisma.favoriteTrack.findMany({
    where: { userId, track: { OR: [...by.entries()].map(([source, ids]) => ({ source, externalId: { in: ids } })) } },
    select: { track: { select: { source: true, externalId: true } } },
  });
  return new Set(rows.map((r) => refOf(r.track.source, r.track.externalId)));
}

// ───────────── Paging ─────────────

export interface ListResult {
  items: ProviderTrack[];
  nextCursor: string | null;
  partial: boolean;
}

interface Rules {
  excludeMoods?: string[];
  noExplicit?: boolean;
  /** Leave out heavy titles (every list MindPulse picks; not search). */
  noHeavy?: boolean;
  minDurationSec?: number;
  instrumentalOnly?: boolean;
  /** Most songs by one artist on a page. */
  perArtist?: number;
  /** Interleave streams (categories) or rank by text match, then popularity (search). */
  order: 'interleave' | 'relevance';
  text?: string;
  /** Fetch `late` streams too. */
  lateOk?: boolean;
  /** Fetch late streams once every earlier stream is finished. */
  lateWhenDone?: boolean;
  /** Songs that open the first page as they are (the team's picks); the streams never repeat them. */
  first?: ProviderTrack[];
}

async function block(s: Stream, offset: number, size: number, ttl: number): Promise<ProviderPage> {
  const p = PROVIDERS[s.provider];
  const key = `blk|${s.provider}|${s.kind}|${JSON.stringify(s.q)}|${s.genre ?? ''}|${offset}|${size}`;
  return cached(key, ttl, () => (s.kind === 'trending' ? p.trending({ offset, limit: size }, s.genre) : p.search(s.q, { offset, limit: size })));
}

const tokens = (s: string) => norm(s).split(' ').filter((w) => w.length > 1);
function textScore(t: ProviderTrack, words: string[]) {
  if (!words.length) return 0;
  const hay = ` ${norm(`${t.title} ${t.artist}`)} `;
  return words.filter((w) => hay.includes(` ${w}`)).length / words.length;
}

async function page(listKey: string, streams: Stream[], rawCursor: string | undefined, limit: number, rules: Rules, ttl: number): Promise<ListResult> {
  limit = Math.max(1, Math.min(MAX_PAGE, limit));
  const k = sig(streams, listKey);
  const cur = decodeCursor(rawCursor, k, streams.length);
  const rnd = seeded(`${listKey}|${cur.d}`);
  const size = Math.max(5, Math.min(MAX_PAGE, Math.ceil(limit / Math.max(1, streams.filter((s) => !s.late || rules.lateOk).length))));
  // Read alongside the first provider call, not before it.
  const blockedRead = blockedRefs();
  blockedRead.catch(() => undefined); // reported where it's awaited below
  const seen = new Map<string, number[]>();
  for (const h of cur.h) {
    const [key, d] = h.split('.');
    seen.set(key, [...(seen.get(key) ?? []), Number(d)]);
  }
  const isDup = (t: ProviderTrack) => (seen.get(dupKey(t)) ?? []).some((d) => Math.abs(d - t.durationSec) <= 2);
  const out: ProviderTrack[] = [];
  const perArtist = new Map<string, number>();
  let partial = false;
  let anyOk = false;
  const take = (t: ProviderTrack) => {
    perArtist.set(t.artistKey, (perArtist.get(t.artistKey) ?? 0) + 1);
    const key = dupKey(t);
    seen.set(key, [...(seen.get(key) ?? []), t.durationSec]);
    cur.h.push(`${key}.${t.durationSec}`);
    out.push(t);
  };
  if (!rawCursor && rules.first?.length) {
    const blocked = await blockedRead;
    for (const t of rules.first) if (out.length < limit && !blocked.has(t.ref) && !isDup(t)) take(t);
  }

  // Filters (repeats, blocked, artist limit) often drop a few songs. A page that is nearly full goes out as it
  // is: the cursor carries on from there, and topping it up would make the person wait for another provider call.
  const enough = Math.ceil(limit * 0.75);
  for (let round = 0; round < 3 && out.length < enough; round++) {
    const earlyDone = streams.every((s, i) => s.late || cur.o[i] === -1);
    const active = streams
      .map((s, i) => ({ s, i }))
      .filter(({ s, i }) => cur.o[i] !== -1 && (!s.late || rules.lateOk || (rules.lateWhenDone && earlyDone)));
    if (!active.length) break;
    const results = await Promise.all(
      active.map(async ({ s, i }) => {
        if (!PROVIDERS[s.provider].enabled() || !(await allowed(s.provider, s.purpose))) {
          cur.o[i] = -1;
          return { i, items: [] as ProviderTrack[] };
        }
        try {
          const r = await block(s, cur.o[i], size, ttl);
          anyOk = true;
          cur.o[i] = r.done ? -1 : cur.o[i] + size;
          return { i, items: r.items };
        } catch (e) {
          if (!(e instanceof ProviderDownError)) throw e;
          partial = true; // keep its offset: the next page tries again
          return { i, items: [] as ProviderTrack[] };
        }
      }),
    );
    const blocked = await blockedRead;
    // Candidates in stream order (categories: the day's rotation; each block lightly shuffled for the day).
    let lists = results.map((r) => ({ i: r.i, items: rules.order === 'interleave' ? shuffle(r.items, rnd) : r.items }));
    if (rules.order === 'interleave') {
      const start = Math.floor(rnd() * Math.max(1, lists.length));
      lists = [...lists.slice(start), ...lists.slice(0, start)];
    }
    const candidates: ProviderTrack[] = [];
    if (rules.order === 'interleave') {
      for (let j = 0; lists.some((l) => j < l.items.length); j++) for (const l of lists) if (j < l.items.length) candidates.push(l.items[j]);
    } else {
      const words = tokens(rules.text ?? '');
      const all = lists.flatMap((l) => l.items);
      // Popularity is only comparable within a provider: rank by text match, then each provider's own order.
      candidates.push(...all.map((t, n) => ({ t, n, s: textScore(t, words) })).sort((a, b) => b.s - a.s || (a.t.provider === b.t.provider ? b.t.popularity - a.t.popularity : a.n - b.n)).map((x) => x.t));
    }
    for (const t of candidates) {
      if (out.length >= limit) break;
      if (blocked.has(t.ref) || isDup(t)) continue;
      if (rules.excludeMoods?.includes(t.mood ?? '')) continue;
      if (rules.noExplicit && t.explicit) continue;
      if (rules.noHeavy && t.heavy) continue;
      if (rules.minDurationSec && t.durationSec && t.durationSec < rules.minDurationSec) continue;
      if (rules.instrumentalOnly && t.instrumental === false) continue;
      if (rules.perArtist && (perArtist.get(t.artistKey) ?? 0) >= rules.perArtist) continue;
      take(t);
    }
  }
  // Nothing could be asked (all down, switched off or out of budget): the caller falls back to our own tracks.
  if (!anyOk && (partial || !rawCursor)) throw new ProviderDownError(streams[0]?.provider ?? 'audius', 'no provider answered');
  cur.h = cur.h.slice(-SEEN_MAX);
  const finished = cur.o.every((x, i) => x === -1 || (streams[i].late && !rules.lateOk && !rules.lateWhenDone));
  return { items: out, nextCursor: finished ? null : encodeCursor(cur), partial };
}

// ───────────── Categories, trending, search ─────────────

function categoryStreams(c: CategoryConfig): Stream[] {
  const streams: Stream[] = [];
  // Popular songs with the category's genres and moods (none set: no such stream, never "popular anything").
  if (c.audius.genres.length || c.audius.moods.length) {
    streams.push({ provider: 'audius', kind: 'search', q: { text: '', genres: c.audius.genres, moods: c.audius.moods, sort: 'popular' }, purpose: 'browse' });
  }
  streams.push(...c.audius.words.map((w): Stream => ({ provider: 'audius', kind: 'search', q: { text: w, genres: c.audius.genres, sort: 'relevant' }, purpose: 'browse' })));
  if (c.jamendo.tags.length) {
    streams.push({ provider: 'jamendo', kind: 'search', q: { text: '', tags: c.jamendo.tags, instrumental: c.preferInstrumental || undefined, sort: 'popular' }, purpose: 'browse' });
  }
  streams.push(...c.jamendo.words.map((w): Stream => ({ provider: 'jamendo', kind: 'search', q: { text: w, sort: 'relevant' }, purpose: 'browse' })));
  return streams;
}

/** The team's handpicked songs that can be played now, in their order (a source that can't be reached: skipped). */
export async function pinnedTracks(refs: string[]): Promise<ProviderTrack[]> {
  if (!refs.length) return [];
  const found = await lookup(refs);
  return refs.map((r) => found.get(r)).filter((v): v is ProviderTrack => !!v && typeof v === 'object');
}

export async function categoryPage(id: CategoryId, cursor: string | undefined, limit = DEFAULT_PAGE): Promise<ListResult> {
  const c = (await categories())[id];
  if (!c.enabled) return { items: [], nextCursor: null, partial: false };
  try {
    // Handpicked songs open the first page. A source that can't be reached only costs those songs.
    const first = cursor ? [] : await pinnedTracks(c.pinned).catch(() => []);
    return await page(`cat:${id}`, categoryStreams(c), cursor, limit, {
      order: 'interleave', excludeMoods: c.excludeMoods, noExplicit: c.noExplicit, noHeavy: true, minDurationSec: c.minDurationSec, perArtist: 2, lateOk: true, first,
    }, musicConfig.browseCacheSeconds());
  } catch (e) {
    // Both providers down: our own calm tracks, so the row is never empty.
    if (e instanceof ProviderDownError && !cursor) return { items: localCategory(id), nextCursor: null, partial: true };
    throw e;
  }
}

export async function trendingPage(cursor: string | undefined, limit = DEFAULT_PAGE): Promise<ListResult> {
  const streams = TRENDING.genres.map((g): Stream => ({ provider: 'audius', kind: 'trending', q: { text: '' }, genre: g, purpose: 'browse' }));
  return page('trending', streams, cursor, limit, { order: 'interleave', excludeMoods: TRENDING.excludeMoods, noExplicit: true, noHeavy: true, perArtist: 2, lateOk: true }, musicConfig.browseCacheSeconds());
}

export interface SearchInput {
  q: string;
  genre?: string;
  mood?: string;
  instrumental?: boolean;
  /** A filter chip (Calm, Sleep…): that category's genres, moods, tags and exclusions, as if its word was typed. */
  category?: CategoryId;
  /** Enter pressed, typing paused, or a later page: Jamendo joins (it has a small request budget). */
  settled?: boolean;
}

const INSTRUMENTAL_GENRES = ['Ambient', 'Classical', 'Lo-Fi', 'Soundtrack'];

export async function searchPage(input: SearchInput, cursor: string | undefined, limit = DEFAULT_PAGE): Promise<ListResult> {
  const text = input.q.trim();
  const detected = detectTerms(text);
  const english = detected.english;
  const cats = input.category ? [input.category, ...detected.categories.filter((x) => x !== input.category)] : detected.categories;
  const conf = await categories();
  const cat = cats[0] ? conf[cats[0]] : null;
  const genres = input.genre ? [input.genre] : input.instrumental ? INSTRUMENTAL_GENRES : undefined;
  const moods = input.mood ? [input.mood] : undefined;
  const streams: Stream[] = [
    { provider: 'audius', kind: 'search', q: { text, genres, moods, sort: 'relevant' }, purpose: 'search' },
  ];
  // "ঘুম", "calm piano"…: the category's filters too, with any translated words (always alongside the original text).
  const extra = english.filter((w) => !cats.includes(w as CategoryId)).join(' ');
  // A category with no genres or moods (Bangla) adds nothing here: it would only be "popular anything".
  if (cat && (extra || genres || moods || cat.audius.genres.length || cat.audius.moods.length)) {
    streams.push({ provider: 'audius', kind: 'search', q: { text: extra, genres: genres ?? cat.audius.genres, moods: moods ?? cat.audius.moods, sort: 'popular' }, purpose: 'search' });
  } else if (english.length) {
    streams.push({ provider: 'audius', kind: 'search', q: { text: english.join(' '), genres, moods, sort: 'relevant' }, purpose: 'search' });
  }
  streams.push({ provider: 'jamendo', kind: 'search', q: { text: [text, ...english].join(' ').trim(), tags: cat?.jamendo.tags, instrumental: input.instrumental }, late: true, purpose: 'search' });
  const rules: Rules = {
    order: 'relevance', text: [text, ...english].join(' '), lateOk: !!input.settled || !!cursor, lateWhenDone: true,
    excludeMoods: cat?.excludeMoods, instrumentalOnly: input.instrumental, perArtist: 4,
  };
  try {
    return await page(`search:${JSON.stringify(input.genre ?? '')}:${input.mood ?? ''}:${input.instrumental ? 1 : 0}:${input.category ?? ''}`, streams, cursor, limit, rules, musicConfig.searchCacheSeconds());
  } catch (e) {
    if (e instanceof ProviderDownError && !cursor) {
      const r = await local.search({ text: [text, ...english].join(' ') }, { offset: 0, limit });
      if (r.items.length) return { items: r.items, nextCursor: null, partial: true };
    }
    throw e;
  }
}

// ───────────── Saved songs: live details, availability, playback ─────────────

export type Lookup = ProviderTrack | 'unavailable' | 'unknown';

/**
 * Live details for saved songs (one bulk call per provider). 'unknown' = the provider couldn't be reached:
 * the song is NOT marked unavailable. A confirmed removal marks it; a song that comes back is restored.
 */
export async function lookup(refs: string[]): Promise<Map<string, Lookup>> {
  const out = new Map<string, Lookup>();
  const blocked = await blockedRefs();
  const by = new Map<ProviderId, string[]>();
  for (const r of new Set(refs)) {
    const p = parseRef(r);
    if (!p) continue;
    if (blocked.has(r)) {
      out.set(r, 'unavailable');
      continue;
    }
    by.set(p.provider, [...(by.get(p.provider) ?? []), p.id]);
  }
  await Promise.all(
    [...by.entries()].map(async ([provider, ids]) => {
      const prov = PROVIDERS[provider];
      if (!prov.enabled() || !(await allowed(provider, 'saved'))) {
        for (const id of ids) out.set(`${provider}:${id}`, 'unknown');
        return;
      }
      try {
        const sorted = [...ids].sort();
        // Memory only: saved songs' details aren't kept in the shared cache.
        const found = await cached(`get|${provider}|${sorted.join(',')}`, musicConfig.browseCacheSeconds(), async () => Object.fromEntries(await prov.getTracks(sorted)), { shared: false });
        const gone: string[] = [];
        const back: string[] = [];
        for (const id of ids) {
          const v = (found as Record<string, ProviderTrack | 'unavailable'>)[id] ?? 'unavailable';
          out.set(`${provider}:${id}`, v);
          (v === 'unavailable' ? gone : back).push(id);
        }
        if (provider !== 'local') void markAvailability(SOURCE[provider], gone, back).catch(() => undefined);
      } catch (e) {
        if (!(e instanceof ProviderDownError)) throw e;
        for (const id of ids) out.set(`${provider}:${id}`, 'unknown');
      }
    }),
  );
  return out;
}

async function markAvailability(source: MusicSource, gone: string[], back: string[]) {
  const now = new Date();
  if (gone.length) await prisma.musicTrack.updateMany({ where: { source, externalId: { in: gone } }, data: { availability: 'unavailable', lastCheckedAt: now } });
  if (back.length) await prisma.musicTrack.updateMany({ where: { source, externalId: { in: back } }, data: { availability: 'ok', lastCheckedAt: now } });
}

/** One song, live. Throws TrackUnavailableError if it's gone or blocked. */
export async function trackDetails(ref: string): Promise<ProviderTrack> {
  const v = (await lookup([ref])).get(ref);
  if (v === 'unknown') throw new ProviderDownError(parseRef(ref)?.provider ?? 'audius', 'unreachable');
  if (!v || v === 'unavailable') throw new TrackUnavailableError();
  return v;
}

/** A playable link for one song, fetched when it's needed (never stored). */
export async function playback(ref: string, saved: boolean): Promise<{ url: string; expiresAt: string | null }> {
  const p = parseRef(ref);
  if (!p) throw new TrackUnavailableError();
  if ((await blockedRefs()).has(ref)) throw new TrackUnavailableError();
  const prov = PROVIDERS[p.provider];
  if (!prov.enabled()) throw new ProviderDownError(p.provider, 'disabled');
  if (!(await allowed(p.provider, saved ? 'saved' : 'browse'))) throw new ProviderDownError(p.provider, 'budget');
  return prov.resolvePlayback(p.id);
}

/** Client shape with the library heart set. */
export async function forClient(userId: string, items: ProviderTrack[]): Promise<Track[]> {
  const lib = await libraryRefs(userId, items.map((t) => t.ref));
  return items.map((t) => toClient(t, lib.has(t.ref)));
}

/**
 * Nightly: remove provider song references nobody uses any more (not saved, in no playlist, no opinion,
 * not recently played),
 * at least a day old. Blocked songs are kept.
 */
export function pruneMusicTracks() {
  return prisma.$executeRaw`
    DELETE FROM music_tracks t
    WHERE t.source IN ('jamendo', 'audius') AND NOT t.is_blocked AND t.created_at < now() - interval '1 day'
      AND NOT EXISTS (SELECT 1 FROM favorite_tracks f WHERE f.track_id = t.id)
      AND NOT EXISTS (SELECT 1 FROM playlist_items i WHERE i.track_id = t.id)
      AND NOT EXISTS (SELECT 1 FROM track_opinions o WHERE o.track_id = t.id)
      AND NOT EXISTS (SELECT 1 FROM music_recent r WHERE r.track_id = t.id)`;
}
