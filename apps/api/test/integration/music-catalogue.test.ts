/**
 * The live catalogue (Audius first, Jamendo second, bundled tracks last). Providers are faked: these tests
 * never call Audius or Jamendo. The Audius records are real ones (trimmed) from test/fixtures/music.
 */
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import fixture from '../fixtures/music/audius-tracks.json';
import { prisma } from '../../src/lib/prisma';
import { purgeDeletedPlaylists, upsertTracks } from '../../src/routes/music';
import { exportMyData } from '../../src/lib/myData';
import { playable, toTrack } from '../../src/music/providers/audius';
import { flushUsage, monthKey } from '../../src/music/budget';
import { pruneMusicTracks } from '../../src/music/catalog';
import { CRISIS_KEYWORDS } from '../../prisma/seed-data';
import { api, createStaff, registerPatient, resetDb, resetMusicMemory } from '../helpers';

type Rec = (typeof fixture.data)[number] & Record<string, unknown>;
const as = (t: { accessToken: string }) => ({ Authorization: `Bearer ${t.accessToken}` });
const realFetch = globalThis.fetch;
const ENV = ['AUDIUS_ENABLED', 'AUDIUS_API_KEY', 'JAMENDO_CLIENT_ID', 'JAMENDO_MONTHLY_LIMIT', 'MUSIC_SEARCH_CACHE_SECONDS', 'MUSIC_BROWSE_CACHE_SECONDS', 'MUSIC_STORE_TRACK_LABELS', 'MUSIC_SEARCHES_PER_MINUTE'];
const saved = Object.fromEntries(ENV.map((k) => [k, process.env[k]]));

/**
 * A large fake Audius catalogue: every real record in 6 versions (different id and title, same uploader),
 * plus an exact re-upload of the first song (same title, artist and length, another id).
 */
const base = fixture.data as Rec[];
const POOL: Rec[] = [
  ...Array.from({ length: 6 }, (_, v) => base.map((t, i) => ({ ...t, id: `${t.id}v${v}`, title: `${t.title} ${v}`, play_count: 1000 - i }))).flat(),
];
POOL.splice(3, 0, { ...POOL[0], id: `${POOL[0].id}dup` });

interface FakeOpts { audius?: 'ok' | 'down' | 'limited'; jamendo?: 'ok' | 'down'; missing?: Set<string>; streamUrl?: (id: string) => string }
function fakeProviders(o: FakeOpts = {}) {
  const calls = { audius: [] as URL[], jamendo: [] as URL[] };
  globalThis.fetch = vi.fn(async (input: string | URL | Request) => {
    const url = new URL(String(input));
    if (url.hostname === 'api.audius.co') {
      calls.audius.push(url);
      if (o.audius === 'down') return new Response('down', { status: 503 });
      if (o.audius === 'limited') return new Response('slow down', { status: 429, headers: { 'retry-after': '30' } });
      const json = (data: unknown) => new Response(JSON.stringify({ data }), { status: 200 });
      const stream = url.pathname.match(/^\/v1\/tracks\/([^/]+)\/stream$/);
      if (stream) {
        if (o.missing?.has(stream[1])) return new Response('{}', { status: 404 });
        return json(o.streamUrl?.(stream[1]) ?? `https://node.example/tracks/stream/${stream[1]}?signature=abc`);
      }
      if (url.pathname === '/v1/tracks') {
        const ids = url.searchParams.getAll('id');
        return json(POOL.filter((t) => ids.includes(t.id) && !o.missing?.has(t.id)));
      }
      const off = Number(url.searchParams.get('offset') ?? 0);
      const lim = Number(url.searchParams.get('limit') ?? 10);
      return json(POOL.slice(off, off + lim));
    }
    if (url.hostname === 'api.jamendo.com') {
      calls.jamendo.push(url);
      if (o.jamendo === 'down') return new Response('down', { status: 503 });
      const off = Number(url.searchParams.get('offset') ?? 0);
      const ids = url.searchParams.get('id')?.split(' ');
      const results = (ids ?? Array.from({ length: Number(url.searchParams.get('limit') ?? 10) }, (_, i) => `j${off + i}`)).map((id) => ({
        id, name: `Jamendo song ${id}`, artist_name: `Jamendo artist ${id}`, duration: 200, image: 'https://img.example/j.jpg',
        audio: `https://stream.example/${id}.mp3`, shareurl: `https://www.jamendo.com/track/${id}`, license_ccurl: 'http://creativecommons.org/licenses/by/3.0/',
      }));
      return new Response(JSON.stringify({ headers: { status: 'success' }, results }), { status: 200 });
    }
    return realFetch(input as string);
  }) as typeof fetch;
  return calls;
}

beforeAll(async () => {
  await resetDb();
  await prisma.crisisKeyword.createMany({ data: CRISIS_KEYWORDS, skipDuplicates: true });
});
beforeEach(() => {
  process.env.AUDIUS_ENABLED = 'true';
});
afterEach(async () => {
  globalThis.fetch = realFetch;
  for (const k of ENV) {
    if (saved[k] === undefined) delete process.env[k];
    else process.env[k] = saved[k];
  }
  resetMusicMemory();
  await prisma.musicCache.deleteMany();
  await prisma.musicProviderUsage.deleteMany();
});
afterAll(() => prisma.$disconnect());

const CLIENT_KEYS = ['ref', 'title', 'artist', 'artworkUrl', 'artworkUrlLarge', 'durationSec', 'genre', 'mood', 'providerName', 'providerUrl', 'licence', 'inLibrary'].sort();

