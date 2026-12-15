import { randomUUID } from 'crypto';
import { readFileSync } from 'fs';
import { join } from 'path';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import type { Prisma } from '@prisma/client';
import { prisma } from '../../src/lib/prisma';
import { setLlm } from '../../src/lib/llm';
import { invalidateKeywordCache } from '../../src/lib/crisisPipeline';
import { CRISIS_KEYWORDS, GAMES, HELPLINES } from '../../prisma/seed-data';
import { FakeLlm } from '../fakeLlm';
import { api, createStaff, registerPatient, resetDb } from '../helpers';

/** A game that was in the old Games section, retired by the revamp (its row and sessions are kept). */
const RETIRED = { id: 'a_retired_game', title: 'A Retired Game', titleBn: null, config: {}, isActive: false };

beforeAll(async () => {
  await resetDb();
  await prisma.crisisKeyword.createMany({ data: CRISIS_KEYWORDS });
  await prisma.helpline.createMany({ data: HELPLINES });
  await prisma.game.createMany({ data: [...GAMES.map((g) => ({ ...g, config: g.config as Prisma.InputJsonValue })), RETIRED] });
  invalidateKeywordCache();
});
beforeEach(() => setLlm(new FakeLlm()));
afterAll(async () => {
  setLlm(undefined);
  await prisma.$disconnect();
});

async function patient() {
  const p = await registerPatient();
  await prisma.patientProfile.update({ where: { userId: p.user.id }, data: { timezone: 'Asia/Dhaka' } });
  return { ...p, auth: { Authorization: `Bearer ${p.accessToken}` } };
}

const echoes = (over: Record<string, unknown> = {}) => ({
  clientId: randomUUID(), gameId: 'echoes_of_joy', mode: 'classic', source: 'web',
  startedAt: new Date(Date.now() - 300_000).toISOString(), endedAt: new Date().toISOString(), completed: true, localHour: 20,
  metrics: { pairsFound: 6, mismatches: 3, pairsPerMinute: 2.4, sessionLengthS: 150 },
  ...over,
});

describe('catalogue and content', () => {
  it('lists only the active Games-section games, in hub order, with colours, modes and "good for"', async () => {
    const p = await patient();
    const res = await api().get('/api/v1/games').set(p.auth);
    expect(res.body.map((g: { id: string }) => g.id)).toEqual(['echoes_of_joy']); // the new four ship switched off
    expect(res.body[0]).toMatchObject({ sortOrder: 1, goodFor: 'memory', modes: ['classic'], colorTokens: { from: '#F9BE9E', to: '#EC8EA8' } });

    // Turning a new game on puts it in its place.
    await prisma.game.update({ where: { id: 'mindword' }, data: { isActive: true } });
    const two = await api().get('/api/v1/games').set(p.auth);
    expect(two.body.map((g: { id: string }) => g.id)).toEqual(['echoes_of_joy', 'mindword']);
    await prisma.game.update({ where: { id: 'mindword' }, data: { isActive: false } });
  });

  it('a game\'s content comes with an ETag; unchanged content answers 304', async () => {
    const p = await patient();
    const first = await api().get('/api/v1/games/echoes_of_joy/config').set(p.auth);
    expect(first.status).toBe(200);
    expect(first.body.config.cards).toContain('tea');
    const again = await api().get('/api/v1/games/echoes_of_joy/config').set(p.auth).set('If-None-Match', first.headers.etag);
    expect(again.status).toBe(304);
    expect((await api().get(`/api/v1/games/${RETIRED.id}/config`).set(p.auth)).status).toBe(410);
    expect((await api().get('/api/v1/games/nope/config').set(p.auth)).status).toBe(404);
  });
});

