import { afterAll, afterEach, beforeAll, describe, expect, it, vi } from 'vitest';
import { prisma } from '../../src/lib/prisma';
import { _clearJamendoCache } from '../../src/lib/jamendo';
import { LIMITS, upsertTracks } from '../../src/routes/music';
import { api, createStaff, registerPatient, resetDb } from '../helpers';
import { addDays } from '../../src/lib/time';

const as = (t: { accessToken: string }) => ({ Authorization: `Bearer ${t.accessToken}` });
const realFetch = globalThis.fetch;

beforeAll(() => resetDb());
afterEach(() => {
  globalThis.fetch = realFetch;
  delete process.env.JAMENDO_CLIENT_ID;
  _clearJamendoCache();
});
afterAll(() => prisma.$disconnect());

/** Answer Jamendo requests with n fake tracks per call (ids depend on the tags asked for). */
function fakeJamendo(n = 15, opts: { fail?: boolean; delayMs?: number } = {}) {
  const calls: URL[] = [];
  globalThis.fetch = vi.fn(async (input: string | URL | Request, init?: RequestInit) => {
    const url = new URL(String(input));
    if (url.hostname !== 'api.jamendo.com') return realFetch(input as string);
    calls.push(url);
    if (opts.delayMs) {
      // Like real fetch: the request's timeout signal aborts the wait.
      await new Promise((resolve, reject) => {
        const timer = setTimeout(resolve, opts.delayMs);
        init?.signal?.addEventListener('abort', () => { clearTimeout(timer); reject(init.signal!.reason); });
      });
    }
    if (opts.fail) return new Response('down', { status: 503 });
    const tag = url.searchParams.get('fuzzytags') ?? url.searchParams.get('search') ?? 'x';
    const results = Array.from({ length: n }, (_, i) => ({
      id: `${tag}-${i}`, name: `Song ${tag} ${i}`, artist_name: 'Artist', duration: 180, image: 'https://img.example/a.jpg',
      audio: `https://stream.example/${tag}-${i}.mp3`, shareurl: i === 0 ? 'javascript:alert(1)' : `https://www.jamendo.com/track/${i}`,
      license_ccurl: 'http://creativecommons.org/licenses/by-nc/3.0/', musicinfo: { vocalinstrumental: 'instrumental' },
    }));
    return new Response(JSON.stringify({ headers: { status: 'success' }, results }), { status: 200 });
  }) as typeof fetch;
  return calls;
}