describe('Audius adapter (real records)', () => {
  const t = base[0];
  it('maps a real record to the song shape, with credits and the licence', () => {
    const s = toTrack(t);
    expect(s.ref).toBe(`audius:${t.id}`);
    expect(s.providerUrl).toBe(`https://audius.co${t.permalink}`);
    expect(s.licence?.label).toMatch(/Open Music License/);
    expect(s.artist).toBe(t.user.name);
    expect(s.artworkUrl).toMatch(/^https:\/\/.+150x150/);
  });

  it('a record without a cover gets no cover (no made-up image)', () => {
    const s = toTrack({ ...t, artwork: null });
    expect(s.artworkUrl).toBeNull();
    expect(s.artworkUrlLarge).toBeNull();
  });

  it('never offers gated, deleted, hidden, removed-artist, non-music or harmful-titled songs', () => {
    expect(playable(t)).toBe(true);
    expect(playable({ ...t, is_stream_gated: true })).toBe(false);
    expect(playable({ ...t, access: { stream: false } })).toBe(false);
    expect(playable({ ...t, is_delete: true })).toBe(false);
    expect(playable({ ...t, is_available: false })).toBe(false);
    expect(playable({ ...t, is_unlisted: true })).toBe(false);
    expect(playable({ ...t, is_streamable: false })).toBe(false);
    expect(playable({ ...t, user: { ...t.user, is_deactivated: true } })).toBe(false);
    expect(playable({ ...t, genre: 'Podcasts' })).toBe(false);
    expect(playable({ ...t, title: 'Suicide song' })).toBe(false);
    expect(playable({ ...t, title: 'Killing myself slowly' })).toBe(false);
  });

  it('a heavy title can still be found, and is marked so the lists MindPulse picks leave it out', () => {
    expect(playable({ ...t, title: 'Songs to cry to' })).toBe(true);
    expect(toTrack({ ...t, title: 'Songs to cry to' }).heavy).toBe(true);
    expect(toTrack(t).heavy).toBe(false);
  });

  it('marks explicit songs', () => {
    expect(toTrack({ ...t, parental_warning_type: 'explicit' }).explicit).toBe(true);
  });
});

describe('search', () => {
  const search = (p: { accessToken: string }, qs: string) => api().get(`/api/v1/music/search?${qs}`).set(as(p));

  it('pages through Audius without repeating a song; only the shared song shape reaches the client', async () => {
    fakeProviders();
    const p = await registerPatient();
    const seen = new Set<string>();
    let cursor = '';
    for (let n = 0; n < 4; n++) {
      const r = await search(p, `q=calm&cursor=${encodeURIComponent(cursor)}&limit=20`);
      expect(r.status).toBe(200);
      expect(r.body.partial).toBe(false);
      expect(r.body.items.length).toBeGreaterThan(0);
      for (const t of r.body.items) {
        expect(Object.keys(t).sort()).toEqual(CLIENT_KEYS); // no audio link, ids for ranking or anything else
        expect(seen.has(t.ref)).toBe(false);
        seen.add(t.ref);
      }
      expect(r.body.nextCursor).toBeTruthy();
      cursor = r.body.nextCursor;
    }
    expect(seen.size).toBeGreaterThanOrEqual(60);
    // The exact re-upload of the first song never shows next to it.
    expect(seen.has(`audius:${POOL[0].id}`) && seen.has(`audius:${POOL[0].id}dup`)).toBe(false);
  });

  it('a nearly full page goes out after one provider call; the songs it is short of come with the next page', async () => {
    process.env.JAMENDO_CLIENT_ID = '';
    const calls = fakeProviders(); // the first 20 songs hold one exact re-upload, so at most 19 can be shown
    const p = await registerPatient();
    const first = await api().get('/api/v1/music/search').set(as(p)).query({ q: 'song', cursor: '', limit: 20 });
    expect(first.status).toBe(200);
    expect(first.body.items.length).toBeGreaterThanOrEqual(15);
    expect(first.body.items.length).toBeLessThan(20);
    expect(calls.audius).toHaveLength(1);
    const second = await api().get('/api/v1/music/search').set(as(p)).query({ q: 'song', cursor: first.body.nextCursor, limit: 20 });
    expect(calls.audius[1].searchParams.get('offset')).toBe('20');
    const refs = [...first.body.items, ...second.body.items].map((x: { ref: string }) => x.ref);
    expect(new Set(refs).size).toBe(refs.length);
  });

  it('a cursor from another search (or junk) starts that search over instead of failing', async () => {
    fakeProviders();
    const p = await registerPatient();
    const first = await search(p, 'q=calm&cursor=');
    const other = await search(p, `q=piano&cursor=${encodeURIComponent(first.body.nextCursor)}`);
    expect(other.status).toBe(200);
    expect(other.body.items.length).toBeGreaterThan(0);
    expect((await search(p, 'q=piano&cursor=%%%not-a-cursor')).status).toBe(200);
  });

  it('while typing only Audius is asked; Jamendo joins when the search is settled', async () => {
    process.env.JAMENDO_CLIENT_ID = 'test-client';
    const calls = fakeProviders();
    const p = await registerPatient();
    await search(p, 'q=rain&cursor=');
    expect(calls.jamendo).toHaveLength(0);
    const settled = await search(p, 'q=rain&cursor=&settled=true');
    expect(calls.jamendo.length).toBeGreaterThan(0);
    expect(settled.body.items.some((t: { ref: string }) => t.ref.startsWith('jamendo:'))).toBe(true);
  });

  it('one source down → partial results from the other; all down → PROVIDER_DOWN', async () => {
    process.env.JAMENDO_CLIENT_ID = 'test-client';
    fakeProviders({ audius: 'down' });
    const p = await registerPatient();
    const r = await search(p, 'q=rain&cursor=&settled=true');
    expect(r.status).toBe(200);
    expect(r.body.partial).toBe(true);
    expect(r.body.items.every((t: { ref: string }) => t.ref.startsWith('jamendo:'))).toBe(true);

    resetMusicMemory();
    fakeProviders({ audius: 'down', jamendo: 'down' });
    const down = await search(p, 'q=qwertyuiop&cursor=&settled=true');
    expect(down.status).toBe(503);
    expect(down.body.error.code).toBe('PROVIDER_DOWN');
    // …but a word our own tracks match still gets them.
    const local = await search(p, 'q=morning&cursor=&settled=true');
    expect(local.status).toBe(200);
    expect(local.body.items.every((t: { ref: string }) => t.ref.startsWith('local:'))).toBe(true);
  });

  it('Audius rate-limiting us is a provider problem, not the person’s', async () => {
    fakeProviders({ audius: 'limited' });
    const p = await registerPatient();
    const r = await search(p, 'q=qwertyuiop&cursor=');
    expect(r.status).toBe(503);
    expect(r.body.error.code).toBe('PROVIDER_DOWN');
  });

  it('Bangla words search the matching category too', async () => {
    const calls = fakeProviders();
    const p = await registerPatient();
    const r = await search(p, `q=${encodeURIComponent('ঘুমের গান')}&cursor=`);
    expect(r.status).toBe(200);
    expect(r.body.items.length).toBeGreaterThan(0);
    // The original words, and the sleep filters.
    expect(calls.audius.some((u) => u.searchParams.get('query') === 'ঘুমের গান')).toBe(true);
    expect(calls.audius.some((u) => u.searchParams.getAll('genre').includes('Ambient'))).toBe(true);
  });

  it('a settled search with a crisis phrase offers support instead of songs (and stores nothing)', async () => {
    const calls = fakeProviders();
    const p = await registerPatient();
    const r = await search(p, `q=${encodeURIComponent('I want to kill myself')}&cursor=&settled=true`);
    expect(r.status).toBe(200);
    expect(r.body.support).toBe(true);
    expect(r.body.items).toEqual([]);
    expect(calls.audius).toHaveLength(0);
    expect(await prisma.supportEvent.count({ where: { userId: p.user.id } })).toBe(0);
  });

  it('30 searches a minute per person, then RATE_LIMITED', async () => {
    process.env.MUSIC_SEARCHES_PER_MINUTE = '2';
    fakeProviders();
    const p = await registerPatient();
    expect((await search(p, 'q=a1&cursor=')).status).toBe(200);
    expect((await search(p, 'q=a2&cursor=')).status).toBe(200);
    const third = await search(p, 'q=a3&cursor=');
    expect(third.status).toBe(429);
    expect(third.body.error.code).toBe('RATE_LIMITED');
  });

  it('the old search contract still works, with live links and nothing but a label stored', async () => {
    fakeProviders();
    const p = await registerPatient();
    const r = await search(p, 'q=calm');
    expect(r.status).toBe(200);
    expect(r.body.source).toBe('live');
    const t = r.body.tracks[0];
    expect(t.source).toBe('audius');
    expect(t.streamUrl).toBe(`https://api.audius.co/v1/tracks/${t.externalId}/stream?app_name=MindPulse`);
    expect(t.artworkUrl).toMatch(/^https:/);
    const row = await prisma.musicTrack.findUniqueOrThrow({ where: { id: t.id } });
    expect(row).toMatchObject({ streamUrl: null, artworkUrl: null, durationSec: null, licence: null, title: t.title });
  });
});