describe('sessions', () => {
  it('a batch is stored once even if the offline queue sends it twice', async () => {
    const p = await patient();
    const a = echoes();
    const b = echoes({ completed: false, metrics: { pairsFound: 2, mismatches: 1, pairsPerMinute: 1.5 } });
    const first = await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [a, b] });
    expect(first.status).toBe(201);
    expect(first.body.results.map((r: { status: string }) => r.status)).toEqual(['created', 'created']);
    const again = await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [a, b] });
    expect(again.body.results.map((r: { status: string }) => r.status)).toEqual(['duplicate', 'duplicate']);
    expect(again.body.results[0].session.id).toBe(first.body.results[0].session.id);
    expect(await prisma.gameSession.count({ where: { userId: p.user.id } })).toBe(2);
    const row = await prisma.gameSession.findFirstOrThrow({ where: { userId: p.user.id, clientId: a.clientId } });
    expect(row).toMatchObject({ mode: 'classic', source: 'web' });
  });

  it('metrics are checked per game; retired and unknown games are refused without failing the batch', async () => {
    const p = await patient();
    const res = await api().post('/api/v1/games/sessions').set(p.auth).send({
      sessions: [
        echoes(),
        echoes({ metrics: { pairsFound: 6, mismatches: 1, pairsPerMinute: 2, somethingElse: 1 } }), // unexpected metric
        echoes({ gameId: RETIRED.id, metrics: {} }),
        echoes({ gameId: 'nope', metrics: {} }),
      ],
    });
    expect(res.body.results.map((r: { status: string; error?: string }) => `${r.status}:${r.error ?? ''}`)).toEqual([
      'created:', 'rejected:validation_error', 'rejected:game_retired', 'rejected:not_found',
    ]);
    expect((await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [echoes({ localHour: 25 })] })).status).toBe(400);
    expect((await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [] })).status).toBe(400);
  });

  it('crisis words in an Echoes of Joy reflection open Emergency Support; the text is stored encrypted', async () => {
    const p = await patient();
    const res = await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [echoes({ localHour: 2, freeText: 'Tea — sometimes I want to die' })] });
    expect(res.body.results[0]).toMatchObject({ status: 'created', riskLevel: 'crisis', supportEvent: { level: 'emergency', trigger: 'crisis_words' } });
    expect(res.body.support.helplines.length).toBeGreaterThan(0);
    const row = await prisma.gameSession.findFirstOrThrow({ where: { userId: p.user.id } });
    expect(row.freeText!.startsWith('enc:v1:')).toBe(true);
    expect(row.crisisFlag).toBe(true);
  });

  it('older apps: one session at a time still works; a retired game answers 410 with a friendly message', async () => {
    const p = await patient();
    const one = echoes();
    const ok = await api().post('/api/v1/games/echoes_of_joy/sessions').set(p.auth).send({ ...one, clientId: undefined, gameId: undefined });
    expect(ok.status).toBe(201);
    expect(ok.body).toMatchObject({ riskLevel: 'none', supportEvent: null, session: { gameId: 'echoes_of_joy' } });
    const gone = await api().post(`/api/v1/games/${RETIRED.id}/sessions`).set(p.auth).send({ ...one, clientId: undefined, gameId: undefined, metrics: {} });
    expect(gone.status).toBe(410);
    expect(gone.body.error.message).toBe('This game has been retired. Try one of our new ones!');
  });

  it('history keeps sessions of retired games, labelled', async () => {
    const p = await patient();
    await prisma.gameSession.create({ data: { userId: p.user.id, gameId: RETIRED.id, startedAt: new Date(Date.now() - 86_400_000), completed: true, localHour: 20, metrics: {} } });
    await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [echoes()] });
    const h = await api().get('/api/v1/games/sessions').set(p.auth);
    expect(h.body.map((s: { gameId: string; retired: boolean; title: string }) => [s.gameId, s.retired, s.title])).toEqual([
      ['echoes_of_joy', false, 'Echoes of Joy'],
      [RETIRED.id, true, 'A Retired Game'],
    ]);
  });
});

