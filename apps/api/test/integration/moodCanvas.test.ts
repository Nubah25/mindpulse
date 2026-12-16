import { randomUUID } from 'crypto';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { Prisma } from '@prisma/client';
import { prisma } from '../../src/lib/prisma';
import { invalidateKeywordCache } from '../../src/lib/crisisPipeline';
import { BUILT_IN_DESIGNS } from '../../src/lib/moodCanvas';
import { CRISIS_KEYWORDS, GAMES } from '../../prisma/seed-data';
import { api, createStaff, registerPatient, resetDb } from '../helpers';

beforeAll(async () => {
  await resetDb();
  await prisma.crisisKeyword.createMany({ data: CRISIS_KEYWORDS });
  await prisma.game.createMany({ data: GAMES.map((g) => ({ ...g, config: g.config as Prisma.InputJsonValue })) });
  invalidateKeywordCache();
});
afterAll(() => prisma.$disconnect());

async function patient() {
  const p = await registerPatient();
  return { ...p, auth: { Authorization: `Bearer ${p.accessToken}` } };
}
async function admin() {
  const a = await createStaff('admin');
  return { Authorization: `Bearer ${a.accessToken}` };
}

// A real (tiny) PNG: 1×1 pixel.
const PNG = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
const artwork = (over: Record<string, unknown> = {}) => ({
  mode: 'coloring', title: 'Happy daisy', designId: 'flowers-daisy', category: 'flowers', difficulty: 'simple',
  completed: false, progress: 0.4, createdAt: '2026-12-10T10:00:00Z', updatedAt: '2026-12-10T10:05:00Z',
  png: PNG, thumb: PNG, state: { v: 1, doc: { v: 1, cursor: 1, ops: [{ op: 'fill', areas: { r1: 4282664004 } }] } },
  ...over,
});
const UPLOAD = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200"><g id="regions"><path id="sky" d="M0 0H200V120H0Z"/><path id="hill" d="M0 120Q100 60 200 120V200H0Z"/></g><g id="lines"><text x="100" y="40">Breathe</text></g></svg>`;