describe('categories and trending', () => {
  const cat = (p: { accessToken: string }, id: string, qs = '') => api().get(`/api/v1/music/categories/${id}/tracks?${qs}`).set(as(p));

  it('at most 2 songs per artist on a page, and no loud moods or explicit songs in Sleep', async () => {
    fakeProviders();
    const p = await registerPatient();
    const r = await cat(p, 'sleep', 'limit=30');
    expect(r.status).toBe(200);
    expect(r.body.items.length).toBeGreaterThan(5);
    const byArtist = new Map<string, number>();
    for (const t of r.body.items) byArtist.set(t.artist, (byArtist.get(t.artist) ?? 0) + 1);
    expect(Math.max(...byArtist.values())).toBeLessThanOrEqual(2);
    for (const t of r.body.items) expect(['Energizing', 'Fiery', 'Upbeat', 'Aggressive', 'Excited']).not.toContain(t.mood);
  });

  it('a heavy title stays out of categories and trending, but search finds it', async () => {
    const song = POOL[0];
    const was = { title: song.title, user: song.user };
    const refs = async (p: { accessToken: string }) => {
      resetMusicMemory();
      await prisma.musicCache.deleteMany();
      const calm = (await cat(p, 'calm', 'limit=50')).body.items.map((x: { ref: string }) => x.ref);
      const trending = (await api().get('/api/v1/music/trending?limit=50').set(as(p))).body.items.map((x: { ref: string }) => x.ref);
      const search = (await api().get('/api/v1/music/search?q=harbour&settled=true&cursor=&limit=50').set(as(p))).body.items.map((x: { ref: string }) => x.ref);
      return { calm, trending, search };
    };
    try {
      fakeProviders();
      const p = await registerPatient();
      (song as Rec).user = { ...was.user, id: 'heavy-test-artist', name: 'Harbour Artist', handle: 'harbour' };
      song.title = 'Quiet Harbour';
      const before = await refs(p);
      const ref = `audius:${song.id}`;
      // The same song with a neutral title is in all three (so the next check is not passing by chance).
      expect(before.calm).toContain(ref);
      expect(before.trending).toContain(ref);
      expect(before.search).toContain(ref);
      song.title = 'Lonely Harbour';
      const after = await refs(p);
      expect(after.calm).not.toContain(ref);
      expect(after.trending).not.toContain(ref);
      expect(after.search).toContain(ref);
    } finally {
      song.title = was.title;
      (song as Rec).user = was.user;
    }
  });

  it('an unknown category is 404; both sources down gives our own calm tracks', async () => {
    fakeProviders({ audius: 'down' });
    const p = await registerPatient();
    expect((await cat(p, 'party')).status).toBe(404);
    const r = await cat(p, 'calm');
    expect(r.status).toBe(200);
    expect(r.body.partial).toBe(true);
    expect(r.body.items.length).toBeGreaterThan(0);
    expect(r.body.items.every((t: { ref: string }) => t.ref.startsWith('local:'))).toBe(true);
  });

  it('a song an admin blocks disappears from lists and cannot be played', async () => {
    fakeProviders();
    const p = await registerPatient();
    const admin = await createStaff('admin');
    const first = (await api().get('/api/v1/music/trending').set(as(p))).body.items[0];
    expect((await api().post('/api/v1/admin/music/blocked').set(as(p)).send({ ref: first.ref })).status).toBe(403);
    const b = await api().post('/api/v1/admin/music/blocked').set(as(admin)).send({ ref: first.ref });
    expect(b.status).toBe(201);
    resetMusicMemory();
    const again = await api().get('/api/v1/music/trending').set(as(p));
    expect(again.body.items.map((t: { ref: string }) => t.ref)).not.toContain(first.ref);
    const play = await api().post(`/api/v1/music/tracks/${first.ref}/playback`).set(as(p));
    expect(play.status).toBe(410);
    expect(play.body.error.code).toBe('TRACK_UNAVAILABLE');
    expect((await api().get('/api/v1/admin/music/blocked').set(as(admin))).body.items[0].ref).toBe(first.ref);
    // Blocked songs survive the nightly prune, even when nobody saved them.
    await prisma.musicTrack.updateMany({ where: { isBlocked: true }, data: { createdAt: new Date(Date.now() - 3 * 86400_000) } });
    await pruneMusicTracks();
    expect(await prisma.musicTrack.count({ where: { isBlocked: true } })).toBe(1);
    expect((await api().delete(`/api/v1/admin/music/blocked/${first.ref}`).set(as(admin))).status).toBe(204);
  });

  it('admins can change a category (validated) and reset it', async () => {
    const admin = await createStaff('admin');
    const list = await api().get('/api/v1/admin/music/categories').set(as(admin));
    expect(list.body.categories).toHaveLength(7);
    const calm = list.body.categories.find((c: { id: string }) => c.id === 'calm').config;
    expect((await api().put('/api/v1/admin/music/categories/calm').set(as(admin)).send({ ...calm, enabled: 'yes' })).status).toBe(400);
    const put = await api().put('/api/v1/admin/music/categories/calm').set(as(admin)).send({ ...calm, enabled: false });
    expect(put.status).toBe(200);
    const p = await registerPatient();
    expect((await cat(p, 'calm')).body.items).toEqual([]);
    expect((await api().delete('/api/v1/admin/music/categories/calm').set(as(admin))).status).toBe(204);
  });

  it('Bangla: searches named styles on both sources (never "popular anything"); handpicked songs open the list', async () => {
    process.env.JAMENDO_CLIENT_ID = 'test-id';
    const calls = fakeProviders();
    const p = await registerPatient();
    const admin = await createStaff('admin');
    const r = await cat(p, 'bangla', 'limit=20');
    expect(r.status).toBe(200);
    expect(r.body.items.length).toBeGreaterThan(5);
    const audiusAsked = calls.audius.filter((u) => u.pathname === '/v1/tracks/search').map((u) => u.searchParams.get('query'));
    expect(audiusAsked).toEqual(expect.arrayContaining(['rabindra sangeet', 'sitar', 'bansuri flute', 'tabla']));
    expect(audiusAsked).not.toContain(null); // no search without words or filters
    expect(calls.jamendo.map((u) => u.searchParams.get('search'))).toEqual(expect.arrayContaining(['Khalid Sangeet', 'sitar', 'bansuri']));

    // The admin finds two songs (patients can't use this search), handpicks them, and they open the list in that order.
    expect((await api().get('/api/v1/admin/music/search?q=piano').set(as(p))).status).toBe(403);
    const found = await api().get('/api/v1/admin/music/search?q=piano').set(as(admin));
    expect(found.status).toBe(200);
    const picks = [found.body.items[5].ref, found.body.items[2].ref];
    const list = await api().get('/api/v1/admin/music/categories').set(as(admin));
    const bangla = list.body.categories.find((c: { id: string }) => c.id === 'bangla');
    expect(bangla.config.pinned).toEqual([]);
    expect((await api().put('/api/v1/admin/music/categories/bangla').set(as(admin)).send({ ...bangla.config, pinned: ['not a song'] })).status).toBe(400);
    expect((await api().put('/api/v1/admin/music/categories/bangla').set(as(admin)).send({ ...bangla.config, pinned: picks })).status).toBe(200);
    resetMusicMemory();
    await prisma.musicCache.deleteMany();
    const page1 = await cat(p, 'bangla', 'limit=20');
    expect(page1.body.items.slice(0, 2).map((t: { ref: string }) => t.ref)).toEqual(picks);
    // Never repeated further down or on the next page.
    const page2 = await cat(p, 'bangla', `limit=20&cursor=${encodeURIComponent(page1.body.nextCursor)}`);
    const all = [...page1.body.items, ...page2.body.items].map((t: { ref: string }) => t.ref);
    for (const ref of picks) expect(all.filter((x) => x === ref)).toHaveLength(1);
    // The admin list names them.
    const named = (await api().get('/api/v1/admin/music/categories').set(as(admin))).body.categories.find((c: { id: string }) => c.id === 'bangla').pinnedTracks;
    expect(named.map((t: { ref: string; available: boolean }) => [t.ref, t.available])).toEqual(picks.map((x) => [x, true]));
    expect(named[0].title).toBe(found.body.items[5].title);
    expect((await api().delete('/api/v1/admin/music/categories/bangla').set(as(admin))).status).toBe(204);
  });

  it('a Bangla search word reaches Audius in English too (রবীন্দ্রসংগীত → rabindra sangeet)', async () => {
    const calls = fakeProviders();
    const p = await registerPatient();
    const r = await api().get(`/api/v1/music/search?q=${encodeURIComponent('রবীন্দ্রসংগীত')}&cursor=&limit=10`).set(as(p));
    expect(r.status).toBe(200);
    expect(calls.audius.map((u) => u.searchParams.get('query'))).toContain('rabindra sangeet');
  });

  it('cache: identical requests share one provider call; a lifetime of 0 turns the shared cache off', async () => {
    const calls = fakeProviders();
    const p = await registerPatient();
    await cat(p, 'focus');
    const n = calls.audius.length;
    await cat(p, 'focus');
    expect(calls.audius.length).toBe(n);

    resetMusicMemory();
    await prisma.musicCache.deleteMany();
    process.env.MUSIC_BROWSE_CACHE_SECONDS = '0';
    const calls0 = fakeProviders();
    await cat(p, 'focus');
    const m = calls0.audius.length;
    await cat(p, 'focus');
    expect(calls0.audius.length).toBe(2 * m);
    expect(await prisma.musicCache.count()).toBe(0);
  });

  it('the shared cache never holds an audio link', async () => {
    process.env.JAMENDO_CLIENT_ID = 'test-client';
    fakeProviders();
    const p = await registerPatient();
    await cat(p, 'calm');
    await new Promise((r) => setTimeout(r, 200)); // the cache write doesn't hold up the reply
    const rows = await prisma.musicCache.findMany();
    expect(rows.length).toBeGreaterThan(0);
    expect(JSON.stringify(rows.map((r) => r.value))).not.toMatch(/audioUrl|stream\.example/);
  });
});