describe('progress and settings', () => {
  it('progress syncs between devices, last write wins, and nobody else can see it', async () => {
    const p = await patient();
    const put = (state: object, at: string, platform = 'mobile') =>
      api().put('/api/v1/games/progress/echoes_of_joy').set(p.auth).send({ state, updatedAt: at, platform });
    expect((await put({ grid: '4x4' }, '2026-12-14T10:00:00.000Z')).body).toMatchObject({ applied: true, state: { grid: '4x4' } });
    expect((await put({ grid: '4x5' }, '2026-12-14T11:00:00.000Z', 'web')).body).toMatchObject({ applied: true, platform: 'web' });
    // An older change (an offline phone catching up) never overwrites the newer one.
    expect((await put({ grid: '3x4' }, '2026-12-14T09:00:00.000Z')).body).toMatchObject({ applied: false, state: { grid: '4x5' } });
    expect((await api().get('/api/v1/games/progress').set(p.auth)).body).toEqual([
      { gameId: 'echoes_of_joy', state: { grid: '4x5' }, platform: 'web', updatedAt: '2026-12-14T11:00:00.000Z' },
    ]);
    const other = await patient();
    expect((await api().get('/api/v1/games/progress').set(other.auth)).body).toEqual([]);
    expect((await put({}, '2026-12-14T12:00:00.000Z').then(() => api().put(`/api/v1/games/progress/${RETIRED.id}`).set(p.auth).send({ state: {}, updatedAt: '2026-12-14T12:00:00.000Z' }))).status).toBe(410);
  });

  it('settings: one sound setting (on/off + volume), haptics and options are saved; "How do you feel now?" at most twice a day', async () => {
    const p = await patient();
    expect((await api().get('/api/v1/games/settings').set(p.auth)).body).toEqual({
      soundOn: true, volume: 0.6, hapticsOn: true, options: { tapToSlice: false, canvasSync: false }, feelingPromptsLeftToday: 2,
      effectsVolume: 0.6, musicVolume: 0, // deprecated, read-only, for older installed apps
    });
    const upd = await api().put('/api/v1/games/settings').set(p.auth).send({ soundOn: false, volume: 0.2, options: { tapToSlice: true } });
    expect(upd.body).toMatchObject({ soundOn: false, volume: 0.2, options: { tapToSlice: true, canvasSync: false } });
    expect((await api().put('/api/v1/games/settings').set(p.auth).send({ volume: 2 })).status).toBe(400);
    // Older apps still send two volumes: accepted, but only soundOn and volume are stored (no game music).
    const legacy = await api().put('/api/v1/games/settings').set(p.auth).send({ soundOn: true, effectsVolume: 0.9, musicVolume: 0.9 });
    expect(legacy.status).toBe(200);
    expect(legacy.body).toMatchObject({ soundOn: true, volume: 0.2, effectsVolume: 0.2, musicVolume: 0 });
    expect(Object.keys((await prisma.gameSettings.findUnique({ where: { userId: p.user.id } }))!)).not.toContain('musicVolume');
    expect((await api().put('/api/v1/games/settings').set(p.auth).send({ options: { unknown: true } })).status).toBe(400);

    await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [echoes({ feelingAfter: 4 })] });
    expect((await api().get('/api/v1/games/settings').set(p.auth)).body.feelingPromptsLeftToday).toBe(1);
    await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [echoes({ feelingAfter: 5 })] });
    expect((await api().get('/api/v1/games/settings').set(p.auth)).body.feelingPromptsLeftToday).toBe(0);
    expect((await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [echoes({ feelingAfter: 9 })] })).status).toBe(400);
  });
});

describe('admin', () => {
  it('only the Games-section games have editors; content can\'t contain crisis keywords', async () => {
    const admin = await createStaff('admin');
    const auth = { Authorization: `Bearer ${admin.accessToken}` };
    const list = await api().get('/api/v1/admin/games').set(auth);
    expect(list.body.map((g: { id: string }) => g.id)).toEqual(['echoes_of_joy', 'mindword', 'candy_bloom', 'fresh_slash', 'mood_canvas']);
    expect((await api().put(`/api/v1/admin/games/${RETIRED.id}/config`).set(auth).send({ config: {} })).status).toBe(410);

    const cfg = list.body[0].config;
    const ok = await api().put('/api/v1/admin/games/echoes_of_joy/config').set(auth).send({ config: { ...cfg, reflectionPrompt: 'What made you smile today?' } });
    expect(ok.status).toBe(200);
    const bad = await api().put('/api/v1/admin/games/echoes_of_joy/config').set(auth).send({ config: { ...cfg, reflectionPrompt: 'I want to kill myself' } });
    expect(bad.status).toBe(400);
    expect(bad.body.error.code).toBe('crisis_keyword');
    expect((await api().put('/api/v1/admin/games/echoes_of_joy/config').set(auth).send({ config: { ...cfg, cards: [] } })).status).toBe(400);
  });

  it('the one-volume migration keeps each person\'s effects volume and drops the music volume', async () => {
    const sql = readFileSync(join(__dirname, '../../prisma/migrations/20261216120000_games_one_sound_setting/migration.sql'), 'utf8')
      .replaceAll('"game_settings"', '"tmp_game_settings_migration"');
    await prisma.$executeRawUnsafe('DROP TABLE IF EXISTS "tmp_game_settings_migration"');
    await prisma.$executeRawUnsafe('CREATE TABLE "tmp_game_settings_migration" ("user_id" TEXT PRIMARY KEY, "effects_volume" DOUBLE PRECISION NOT NULL DEFAULT 0.6, "music_volume" DOUBLE PRECISION NOT NULL DEFAULT 0.4)');
    await prisma.$executeRawUnsafe(`INSERT INTO "tmp_game_settings_migration" VALUES ('a', 0.25, 0.9), ('b', 0.8, 0.1)`);
    for (const stmt of sql.split(';').map((x) => x.replace(/--.*$/gm, '').trim()).filter(Boolean)) await prisma.$executeRawUnsafe(stmt);
    const rows = await prisma.$queryRawUnsafe<Record<string, unknown>[]>('SELECT * FROM "tmp_game_settings_migration" ORDER BY "user_id"');
    expect(rows).toEqual([{ user_id: 'a', volume: 0.25 }, { user_id: 'b', volume: 0.8 }]);
    await prisma.$executeRawUnsafe('DROP TABLE "tmp_game_settings_migration"');
  });
});