describe('MoodCanvas', () => {
  it('is on, in fifth place, and its config lists the switched-on designs (built-ins without their SVG)', async () => {
    const p = await patient();
    const games = await api().get('/api/v1/games').set(p.auth);
    const mc = games.body.find((g: { id: string }) => g.id === 'mood_canvas');
    expect(mc).toMatchObject({ sortOrder: 5, modes: ['coloring', 'free'], goodFor: 'calm' });
    expect(mc.config.designs).toHaveLength(BUILT_IN_DESIGNS.length);
    expect(mc.config.designs[0]).toMatchObject({ category: 'flowers', difficulty: 'simple', source: 'MindPulse team', licence: 'CC0-1.0' });
    expect(mc.config.designs.every((d: { svg?: string }) => d.svg === undefined)).toBe(true);

    const cfg = await api().get('/api/v1/games/mood_canvas/config').set(p.auth);
    expect(cfg.body.config.designs).toHaveLength(BUILT_IN_DESIGNS.length);
    expect(cfg.headers.etag).toBeTruthy();
  });

  it('designs: list by category, and one design as SVG', async () => {
    const p = await patient();
    const ocean = await api().get('/api/v1/games/mood-canvas/designs?category=ocean').set(p.auth);
    expect(ocean.body.length).toBeGreaterThanOrEqual(8);
    expect(ocean.body.every((d: { category: string }) => d.category === 'ocean')).toBe(true);
    expect((await api().get('/api/v1/games/mood-canvas/designs?category=nope').set(p.auth)).status).toBe(400);
    const one = await api().get(`/api/v1/games/mood-canvas/designs/${ocean.body[0].id}`).set(p.auth);
    expect(one.status).toBe(200);
    expect(one.headers['content-type']).toMatch(/image\/svg\+xml/);
    expect(one.headers['content-security-policy']).toMatch(/sandbox/);
    expect(String(one.body ?? one.text)).toContain('<svg');
    expect((await api().get('/api/v1/games/mood-canvas/designs/nope').set(p.auth)).status).toBe(404);
    expect((await api().get('/api/v1/games/mood-canvas/designs')).status).toBe(401);
  });

  it('sessions: the metrics the game logs are accepted; anything about colours or mood is refused', async () => {
    const p = await patient();
    const s = (metrics: Record<string, unknown>) => ({ clientId: randomUUID(), gameId: 'mood_canvas', mode: metrics.mode, source: 'web', startedAt: new Date(Date.now() - 600_000).toISOString(), completed: true, localHour: 19, metrics });
    const good = { mode: 'coloring', designId: 'mandala-lotus', category: 'mandala', difficulty: 'medium', strokes: 3, fills: 40, undoCount: 2, colorsUsedCount: 7, paletteUsed: 'calm', completed: true, saved: true, exported: false, sessionLengthS: 540 };
    const res = await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [s(good), s({ ...good, favouriteColour: '#ff0000' })] });
    expect(res.status).toBe(201);
    expect(res.body.results.map((r: { status: string }) => r.status)).toEqual(['created', 'rejected']);
  });

  it('synced pictures: only with sync on, private to their owner, last write wins, and gone when sync is turned off', async () => {
    const p = await patient();
    const other = await patient();
    const put = (id: string, body: unknown, who = p) => api().put(`/api/v1/games/mood-canvas/artworks/${id}`).set(who.auth).send(body as object);

    const off = await put('art_one', artwork());
    expect(off.status).toBe(409);
    expect(off.body.error?.code ?? off.body.code).toBe('sync_off');

    await api().put('/api/v1/games/settings').set(p.auth).send({ options: { canvasSync: true } });
    expect((await put('art_one', artwork())).status).toBe(201);
    expect((await put('art_one', artwork({ progress: 0.8, updatedAt: '2026-12-10T11:00:00Z' }))).status).toBe(200);
    // An older copy doesn't replace a newer one.
    expect((await put('art_one', artwork({ progress: 0.1, updatedAt: '2026-12-10T10:30:00Z' }))).body.applied).toBe(false);

    const list = await api().get('/api/v1/games/mood-canvas/artworks').set(p.auth);
    expect(list.body).toHaveLength(1);
    expect(list.body[0]).toMatchObject({ id: 'art_one', title: 'Happy daisy', progress: 0.8, mode: 'coloring', thumb: PNG });
    expect(list.body[0].png).toBeUndefined();
    const full = await api().get('/api/v1/games/mood-canvas/artworks/art_one').set(p.auth);
    expect(full.body).toMatchObject({ png: PNG, state: { v: 1 } });

    // Encrypted at rest.
    const row = await prisma.moodCanvasArtwork.findFirstOrThrow({ where: { userId: p.user.id } });
    expect(row.title).not.toContain('daisy');
    expect(row.png).not.toBe(PNG);

    // Someone else never sees it.
    expect((await api().get('/api/v1/games/mood-canvas/artworks/art_one').set(other.auth)).status).toBe(404);
    expect((await api().get('/api/v1/games/mood-canvas/artworks').set(other.auth)).body).toEqual([]);

    // Checks: PNG only, free painting has no design, ids are simple.
    expect((await put('art_two', artwork({ png: 'R0lGODlhAQABAAAAACw=' }))).status).toBe(400);
    expect((await put('art_two', artwork({ mode: 'free' }))).status).toBe(400);
    expect((await put('bad id!', artwork())).status).toBe(400);
    expect((await put('art_free', artwork({ mode: 'free', designId: undefined, category: undefined, difficulty: undefined, title: 'Painting' }))).status).toBe(201);

    expect((await api().delete('/api/v1/games/mood-canvas/artworks/art_free').set(p.auth)).status).toBe(204);
    expect((await api().get('/api/v1/games/mood-canvas/artworks').set(p.auth)).body).toHaveLength(1);

    await api().put('/api/v1/games/settings').set(p.auth).send({ options: { canvasSync: false } });
    expect(await prisma.moodCanvasArtwork.count({ where: { userId: p.user.id } })).toBe(0);
  });

  it('a big picture (up to 5 MB) is accepted; more is refused', async () => {
    const p = await patient();
    await api().put('/api/v1/games/settings').set(p.auth).send({ options: { canvasSync: true } });
    const pad = (bytes: number) => Buffer.concat([Buffer.from(PNG, 'base64'), Buffer.alloc(Math.round(bytes) - 70)]).toString('base64');
    expect((await api().put('/api/v1/games/mood-canvas/artworks/art_big').set(p.auth).send(artwork({ png: pad(3 * 1024 * 1024) }))).status).toBe(201);
    expect((await api().put('/api/v1/games/mood-canvas/artworks/art_huge').set(p.auth).send(artwork({ png: pad(5.2 * 1024 * 1024) }))).status).toBe(400);
  });

  it('deleting the account deletes the pictures', async () => {
    const p = await patient();
    await api().put('/api/v1/games/settings').set(p.auth).send({ options: { canvasSync: true } });
    await api().put('/api/v1/games/mood-canvas/artworks/art_x').set(p.auth).send(artwork());
    await prisma.user.delete({ where: { id: p.user.id } });
    expect(await prisma.moodCanvasArtwork.count({ where: { userId: p.user.id } })).toBe(0);
  });

  it('admin: check, upload, switch off and on, delete; bad SVGs and crisis words are refused', async () => {
    const auth = await admin();
    const p = await patient();
    expect((await api().get('/api/v1/admin/mood-canvas/designs').set(p.auth)).status).toBe(403);

    const all = await api().get('/api/v1/admin/mood-canvas/designs').set(auth);
    expect(all.body).toHaveLength(BUILT_IN_DESIGNS.length);
    expect(all.body[0].svg).toBeUndefined();

    const check = await api().post('/api/v1/admin/mood-canvas/designs/check').set(auth).send({ svg: UPLOAD });
    expect(check.body).toMatchObject({ ok: true, regions: 2, regionIds: ['sky', 'hill'] });
    const open = await api().post('/api/v1/admin/mood-canvas/designs/check').set(auth).send({ svg: UPLOAD.replace('V200H0Z', 'V200H0') });
    expect(open.body.ok).toBe(false);
    expect(open.body.problems.join(' ')).toMatch(/"hill" is not closed/);

    const fields = { title: 'Calm hills', category: 'landscapes', difficulty: 'simple', source: 'Drawn by the MindPulse team', licence: 'CC0-1.0' };
    expect((await api().post('/api/v1/admin/mood-canvas/designs').set(auth).send({ ...fields, svg: UPLOAD.replace('id="hill" ', '') })).status).toBe(400);
    const word = CRISIS_KEYWORDS.find((k) => k.language === 'en')!.phrase;
    const crisisTitle = await api().post('/api/v1/admin/mood-canvas/designs').set(auth).send({ ...fields, title: `Hills ${word}`, svg: UPLOAD });
    expect(crisisTitle.status).toBe(400);
    expect(crisisTitle.body.error?.code ?? crisisTitle.body.code).toBe('crisis_keyword');
    expect((await api().post('/api/v1/admin/mood-canvas/designs').set(auth).send({ ...fields, svg: UPLOAD.replace('Breathe', word) })).status).toBe(400);
    expect((await api().post('/api/v1/admin/mood-canvas/designs').set(auth).send({ ...fields, svg: UPLOAD.replace('<g id="lines">', '<script>x()</script><g id="lines">') })).status).toBe(400);

    const created = await api().post('/api/v1/admin/mood-canvas/designs').set(auth).send({ ...fields, svg: UPLOAD });
    expect(created.status).toBe(201);
    expect(created.body).toMatchObject({ ...fields, regions: 2, builtIn: false, isActive: true });
    const id = created.body.id as string;
    expect(id).toMatch(/^custom-calm-hills-/);

    // The game gets it, with its SVG (it isn't inside the app).
    const cfg = await api().get('/api/v1/games/mood_canvas/config').set(p.auth);
    expect(cfg.body.config.designs.find((d: { id: string }) => d.id === id)).toMatchObject({ svg: UPLOAD, regions: 2 });

    // Switch a built-in off: it leaves the game's list; it can't be deleted.
    const daisy = 'flowers-daisy';
    expect((await api().patch(`/api/v1/admin/mood-canvas/designs/${daisy}`).set(auth).send({ isActive: false })).body.isActive).toBe(false);
    const after = await api().get('/api/v1/games/mood_canvas/config').set(p.auth);
    expect(after.body.config.designs.some((d: { id: string }) => d.id === daisy)).toBe(false);
    expect(after.headers.etag).not.toBe(cfg.headers.etag);
    expect((await api().delete(`/api/v1/admin/mood-canvas/designs/${daisy}`).set(auth)).status).toBe(400);
    await api().patch(`/api/v1/admin/mood-canvas/designs/${daisy}`).set(auth).send({ isActive: true });
    expect((await api().patch(`/api/v1/admin/mood-canvas/designs/${id}`).set(auth).send({ title: `Calm ${word}` })).status).toBe(400);

    expect((await api().delete(`/api/v1/admin/mood-canvas/designs/${id}`).set(auth)).status).toBe(204);
    expect(await prisma.auditLog.count({ where: { entityType: 'mood_canvas_design', entityId: id } })).toBe(2);
  });
});