describe('Jamendo budget', () => {
  async function used(share: number) {
    process.env.JAMENDO_MONTHLY_LIMIT = '100';
    await prisma.musicProviderUsage.create({ data: { provider: 'jamendo', month: monthKey(), count: Math.round(share * 100) } });
  }

  it('past 80%: no Jamendo in search (browsing still uses it)', async () => {
    process.env.JAMENDO_CLIENT_ID = 'test-client';
    await used(0.81);
    const calls = fakeProviders();
    const p = await registerPatient();
    await api().get('/api/v1/music/search?q=rain&cursor=&settled=true').set(as(p));
    expect(calls.jamendo).toHaveLength(0);
    await api().get('/api/v1/music/categories/calm/tracks').set(as(p));
    expect(calls.jamendo.length).toBeGreaterThan(0);
  });

  it('past 95%: only songs people saved still play', async () => {
    process.env.JAMENDO_CLIENT_ID = 'test-client';
    await used(0.96);
    const calls = fakeProviders();
    const p = await registerPatient();
    await api().get('/api/v1/music/categories/calm/tracks').set(as(p));
    expect(calls.jamendo).toHaveLength(0);
    expect((await api().post('/api/v1/music/tracks/jamendo:j5/playback').set(as(p))).body.error.code).toBe('PROVIDER_DOWN');
    const [row] = await upsertTracks([{ source: 'jamendo', externalId: 'j5', title: 'Jamendo song j5', artist: 'A', durationSec: 200, artworkUrl: null, streamUrl: 'https://stream.example/j5.mp3', licence: null, pageUrl: null, moodTags: [], energy: 2, instrumental: false }]);
    await prisma.favoriteTrack.create({ data: { userId: p.user.id, trackId: row.id } });
    const play = await api().post('/api/v1/music/tracks/jamendo:j5/playback').set(as(p));
    expect(play.status).toBe(200);
    expect(play.body.url).toBe('https://stream.example/j5.mp3');
  });

  it('requests are counted in the shared table', async () => {
    fakeProviders();
    const p = await registerPatient();
    await api().get('/api/v1/music/trending').set(as(p));
    await flushUsage();
    const row = await prisma.musicProviderUsage.findUnique({ where: { provider_month: { provider: 'audius', month: monthKey() } } });
    expect(row?.count).toBeGreaterThan(0);
  });
});