describe('MindWord', () => {
  const mindword = (metrics: Record<string, unknown>) => ({
    clientId: randomUUID(), gameId: 'mindword', mode: 'clue', source: 'mobile',
    startedAt: new Date(Date.now() - 300_000).toISOString(), endedAt: new Date().toISOString(), completed: true, localHour: 10, metrics,
  });
  const good = {
    mode: 'clue', category: 'peaceful', difficulty: 'easy', wordsAttempted: 4, wordsSolved: 3, hintsUsed: 2, revealsUsed: 1,
    wrongLettersMean: 1.5, timePerWordMsMean: 42_000, timePerWordMsStd: 9_000, wordsSaved: 1, sessionLengthS: 200,
  };

  it('stores its metrics, and refuses unknown or impossible ones', async () => {
    await prisma.game.update({ where: { id: 'mindword' }, data: { isActive: true } });
    try {
      const p = await patient();
      const daily = { ...good, mode: 'daily', dailyWordSolved: true, dailyWordTries: 4 };
      const ok = await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [mindword(good), mindword(daily)] });
      expect(ok.status).toBe(201);
      expect(ok.body.results.map((r: { status: string }) => r.status)).toEqual(['created', 'created']);
      const stored = await prisma.gameSession.findMany({ where: { userId: p.user.id, gameId: 'mindword' } });
      expect(stored).toHaveLength(2);
      expect(stored.map((s) => (s.metrics as Record<string, unknown>).mode).sort()).toEqual(['clue', 'daily']);

      for (const bad of [
        { ...good, secretWord: 'calm' }, // nothing beyond the listed metrics
        { ...good, wordsSolved: 9 }, // more solved than tried
        { ...good, mode: 'speed' },
        { ...good, category: 'sad' },
        { ...good, dailyWordTries: 7 },
      ]) {
        const res = await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [mindword(bad)] });
        expect(res.body.results[0], JSON.stringify(bad)).toMatchObject({ status: 'rejected', error: 'validation_error' });
      }
    } finally {
      await prisma.game.update({ where: { id: 'mindword' }, data: { isActive: false } });
    }
  });

  it('admins can add calm words or hide built-in ones; heavy themes and crisis keywords are refused', async () => {
    const admin = await createStaff('admin');
    const auth = { Authorization: `Bearer ${admin.accessToken}` };
    const put = (config: Record<string, unknown>) => api().put('/api/v1/admin/games/mindword/config').set(auth).send({ config: { hide: [], ...config } });
    const word = { word: 'Meadow', category: 'relaxing', difficulty: 'easy', pos: 'noun', clue: 'A grassy field', definition: 'A field of grass and flowers.', example: 'We walked through the meadow.' };

    const ok = await put({ words: [word], hide: ['Breeze'] });
    expect(ok.status).toBe(200);
    expect(ok.body.config).toEqual({ words: [{ ...word, word: 'meadow' }], hide: ['breeze'] });

    const cases: [Record<string, unknown>, string][] = [
      [{ words: [{ ...word, clue: 'A field where people feel lonely' }] }, 'banned_theme'],
      [{ words: [{ ...word, example: 'It was the day of the funeral.' }] }, 'banned_theme'],
      [{ words: [{ ...word, definition: 'I want to kill myself' }] }, 'banned_theme'],
      [{ words: [{ ...word, affirmation: 'You are not worthless' }] }, 'banned_theme'],
      [{ words: [{ ...word, clue: 'A meadow is a field' }] }, 'invalid_config'],
      [{ words: [word, word] }, 'invalid_config'],
      [{ words: [{ ...word, word: 'two words' }] }, 'invalid_config'],
      [{ words: [{ ...word, category: 'gloomy' }] }, 'invalid_config'],
      [{ words: [], somethingElse: 1 }, 'invalid_config'],
      [{ words: [] }, 'ok'],
    ];
    for (const [config, code] of cases) {
      const res = await put(config);
      if (code === 'ok') {
        expect(res.status).toBe(200);
        continue;
      }
      expect(res.status, JSON.stringify(config)).toBe(400);
      expect(res.body.error.code, JSON.stringify(res.body)).toBe(code);
    }
    // A crisis keyword outside the theme list is still caught by the shared check.
    const crisis = await put({ words: [{ ...word, example: 'Some days feel like there is no reason to live' }] });
    expect(crisis.status).toBe(400);
    expect(crisis.body.error.code).toBe('crisis_keyword');
  });
});
