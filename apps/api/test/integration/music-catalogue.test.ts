/**
 * The live catalogue (Audius first, Jamendo second, bundled tracks last). Providers are faked: these tests
 * never call Audius or Jamendo. The Audius records are real ones (trimmed) from test/fixtures/music.
 */
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import fixture from '../fixtures/music/audius-tracks.json';
import { prisma } from '../../src/lib/prisma';
import { upsertTracks } from '../../src/routes/music';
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

  it('never offers gated, deleted, hidden, removed-artist, non-music or dark-titled songs', () => {
    expect(playable(t)).toBe(true);
    expect(playable({ ...t, is_stream_gated: true })).toBe(false);
    expect(playable({ ...t, access: { stream: false } })).toBe(false);
    expect(playable({ ...t, is_delete: true })).toBe(false);
    expect(playable({ ...t, is_available: false })).toBe(false);
    expect(playable({ ...t, is_unlisted: true })).toBe(false);
    expect(playable({ ...t, is_streamable: false })).toBe(false);
    expect(playable({ ...t, user: { ...t.user, is_deactivated: true } })).toBe(false);
    expect(playable({ ...t, genre: 'Podcasts' })).toBe(false);
    expect(playable({ ...t, title: 'Songs to cry to' })).toBe(false);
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
    expect(list.body.categories).toHaveLength(6);
    const calm = list.body.categories.find((c: { id: string }) => c.id === 'calm').config;
    expect((await api().put('/api/v1/admin/music/categories/calm').set(as(admin)).send({ ...calm, enabled: 'yes' })).status).toBe(400);
    const put = await api().put('/api/v1/admin/music/categories/calm').set(as(admin)).send({ ...calm, enabled: false });
    expect(put.status).toBe(200);
    const p = await registerPatient();
    expect((await cat(p, 'calm')).body.items).toEqual([]);
    expect((await api().delete('/api/v1/admin/music/categories/calm').set(as(admin))).status).toBe(204);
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

    expect((await api().delete(`/api/v1/music/library/${ref}`).set(as(p))).status).toBe(204);
    expect(await prisma.favoriteTrack.count({ where: { userId: p.user.id } })).toBe(0);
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