describe('mood mix', () => {
  it('works with no catalogue key: bundled tracks, with source and licence on every track', async () => {
    const p = await registerPatient();
    const moods = await api().get('/api/v1/music/moods').set(as(p));
    expect(moods.status).toBe(200);
    expect(moods.body.moods).toHaveLength(6);
    expect(moods.body.catalogue).toBe('bundled');

    const res = await api().get('/api/v1/music/mix?mood=anxious').set(as(p));
    expect(res.status).toBe(200);
    expect(res.body.source).toBe('fallback');
    expect(res.body.instrumental).toBe(true);
    expect(res.body.tracks.length).toBeGreaterThan(0);
    for (const t of res.body.tracks) {
      expect(t.source).toBe('bundled');
      expect(t.licence).toMatch(/CC0/);
      expect(t.streamUrl).toMatch(/^\/music\/.+\.mp3$/);
    }
    expect((await api().get('/api/v1/music/mix?mood=furious').set(as(p))).status).toBe(400);
  });

  it('with Jamendo: a 20-track mix along the energy path; Jamendo down or slow → bundled fallback', async () => {
    const p = await registerPatient();
    process.env.JAMENDO_CLIENT_ID = 'test-client';
    const calls = fakeJamendo();
    const res = await api().get('/api/v1/music/mix?mood=low').set(as(p));
    expect(res.body.source).toBe('live');
    expect(res.body.tracks).toHaveLength(20);
    const energies = res.body.tracks.map((t: { energy: number }) => t.energy);
    expect(energies).toEqual([...energies].sort((a, b) => a - b));
    expect(res.body.tracks[0].licence).toBe('CC BY-NC 3.0');
    // Links that aren't plain web links never reach the page.
    expect(res.body.tracks.every((t: { pageUrl: string | null }) => t.pageUrl === null || /^https:\/\//.test(t.pageUrl))).toBe(true);
    expect(calls.every((u) => u.searchParams.get('client_id') === 'test-client')).toBe(true);
    // Cached: the same mood again doesn't call Jamendo.
    const before = calls.length;
    await api().get('/api/v1/music/mix?mood=low').set(as(p));
    expect(calls.length).toBe(before);

    _clearJamendoCache();
    fakeJamendo(15, { fail: true });
    const down = await api().get('/api/v1/music/mix?mood=low').set(as(p));
    expect(down.status).toBe(200);
    expect(down.body.source).toBe('fallback');
    expect(down.body.tracks.length).toBeGreaterThan(0);

    _clearJamendoCache();
    fakeJamendo(15, { delayMs: 3500 });
    const t = Date.now();
    const slow = await api().get('/api/v1/music/mix?mood=happy').set(as(p));
    expect(slow.body.source).toBe('fallback');
    expect(Date.now() - t).toBeLessThan(3000 + 1500); // gave up at the 3 s limit
  });

  it('suggests the last Music pick (not a check-in), and nothing for a first visit', async () => {
    const p = await registerPatient();
    let res = await api().get('/api/v1/music/moods').set(as(p));
    expect(res.body.suggested).toBeNull();
    expect(res.body.suggestedFrom).toBeNull();
    await prisma.listenSession.create({ data: { userId: p.user.id, mood: 'anxious', startedAt: addDays(new Date(), -3) } });
    await prisma.listenSession.create({ data: { userId: p.user.id, mood: 'tired', startedAt: addDays(new Date(), -1) } });
    res = await api().get('/api/v1/music/moods').set(as(p));
    expect(res.body.suggested).toBe('tired');
    expect(res.body.suggestedFrom).toBe('last_pick');
  });

  it('safety first: with an unacknowledged emergency, the mix is empty and points to support', async () => {
    const p = await registerPatient();
    const ev = await prisma.supportEvent.create({ data: { userId: p.user.id, trigger: 'crisis_words', level: 'emergency' } });
    const res = await api().get('/api/v1/music/mix?mood=low').set(as(p));
    expect(res.body.tracks).toEqual([]);
    expect(res.body.support).toEqual({ supportEventId: ev.id });
    await prisma.supportEvent.update({ where: { id: ev.id }, data: { acknowledgedAt: new Date() } });
    const after = await api().get('/api/v1/music/mix?mood=low').set(as(p));
    expect(after.body.support).toBeNull();
    expect(after.body.tracks.length).toBeGreaterThan(0);
  });

  it('"not for me" tracks never come back; "helped" teaches the track that mood', async () => {
    const p = await registerPatient();
    const mix = await api().get('/api/v1/music/mix?mood=low').set(as(p));
    const [first] = mix.body.tracks;
    expect((await api().post(`/api/v1/music/tracks/${first.id}/opinion`).set(as(p)).send({ opinion: 'not_for_me' })).status).toBe(200);
    for (let i = 0; i < 3; i++) {
      const again = await api().get('/api/v1/music/mix?mood=low').set(as(p));
      expect(again.body.tracks.map((t: { id: string }) => t.id)).not.toContain(first.id);
    }
    const sleepy = (await api().get('/api/v1/music/mix?mood=tired').set(as(p))).body.tracks[0];
    await api().post(`/api/v1/music/tracks/${sleepy.id}/opinion`).set(as(p)).send({ opinion: 'helped', mood: 'happy' });
    expect((await prisma.musicTrack.findUnique({ where: { id: sleepy.id } }))!.moodTags).toContain('happy');
    await api().post(`/api/v1/music/tracks/${sleepy.id}/opinion`).set(as(p)).send({ opinion: null });
    expect(await prisma.trackOpinion.count({ where: { userId: p.user.id, trackId: sleepy.id } })).toBe(0);
  });

  it('search falls back to the bundled tracks without a key', async () => {
    const p = await registerPatient();
    const res = await api().get('/api/v1/music/search?q=morning').set(as(p));
    expect(res.body.source).toBe('fallback');
    expect(res.body.tracks.map((t: { title: string }) => t.title)).toContain('Soft Morning');
    expect((await api().get('/api/v1/music/search?q=').set(as(p))).status).toBe(400);
  });
});

describe('saving catalogue tracks', () => {
  it('one statement: new tracks are inserted, a repeat in the same batch is merged, and known tracks pick up new moods', async () => {
    const t = (id: string, moodTags: ('low' | 'anxious' | 'happy')[]) => ({
      source: 'jamendo' as const, externalId: id, title: `T ${id}`, artist: 'A', durationSec: 100, artworkUrl: null,
      streamUrl: `https://stream.example/${id}.mp3`, licence: 'CC BY 3.0', pageUrl: null, moodTags, energy: 1, instrumental: false,
    });
    const first = await upsertTracks([t('u1', ['low']), t('u2', ['low']), t('u1', ['anxious'])]);
    expect(first.map((r) => r.externalId)).toEqual(['u1', 'u2']);
    expect([...first[0].moodTags].sort()).toEqual(['anxious', 'low']);
    const again = await upsertTracks([t('u2', ['happy']), t('u1', ['low'])]);
    expect(again.map((r) => r.id)).toEqual([first[1].id, first[0].id]); // same rows, caller's order
    expect([...again[0].moodTags].sort()).toEqual(['happy', 'low']);
    expect(await prisma.musicTrack.count({ where: { externalId: { in: ['u1', 'u2'] } } })).toBe(2);

    // Tracks this instance already saved (with these moods) need no database write at all.
    const spy = vi.spyOn(prisma, '$queryRaw');
    const cached = await upsertTracks([t('u1', ['low']), t('u2', ['happy'])]);
    expect(cached.map((r) => r.id)).toEqual([first[0].id, first[1].id]);
    expect(spy).not.toHaveBeenCalled();
    await upsertTracks([t('u1', ['happy'])]); // a new mood for a known track does write
    expect(spy).toHaveBeenCalledTimes(1);
    spy.mockRestore();
  });
});

describe('favourites and YouTube links', () => {
  it('adds, lists and removes favourites; the mix marks them', async () => {
    const p = await registerPatient();
    const [t] = (await api().get('/api/v1/music/mix?mood=happy').set(as(p))).body.tracks;
    expect((await api().post('/api/v1/music/favorites').set(as(p)).send({ trackId: t.id })).status).toBe(201);
    expect((await api().post('/api/v1/music/favorites').set(as(p)).send({ trackId: t.id })).status).toBe(201); // idempotent
    const favs = await api().get('/api/v1/music/favorites').set(as(p));
    expect(favs.body.map((x: { id: string }) => x.id)).toEqual([t.id]);
    expect(favs.body[0].favourite).toBe(true);
    expect((await api().post('/api/v1/music/favorites').set(as(p)).send({ trackId: '00000000-0000-4000-8000-000000000000' })).status).toBe(404);
    expect((await api().delete(`/api/v1/music/favorites/${t.id}`).set(as(p))).status).toBe(204);
    expect((await api().get('/api/v1/music/favorites').set(as(p))).body).toEqual([]);
  });

  it('saves a YouTube link (title from oEmbed, no audio), rejects other links, and keeps it out of mixes', async () => {
    const p = await registerPatient();
    globalThis.fetch = vi.fn(async (input: string | URL | Request) => {
      const url = new URL(String(input));
      if (url.hostname === 'www.youtube.com' && url.pathname === '/oembed') {
        return new Response(JSON.stringify({ title: 'Ami Banglay Gaan Gai', author_name: 'Some Channel', thumbnail_url: 'https://i.ytimg.com/vi/x/hq.jpg' }), { status: 200 });
      }
      return realFetch(input as string);
    }) as typeof fetch;
    const res = await api().post('/api/v1/music/youtube').set(as(p)).send({ url: 'https://youtu.be/abcdefghijk', mood: 'low' });
    expect(res.status).toBe(201);
    expect(res.body).toMatchObject({ source: 'youtube', externalId: 'abcdefghijk', title: 'Ami Banglay Gaan Gai', streamUrl: null, favourite: true });
    for (const bad of ['https://evil.example/watch?v=abcdefghijk', 'javascript:alert(1)', 'https://www.youtube.com/playlist?list=PL1']) {
      expect((await api().post('/api/v1/music/youtube').set(as(p)).send({ url: bad })).status).toBe(400);
    }
    const mix = await api().get('/api/v1/music/mix?mood=low').set(as(p));
    expect(mix.body.tracks.some((t: { source: string }) => t.source === 'youtube')).toBe(false);
  });
});

describe('playlists', () => {
  it('create, add, reorder, remove, rename, delete — and other people get 404', async () => {
    const p = await registerPatient();
    const other = await registerPatient();
    const tracks = (await api().get('/api/v1/music/mix?mood=neutral').set(as(p))).body.tracks.slice(0, 3);
    const created = await api().post('/api/v1/music/playlists').set(as(p)).send({ name: 'Evening', coverEmoji: '🌆' });
    expect(created.status).toBe(201);
    const id = created.body.id;
    for (const t of tracks) expect((await api().post(`/api/v1/music/playlists/${id}/items`).set(as(p)).send({ trackId: t.id })).body.added).toBe(true);
    expect((await api().post(`/api/v1/music/playlists/${id}/items`).set(as(p)).send({ trackId: tracks[0].id })).body.added).toBe(false);

    const ids = tracks.map((t: { id: string }) => t.id);
    let detail = await api().get(`/api/v1/music/playlists/${id}`).set(as(p));
    expect(detail.body.tracks.map((t: { id: string }) => t.id)).toEqual(ids);

    const reversed = [...ids].reverse();
    expect((await api().put(`/api/v1/music/playlists/${id}/order`).set(as(p)).send({ trackIds: reversed })).status).toBe(204);
    detail = await api().get(`/api/v1/music/playlists/${id}`).set(as(p));
    expect(detail.body.tracks.map((t: { id: string }) => t.id)).toEqual(reversed);
    // An order that drops or repeats a song is refused, and nothing changes.
    expect((await api().put(`/api/v1/music/playlists/${id}/order`).set(as(p)).send({ trackIds: reversed.slice(1) })).status).toBe(400);
    expect((await api().put(`/api/v1/music/playlists/${id}/order`).set(as(p)).send({ trackIds: [reversed[0], reversed[0], reversed[1]] })).status).toBe(400);

    expect((await api().delete(`/api/v1/music/playlists/${id}/items/${ids[1]}`).set(as(p))).status).toBe(204);
    expect((await api().patch(`/api/v1/music/playlists/${id}`).set(as(p)).send({ name: 'Late evening' })).body).toMatchObject({ name: 'Late evening', trackCount: 2 });
    expect((await api().patch(`/api/v1/music/playlists/${id}`).set(as(p)).send({ name: '' })).status).toBe(400);

    for (const [m, path, body] of [
      ['get', `/api/v1/music/playlists/${id}`, undefined],
      ['patch', `/api/v1/music/playlists/${id}`, { name: 'mine now' }],
      ['delete', `/api/v1/music/playlists/${id}`, undefined],
      ['post', `/api/v1/music/playlists/${id}/items`, { trackId: ids[0] }],
      ['put', `/api/v1/music/playlists/${id}/order`, { trackIds: [] }],
    ] as const) {
      expect((await (api() as never as Record<string, (u: string) => { set: (h: object) => { send: (b?: object) => Promise<{ status: number }> } }>)[m](path).set(as(other)).send(body)).status).toBe(404);
    }

    // Deleted: gone from the person's lists at once, restorable for a day (Undo), then purged nightly.
    expect((await api().delete(`/api/v1/music/playlists/${id}`).set(as(p))).status).toBe(204);
    expect((await api().get(`/api/v1/music/playlists/${id}`).set(as(p))).status).toBe(404);
    expect((await prisma.playlist.findUniqueOrThrow({ where: { id } })).deletedAt).not.toBeNull();
  });

  it('copies a starter, saves a mix as a playlist, and enforces the playlist limit', async () => {
    const p = await registerPatient();
    const list = await api().get('/api/v1/music/playlists').set(as(p));
    expect(list.body.starters.map((s: { key: string }) => s.key)).toEqual(['calm-down', 'sleep', 'lift-me-up']);
    const copy = await api().post('/api/v1/music/playlists').set(as(p)).send({ name: 'My sleep', fromStarter: 'sleep' });
    expect(copy.body).toMatchObject({ trackCount: 3, mood: 'tired', coverEmoji: '🌙' });

    const mix = (await api().get('/api/v1/music/mix?mood=happy').set(as(p))).body.tracks;
    const saved = await api().post('/api/v1/music/playlists').set(as(p)).send({ name: 'Happy mix', mood: 'happy', trackIds: mix.map((t: { id: string }) => t.id) });
    expect(saved.body.trackCount).toBe(mix.length);
    expect((await api().post('/api/v1/music/playlists').set(as(p)).send({ name: 'x', trackIds: ['00000000-0000-4000-8000-000000000000'] })).status).toBe(404);

    await prisma.playlist.createMany({ data: Array.from({ length: LIMITS.playlists - 2 }, (_, i) => ({ userId: p.user.id, name: `p${i}` })) });
    const over = await api().post('/api/v1/music/playlists').set(as(p)).send({ name: 'one too many' });
    expect(over.status).toBe(409);
    expect(over.body.error.code).toBe('limit_reached');
  });
});

describe('listening sessions and insights', () => {
  it('records before/after moods; an insight appears only after 3 answers; history can be deleted', async () => {
    const p = await registerPatient();
    const t = (await api().get('/api/v1/music/mix?mood=anxious').set(as(p))).body.tracks[0];
    const after = ['neutral', 'happy', 'anxious'];
    for (let i = 0; i < 3; i++) {
      if (i === 2) expect((await api().get('/api/v1/music/insights').set(as(p))).body.insight).toBeNull();
      const s = await api().post('/api/v1/music/sessions').set(as(p)).send({ mood: 'anxious', fallback: true });
      expect(s.status).toBe(201);
      const end = await api().patch(`/api/v1/music/sessions/${s.body.id}`).set(as(p)).send({ moodAfter: after[i], trackIds: [t.id], seconds: 300, ended: true });
      expect(end.body.improved).toBe(i < 2);
    }
    expect((await api().get('/api/v1/music/insights').set(as(p))).body.insight).toEqual({ mood: 'anxious', helped: 2, total: 3 });

    const other = await registerPatient();
    const s = await prisma.listenSession.findFirst({ where: { userId: p.user.id } });
    expect((await api().patch(`/api/v1/music/sessions/${s!.id}`).set(as(other)).send({ moodAfter: 'happy' })).status).toBe(404);

    // The played track is remembered (recent plays sit out later mixes when there's enough else — see unit tests).
    expect((await prisma.listenSession.findFirst({ where: { userId: p.user.id } }))!.trackIds).toEqual([t.id]);

    expect((await api().delete('/api/v1/music/history').set(as(p))).status).toBe(204);
    expect(await prisma.listenSession.count({ where: { userId: p.user.id } })).toBe(0);
    expect((await api().get('/api/v1/music/insights').set(as(p))).body.insight).toBeNull();
  });

  it('admins see only aggregates; patients cannot use staff routes and staff cannot use music', async () => {
    const admin = await createStaff('admin');
    const res = await api().get('/api/v1/admin/analytics').set(as(admin));
    expect(res.status).toBe(200);
    expect('music' in res.body).toBe(true);
    // Fewer than 10 listeners → hidden.
    expect(res.body.music).toBeNull();
    expect((await api().get('/api/v1/music/mix?mood=low').set(as(admin))).status).toBe(403);
  });
});

describe('account deletion', () => {
  it('removes every music row about the person (shared catalogue tracks stay)', async () => {
    const p = await registerPatient();
    const t = (await api().get('/api/v1/music/mix?mood=low').set(as(p))).body.tracks[0];
    await api().post('/api/v1/music/favorites').set(as(p)).send({ trackId: t.id });
    const pl = await api().post('/api/v1/music/playlists').set(as(p)).send({ name: 'x', trackIds: [t.id] });
    await api().post(`/api/v1/music/tracks/${t.id}/opinion`).set(as(p)).send({ opinion: 'helped' });
    await api().post('/api/v1/music/sessions').set(as(p)).send({ mood: 'low' });
    expect((await api().delete('/api/v1/me/account').set(as(p)).send({ password: 'Passw0rd!x' })).status).toBe(204);
    const w = { where: { userId: p.user.id } };
    expect([await prisma.favoriteTrack.count(w), await prisma.playlist.count(w), await prisma.trackOpinion.count(w), await prisma.listenSession.count(w), await prisma.playlistItem.count({ where: { playlistId: pl.body.id } })]).toEqual([0, 0, 0, 0, 0]);
    expect(await prisma.musicTrack.count({ where: { id: t.id } })).toBe(1);
  });
});