describe('playback and saved songs', () => {
  it('a playback link never carries our key, and the key goes in a header, not the URL', async () => {
    process.env.AUDIUS_API_KEY = 'public-key-123';
    const calls = fakeProviders();
    const p = await registerPatient();
    const r = await api().post(`/api/v1/music/tracks/audius:${POOL[0].id}/playback`).set(as(p));
    expect(r.status).toBe(200);
    expect(r.body).toEqual({ url: `https://node.example/tracks/stream/${POOL[0].id}?signature=abc`, expiresAt: null });
    expect(r.headers['cache-control']).toMatch(/no-store/);
    expect(calls.audius.every((u) => !u.href.includes('public-key-123'))).toBe(true);

    fakeProviders({ streamUrl: (id) => `https://node.example/${id}?api_key=public-key-123` });
    const leak = await api().post(`/api/v1/music/tracks/audius:${POOL[1].id}/playback`).set(as(p));
    expect(leak.status).toBe(503);
    expect(JSON.stringify(leak.body)).not.toContain('public-key-123');
  });

  it('bad or removed songs: 404 for a malformed ref, TRACK_UNAVAILABLE for a removed one', async () => {
    fakeProviders({ missing: new Set(['gone1']) });
    const p = await registerPatient();
    expect((await api().post('/api/v1/music/tracks/spotify:abc/playback').set(as(p))).status).toBe(404);
    const gone = await api().post('/api/v1/music/tracks/audius:gone1/playback').set(as(p));
    expect(gone.status).toBe(410);
    expect(gone.body.error.code).toBe('TRACK_UNAVAILABLE');
    const one = await api().get(`/api/v1/music/tracks/audius:${POOL[2].id}`).set(as(p));
    expect(one.status).toBe(200);
    expect(Object.keys(one.body).sort()).toEqual(CLIENT_KEYS);
    expect((await api().get('/api/v1/music/tracks/audius:gone1').set(as(p))).status).toBe(410);
  });

  it('an outage never marks a saved song unavailable; a confirmed removal does, and it comes back', async () => {
    process.env.MUSIC_BROWSE_CACHE_SECONDS = '0';
    fakeProviders();
    const p = await registerPatient();
    const t = (await api().get('/api/v1/music/search?q=calm').set(as(p))).body.tracks[0];
    expect((await api().post('/api/v1/music/favorites').set(as(p)).send({ trackId: t.id })).status).toBe(201);
    const row = () => prisma.musicTrack.findUniqueOrThrow({ where: { id: t.id } });
    const settle = () => new Promise((r) => setTimeout(r, 150));

    resetMusicMemory();
    fakeProviders({ audius: 'down' });
    const down = await api().get('/api/v1/music/favorites').set(as(p));
    expect(down.status).toBe(200);
    expect(down.body[0]).toMatchObject({ id: t.id, title: t.title, streamUrl: null }); // the label keeps it recognisable
    await settle();
    expect((await row()).availability).toBe('ok');

    resetMusicMemory();
    fakeProviders({ missing: new Set([t.externalId]) });
    await api().get('/api/v1/music/favorites').set(as(p));
    await settle();
    expect((await row()).availability).toBe('unavailable');
    expect((await row()).lastCheckedAt).not.toBeNull();

    resetMusicMemory();
    fakeProviders();
    const back = await api().get('/api/v1/music/favorites').set(as(p));
    expect(back.body[0].streamUrl).toMatch(/^https:\/\/api\.audius\.co\//);
    await settle();
    expect((await row()).availability).toBe('ok');
  });
});

describe('home lists → player and library (by ref)', () => {
  it('a search filter chip adds its category\'s filters (and a bad one is refused)', async () => {
    const calls = fakeProviders();
    const p = await registerPatient();
    const r = await api().get('/api/v1/music/search?q=piano&cursor=&category=sleep').set(as(p));
    expect(r.status).toBe(200);
    expect(r.body.items.length).toBeGreaterThan(0);
    expect(calls.audius.some((u) => u.searchParams.getAll('genre').includes('Ambient') || u.searchParams.getAll('genre[]').includes('Ambient'))).toBe(true);
    expect((await api().get('/api/v1/music/search?q=piano&cursor=&category=loud').set(as(p))).status).toBe(400);
  });


  it('resolve turns list songs into playable rows, in order; gone and junk refs are left out', async () => {
    fakeProviders({ missing: new Set(['gone2']) });
    const p = await registerPatient();
    const refs = [`audius:${POOL[4].id}`, 'audius:gone2', 'spotify:nope', `audius:${POOL[1].id}`, `audius:${POOL[4].id}`];
    const r = await api().post('/api/v1/music/tracks/resolve').set(as(p)).send({ refs });
    expect(r.status).toBe(200);
    expect(r.body.tracks.map((t: { externalId?: string; title: string }) => t.title)).toEqual([POOL[4].title, POOL[1].title]);
    expect(r.body.tracks[0].streamUrl).toMatch(/^https:\/\/api\.audius\.co\//);
    expect(JSON.stringify(r.body)).not.toMatch(/api_key|app_key|client_id/i);
    expect((await api().post('/api/v1/music/tracks/resolve').set(as(p)).send({ refs: [] })).status).toBe(400);
    expect((await api().post('/api/v1/music/tracks/resolve').set(as(p)).send({ refs: Array(51).fill(refs[0]) })).status).toBe(400);
  });

  it('♡ by ref: saving twice keeps one, it shows as In Library everywhere, and removing it works', async () => {
    fakeProviders();
    const p = await registerPatient();
    const ref = `audius:${POOL[2].id}`;
    const a = await api().post('/api/v1/music/library').set(as(p)).send({ ref });
    expect(a.status).toBe(201);
    expect(a.body).toMatchObject({ ref, inLibrary: true });
    expect((await api().post('/api/v1/music/library').set(as(p)).send({ ref })).status).toBe(201);
    expect(await prisma.favoriteTrack.count({ where: { userId: p.user.id } })).toBe(1);

    const favs = await api().get('/api/v1/music/favorites').set(as(p));
    expect(favs.body.map((t: { title: string }) => t.title)).toEqual([POOL[2].title]);
    const one = await api().get(`/api/v1/music/tracks/${ref}`).set(as(p));
    expect(one.body.inLibrary).toBe(true);

    // Another person doesn't see it.
    const other = await registerPatient();
    expect((await api().get(`/api/v1/music/tracks/${ref}`).set(as(other))).body.inLibrary).toBe(false);
    // The hearts another device puts on lists it already shows: only this person's songs.
    expect((await api().get('/api/v1/music/library/refs').set(as(p))).body).toEqual({ refs: [ref] });
    expect((await api().get('/api/v1/music/library/refs').set(as(other))).body).toEqual({ refs: [] });

    expect((await api().delete(`/api/v1/music/library/${ref}`).set(as(p))).status).toBe(204);
    expect(await prisma.favoriteTrack.count({ where: { userId: p.user.id } })).toBe(0);
    expect((await api().get('/api/v1/music/library/refs').set(as(p))).body).toEqual({ refs: [] });
    expect((await api().delete(`/api/v1/music/library/${ref}`).set(as(p))).status).toBe(204);
  });

  it('♡ on a removed song is TRACK_UNAVAILABLE; a malformed ref is 404', async () => {
    fakeProviders({ missing: new Set(['gone3']) });
    const p = await registerPatient();
    const gone = await api().post('/api/v1/music/library').set(as(p)).send({ ref: 'audius:gone3' });
    expect(gone.status).toBe(410);
    expect(gone.body.error.code).toBe('TRACK_UNAVAILABLE');
    expect((await api().post('/api/v1/music/library').set(as(p)).send({ ref: 'spotify:x' })).status).toBe(404);
    expect(await prisma.favoriteTrack.count({ where: { userId: p.user.id } })).toBe(0);
  });
});

describe('what is stored', () => {
  it('provider songs keep a reference and a label only; labels can be switched off', async () => {
    const t = { source: 'jamendo' as const, externalId: 'lbl1', title: 'Rain', artist: 'X', durationSec: 100, artworkUrl: 'https://img.example/x.jpg', streamUrl: 'https://stream.example/x.mp3', licence: 'CC BY 3.0', pageUrl: 'https://www.jamendo.com/track/1', moodTags: [], energy: 2, instrumental: true };
    const [r] = await upsertTracks([t]);
    expect(await prisma.musicTrack.findUniqueOrThrow({ where: { id: r.id } })).toMatchObject({ title: 'Rain', streamUrl: null, artworkUrl: null, durationSec: null, licence: null });
    process.env.MUSIC_STORE_TRACK_LABELS = 'false';
    const [r2] = await upsertTracks([{ ...t, externalId: 'lbl2' }]);
    expect(await prisma.musicTrack.findUniqueOrThrow({ where: { id: r2.id } })).toMatchObject({ title: null, artist: null });
  });

  it('the nightly prune removes unused song references but never saved ones', async () => {
    const p = await registerPatient();
    const mk = (id: string) => ({ source: 'audius' as const, externalId: id, title: id, artist: 'A', durationSec: null, artworkUrl: null, streamUrl: null, licence: null, pageUrl: null, moodTags: [], energy: 2, instrumental: false });
    const [kept, dropped, fresh] = await upsertTracks([mk('keep1'), mk('drop1'), mk('fresh1')]);
    await prisma.favoriteTrack.create({ data: { userId: p.user.id, trackId: kept.id } });
    await prisma.musicTrack.updateMany({ where: { id: { in: [kept.id, dropped.id] } }, data: { createdAt: new Date(Date.now() - 2 * 86400_000) } });
    await pruneMusicTracks();
    const left = new Set((await prisma.musicTrack.findMany({ select: { id: true } })).map((r) => r.id));
    expect(left.has(kept.id)).toBe(true);
    expect(left.has(fresh.id)).toBe(true); // less than a day old
    expect(left.has(dropped.id)).toBe(false);
    expect(await prisma.favoriteTrack.count({ where: { userId: p.user.id } })).toBe(1);
  });

  it('a crisis phrase in a playlist name is kept, and support is offered', async () => {
    const p = await registerPatient();
    const r = await api().post('/api/v1/music/playlists').set(as(p)).send({ name: 'I want to kill myself' });
    expect(r.status).toBe(201);
    expect(r.body.support).toBe(true);
    const ok = await api().post('/api/v1/music/playlists').set(as(p)).send({ name: 'Sleep' });
    expect(ok.body.support).toBe(false);
  });
});

describe('phase 4: My Library, playlists, Recently Played', () => {
  const ref = (i: number) => `audius:${POOL[i].id}`;
  type T = { ref: string; title: string; available: boolean };

  it('My Library: PUT is safe to repeat; newest / A–Z / filter / pages; Undo is saving again', async () => {
    fakeProviders();
    const p = await registerPatient();
    for (const i of [3, 1, 2]) {
      expect((await api().put(`/api/v1/music/library/${encodeURIComponent(ref(i))}`).set(as(p))).status).toBe(200);
      await new Promise((r) => setTimeout(r, 5));
    }
    expect((await api().put(`/api/v1/music/library/${ref(2)}`).set(as(p))).body).toMatchObject({ ref: ref(2), inLibrary: true });
    expect(await prisma.favoriteTrack.count({ where: { userId: p.user.id } })).toBe(3);

    const newest = await api().get('/api/v1/music/library').set(as(p));
    expect(newest.status).toBe(200);
    expect(newest.body).toMatchObject({ nextCursor: null, partial: false, total: 3 });
    expect(newest.body.items.map((t: T) => t.ref)).toEqual([ref(2), ref(1), ref(3)]);
    expect(newest.body.items.every((t: T) => t.available)).toBe(true);
    const az = await api().get('/api/v1/music/library?sort=az').set(as(p));
    expect(az.body.items.map((t: T) => t.title)).toEqual([POOL[3], POOL[1], POOL[2]].map((t) => t.title).sort((a, b) => a.localeCompare(b)));
    const filtered = await api().get(`/api/v1/music/library?q=${encodeURIComponent(POOL[1].title.toUpperCase())}`).set(as(p));
    expect(filtered.body.items.map((t: T) => t.ref)).toEqual([ref(1)]);
    const page1 = await api().get('/api/v1/music/library?limit=2').set(as(p));
    expect(page1.body.nextCursor).toBe('2');
    const page2 = await api().get('/api/v1/music/library?limit=2&cursor=2').set(as(p));
    expect([...page1.body.items, ...page2.body.items].map((t: T) => t.ref)).toEqual([ref(2), ref(1), ref(3)]);
    expect(page2.body.nextCursor).toBeNull();

    // Remove, then Undo (save again).
    expect((await api().delete(`/api/v1/music/library/${ref(1)}`).set(as(p))).status).toBe(204);
    expect((await api().get('/api/v1/music/library').set(as(p))).body.total).toBe(2);
    await api().put(`/api/v1/music/library/${ref(1)}`).set(as(p));
    expect((await api().get('/api/v1/music/library').set(as(p))).body.total).toBe(3);

    // Someone else's library is their own.
    const other = await registerPatient();
    expect((await api().get('/api/v1/music/library').set(as(other))).body.total).toBe(0);
  });

  it('a saved song the provider removed stays, marked unavailable, until it is removed', async () => {
    process.env.MUSIC_BROWSE_CACHE_SECONDS = '0';
    fakeProviders();
    const p = await registerPatient();
    await api().put(`/api/v1/music/library/${ref(5)}`).set(as(p));
    resetMusicMemory();
    fakeProviders({ missing: new Set([POOL[5].id]) });
    const r = await api().get('/api/v1/music/library').set(as(p));
    expect(r.body.items).toHaveLength(1);
    expect(r.body.items[0]).toMatchObject({ ref: ref(5), title: POOL[5].title, available: false, streamUrl: null });
    expect((await api().delete(`/api/v1/music/library/${ref(5)}`).set(as(p))).status).toBe(204);
    expect((await api().get('/api/v1/music/library').set(as(p))).body.items).toHaveLength(0);
  });

  it('Recently Played: one row per song, a replay moves it to the top, the 51st removes the oldest, Clear', async () => {
    fakeProviders();
    const p = await registerPatient();
    const other = await registerPatient();
    const play = async (r: string) => {
      const res = await api().post('/api/v1/music/recent').set(as(p)).send({ ref: r });
      expect(res.status).toBe(201);
      await new Promise((ok) => setTimeout(ok, 3));
    };
    await play(ref(0));
    await play(ref(1));
    await play(ref(0));
    let r = await api().get('/api/v1/music/recent').set(as(p));
    expect(r.body.items.map((t: T) => t.ref)).toEqual([ref(0), ref(1)]);
    expect(r.body.items[0].playedAt).toBeTruthy();

    // 50 more songs (already known rows, so no provider calls): the oldest two fall off.
    const rows = await upsertTracks(Array.from({ length: 50 }, (_, i) => ({ source: 'audius' as const, externalId: `rp${i}`, title: `Recent ${i}`, artist: 'A', durationSec: null, artworkUrl: null, streamUrl: null, licence: null, pageUrl: null, moodTags: [], energy: 2, instrumental: false })));
    for (const row of rows) await play(`audius:${row.externalId}`);
    expect(await prisma.musicRecent.count({ where: { userId: p.user.id } })).toBe(50);
    r = await api().get('/api/v1/music/recent').set(as(p));
    expect(r.body.items).toHaveLength(50);
    expect(r.body.items[0].ref).toBe('audius:rp49');
    expect(r.body.items.some((t: T) => t.ref === ref(0) || t.ref === ref(1))).toBe(false);
    expect((await api().get('/api/v1/music/recent?limit=10').set(as(p))).body.items).toHaveLength(10);

    expect((await api().get('/api/v1/music/recent').set(as(other))).body.items).toHaveLength(0);
    expect((await api().delete('/api/v1/music/recent').set(as(p))).status).toBe(204);
    expect((await api().get('/api/v1/music/recent').set(as(p))).body.items).toHaveLength(0);
    expect((await api().post('/api/v1/music/recent').set(as(p)).send({ ref: 'spotify:x' })).status).toBe(404);
  });

  it('playlists: add by ref once, ✓ where a song is, move one song (one row), remove, delete with Undo, 404 for others', async () => {
    fakeProviders();
    const p = await registerPatient();
    const pl = (await api().post('/api/v1/music/playlists').set(as(p)).send({ name: 'Sleep' })).body;
    const other = (await api().post('/api/v1/music/playlists').set(as(p)).send({ name: 'Focus Music' })).body;
    for (const i of [0, 1, 2, 3]) {
      const a = await api().post(`/api/v1/music/playlists/${pl.id}/items`).set(as(p)).send({ ref: ref(i) });
      expect(a.status).toBe(201);
      expect(a.body.added).toBe(true);
    }
    const again = await api().post(`/api/v1/music/playlists/${pl.id}/items`).set(as(p)).send({ ref: ref(1) });
    expect(again.body.added).toBe(false); // "Already in this playlist"

    const lists = await api().get(`/api/v1/music/playlists?ref=${encodeURIComponent(ref(1))}`).set(as(p));
    const has = Object.fromEntries(lists.body.playlists.map((x: { id: string; hasSong: boolean }) => [x.id, x.hasSong]));
    expect(has).toEqual({ [pl.id]: true, [other.id]: false });

    const order = async () => (await api().get(`/api/v1/music/playlists/${pl.id}`).set(as(p))).body.tracks.map((t: T) => t.ref);
    const positions = async () => new Map((await prisma.playlistItem.findMany({ where: { playlistId: pl.id } })).map((i) => [i.trackId, i.position]));
    const before = await positions();
    // Move the last song to the top: only its own row changes.
    expect((await api().patch(`/api/v1/music/playlists/${pl.id}/items/${encodeURIComponent(ref(3))}/position`).set(as(p)).send({ index: 0 })).status).toBe(204);
    expect(await order()).toEqual([ref(3), ref(0), ref(1), ref(2)]);
    const after = await positions();
    expect([...after].filter(([id, pos]) => before.get(id) !== pos)).toHaveLength(1);
    // Down by one (index 2 = after the next song).
    await api().patch(`/api/v1/music/playlists/${pl.id}/items/${ref(3)}/position`).set(as(p)).send({ index: 1 });
    expect(await order()).toEqual([ref(0), ref(3), ref(1), ref(2)]);
    // No room left between two songs: the list is spaced out again, in the right order.
    const ids = await prisma.playlistItem.findMany({ where: { playlistId: pl.id }, orderBy: { position: 'asc' } });
    await prisma.playlistItem.update({ where: { playlistId_trackId: { playlistId: pl.id, trackId: ids[1].trackId } }, data: { position: ids[0].position + 1 } });
    await api().patch(`/api/v1/music/playlists/${pl.id}/items/${ref(2)}/position`).set(as(p)).send({ index: 1 });
    expect(await order()).toEqual([ref(0), ref(2), ref(3), ref(1)]);

    expect((await api().delete(`/api/v1/music/playlists/${pl.id}/items/${encodeURIComponent(ref(2))}`).set(as(p))).status).toBe(204);
    expect(await order()).toEqual([ref(0), ref(3), ref(1)]);

    // Another person: 404 everywhere.
    const b = await registerPatient();
    expect((await api().get(`/api/v1/music/playlists/${pl.id}`).set(as(b))).body.error.code).toBe('PLAYLIST_NOT_FOUND');
    expect((await api().patch(`/api/v1/music/playlists/${pl.id}/items/${ref(0)}/position`).set(as(b)).send({ index: 1 })).status).toBe(404);
    expect((await api().post(`/api/v1/music/playlists/${pl.id}/items`).set(as(b)).send({ ref: ref(4) })).status).toBe(404);
    expect((await api().delete(`/api/v1/music/playlists/${pl.id}`).set(as(b))).status).toBe(404);

    // Delete: gone from the list, songs stay saved; Undo brings it back with its songs.
    await api().put(`/api/v1/music/library/${ref(0)}`).set(as(p));
    expect((await api().delete(`/api/v1/music/playlists/${pl.id}`).set(as(p))).status).toBe(204);
    expect((await api().get('/api/v1/music/playlists').set(as(p))).body.playlists.map((x: { id: string }) => x.id)).toEqual([other.id]);
    expect((await api().get(`/api/v1/music/playlists/${pl.id}`).set(as(p))).status).toBe(404);
    expect((await api().post(`/api/v1/music/playlists/${pl.id}/restore`).set(as(b))).status).toBe(404);
    const back = await api().post(`/api/v1/music/playlists/${pl.id}/restore`).set(as(p));
    expect(back.status).toBe(200);
    expect(back.body.trackCount).toBe(3);
    expect(await order()).toEqual([ref(0), ref(3), ref(1)]);
    expect((await api().post(`/api/v1/music/playlists/${pl.id}/restore`).set(as(p))).status).toBe(404);
    expect((await api().get('/api/v1/music/library').set(as(p))).body.total).toBe(1);
  });

  it('a deleted playlist goes for good after a day; recent songs are kept by the prune; my data has them', async () => {
    fakeProviders();
    const p = await registerPatient();
    const pl = (await api().post('/api/v1/music/playlists').set(as(p)).send({ name: 'Old' })).body;
    await api().delete(`/api/v1/music/playlists/${pl.id}`).set(as(p));
    await purgeDeletedPlaylists();
    expect(await prisma.playlist.count({ where: { id: pl.id } })).toBe(1);
    await prisma.playlist.update({ where: { id: pl.id }, data: { deletedAt: new Date(Date.now() - 2 * 86400_000) } });
    await purgeDeletedPlaylists();
    expect(await prisma.playlist.count({ where: { id: pl.id } })).toBe(0);

    await api().post('/api/v1/music/recent').set(as(p)).send({ ref: ref(6) });
    await prisma.musicTrack.updateMany({ where: { externalId: POOL[6].id }, data: { createdAt: new Date(Date.now() - 2 * 86400_000) } });
    await pruneMusicTracks();
    expect(await prisma.musicTrack.count({ where: { externalId: POOL[6].id } })).toBe(1);

    const data = await exportMyData(p.user.id);
    expect(data.music.recentlyPlayed).toEqual([expect.objectContaining({ title: POOL[6].title })]);
    expect(data.music.playlists).toEqual([]);
  });
});
