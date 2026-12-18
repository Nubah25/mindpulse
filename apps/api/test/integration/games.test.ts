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
    expect(res.body.map((g: { id: string }) => g.id)).toEqual(['echoes_of_joy', 'mindword', 'candy_bloom', 'fresh_slash', 'mood_canvas']);
    expect(res.body[0]).toMatchObject({ sortOrder: 1, goodFor: 'memory', modes: ['classic'], colorTokens: { from: '#F9BE9E', to: '#EC8EA8' } });

    expect(res.body[1]).toMatchObject({ sortOrder: 2, goodFor: 'focus', modes: ['clue', 'relax'], colorTokens: { from: '#AEDABF', to: '#5DAA98' } });
    expect(res.body[2]).toMatchObject({ sortOrder: 3, goodFor: 'concentration', modes: ['levels'], colorTokens: { from: '#F7A9C4', to: '#B7A2EA' } });
    expect(res.body[3]).toMatchObject({ sortOrder: 4, goodFor: 'release', modes: ['frenzy'], colorTokens: { from: '#FF9F80', to: '#FFD26C' } });

    expect(res.body[4]).toMatchObject({ sortOrder: 5, goodFor: 'calm', modes: ['coloring', 'free'], colorTokens: { from: '#9CD2F2', to: '#C0A6EE' } });

    // Switching a game off takes it out of the hub.
    await prisma.game.update({ where: { id: 'mood_canvas' }, data: { isActive: false } });
    const four = await api().get('/api/v1/games').set(p.auth);
    expect(four.body.map((g: { id: string }) => g.id)).toEqual(['echoes_of_joy', 'mindword', 'candy_bloom', 'fresh_slash']);
    await prisma.game.update({ where: { id: 'mood_canvas' }, data: { isActive: true } });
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

  it('old Daily Word sessions stay in history and the data export with a readable label; new ones are refused', async () => {
    const p = await patient();
    await prisma.gameSession.create({
      data: { userId: p.user.id, gameId: 'mindword', mode: 'daily', source: 'mobile', startedAt: new Date(), completed: true, localHour: 9, metrics: { mode: 'daily', dailyWordSolved: true, dailyWordTries: 3 } },
    });
    const history = await api().get('/api/v1/games/sessions').set(p.auth);
    expect(history.status).toBe(200);
    expect(history.body[0]).toMatchObject({ gameId: 'mindword', mode: 'daily', modeLabel: 'Daily Word (no longer offered)', metrics: { dailyWordTries: 3 } });
    const exported = await api().get('/api/v1/me/export').set(p.auth);
    expect(exported.body.games.sessions[0]).toMatchObject({ mode: 'daily', modeLabel: 'Daily Word (no longer offered)' });
    const refused = await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [{ ...mindword(good), mode: 'daily' }] });
    expect(refused.body.results[0]).toMatchObject({ status: 'rejected', error: 'validation_error' });
  });

  it('stores its metrics, and refuses unknown or impossible ones', async () => {
    const p = await patient();
    const relax = { ...good, mode: 'relax' };
    const ok = await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [mindword(good), mindword(relax)] });
    expect(ok.status).toBe(201);
    expect(ok.body.results.map((r: { status: string }) => r.status)).toEqual(['created', 'created']);
    const stored = await prisma.gameSession.findMany({ where: { userId: p.user.id, gameId: 'mindword' } });
    expect(stored).toHaveLength(2);
    expect(stored.map((s) => (s.metrics as Record<string, unknown>).mode).sort()).toEqual(['clue', 'relax']);

    for (const bad of [
      { ...good, secretWord: 'calm' }, // nothing beyond the listed metrics
      { ...good, wordsSolved: 9 }, // more solved than tried
      { ...good, mode: 'speed' },
      { ...good, category: 'sad' },
      { ...good, mode: 'daily' }, // the retired Daily Word
      { ...good, dailyWordSolved: true, dailyWordTries: 2 }, // its metrics are gone too
    ]) {
      const res = await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [mindword(bad)] });
      expect(res.body.results[0], JSON.stringify(bad)).toMatchObject({ status: 'rejected', error: 'validation_error' });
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

describe('Candy Bloom', () => {
  const candy = (metrics: Record<string, unknown>, mode = 'levels') => ({
    clientId: randomUUID(), gameId: 'candy_bloom', mode, source: 'web',
    startedAt: new Date(Date.now() - 120_000).toISOString(), endedAt: new Date().toISOString(), completed: true, localHour: 16, metrics,
  });
  const garden = {
    mode: 'levels', levelId: 12, movesUsed: 18, extraMovesUsed: 0, score: 2450, matches: 22, cascadesMax: 3, specialsCreated: 2,
    invalidSwaps: 1, hintsShown: 1, timeBetweenMovesMsMean: 3200, timeBetweenMovesMsStd: 900, stars: 2, bloomsGrown: 80, sessionLengthS: 95,
  };
  const oldZen = {
    mode: 'zen', movesUsed: 40, matches: 45, cascadesMax: 4, specialsCreated: 3, invalidSwaps: 0, hintsShown: 0,
    timeBetweenMovesMsMean: 4100, timeBetweenMovesMsStd: 1500, bloomsGrown: 160, sessionLengthS: 300,
  };

  it('stores one session per garden attempt; refuses unknown or impossible metrics, and the retired Zen Garden', async () => {
    const p = await patient();
    const ok = await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [candy(garden), candy({ ...garden, levelId: 13, stars: 0 }), candy(oldZen, 'zen')] });
    expect(ok.status).toBe(201);
    expect(ok.body.results.map((r: { status: string }) => r.status)).toEqual(['created', 'created', 'rejected']);
    expect(ok.body.results[2].error).toBe('validation_error');
    const stored = await prisma.gameSession.findMany({ where: { userId: p.user.id, gameId: 'candy_bloom' } });
    expect(stored).toHaveLength(2);

    for (const bad of [
      { ...garden, boardSeed: 9 }, // nothing beyond the listed metrics
      { ...garden, stars: 4 },
      { ...garden, extraMovesUsed: 10 }, // five extra moves are offered once
      { ...garden, levelId: undefined }, // a garden attempt names its level
      oldZen, // the retired Zen Garden
      { ...garden, mode: 'timed' },
    ]) {
      const res = await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [candy(bad)] });
      expect(res.body.results[0], JSON.stringify(bad)).toMatchObject({ status: 'rejected', error: 'validation_error' });
    }
  });

  it('starts with the 60 built-in gardens; admins can edit them, and levels that would not work are refused', async () => {
    const p = await patient();
    const content = await api().get('/api/v1/games/candy_bloom/config').set(p.auth);
    expect(content.status).toBe(200);
    const builtIn = JSON.parse(readFileSync(join(__dirname, '../../prisma/candy-bloom-levels.json'), 'utf8'));
    expect(content.body.config.levels).toEqual(builtIn.levels);

    const admin = await createStaff('admin');
    const auth = { Authorization: `Bearer ${admin.accessToken}` };
    const put = (levels: unknown[]) => api().put('/api/v1/admin/games/candy_bloom/config').set(auth).send({ config: { levels } });
    const edited = [...builtIn.levels];
    edited[0] = { ...edited[0], moves: 14 };
    const ok = await put(edited);
    expect(ok.status).toBe(200);
    expect(ok.body.config.levels[0].moves).toBe(14);

    const cases: [unknown[], RegExp][] = [
      [[{ ...edited[0], goals: [{ type: 'dew' }] }], /Level 1.*dew goal needs dew tiles/],
      [[{ ...edited[0], stars: [3, 2, 1] }], /Level 1.*star scores must rise/],
      [[edited[0], edited[0]], /unique/],
      [[{ ...edited[0], w: 20 }], /Level 1/],
    ];
    for (const [levels, msg] of cases) {
      const res = await put(levels);
      expect(res.status, JSON.stringify(levels).slice(0, 80)).toBe(400);
      expect(res.body.error.code).toBe('invalid_level');
      expect(res.body.error.message).toMatch(msg);
    }
    const empty = await put([]);
    expect(empty.status).toBe(400);
  });
});

describe('Fresh Slash', () => {
  const slash = (metrics: Record<string, unknown>, at = new Date()) => ({
    clientId: randomUUID(), gameId: 'fresh_slash', mode: metrics.mode, source: 'web',
    startedAt: new Date(at.getTime() - 150_000).toISOString(), endedAt: at.toISOString(), completed: true, localHour: 18, metrics,
  });
  const round = { fruitsSliced: 64, fruitsMissed: 20, combos: 3, maxCombo: 4, swipes: 120, meanSwipeSpeedPxS: 1850, swipeSpeedStd: 420, sessionLengthS: 140 };
  const frenzy = (before?: number, after?: number) => ({
    mode: 'frenzy', ...round,
    ...(before !== undefined ? { frustrationBefore: before } : {}),
    ...(after !== undefined ? { frustrationAfter: after } : {}),
    ...(before !== undefined && after !== undefined ? { frustrationDelta: after - before } : {}),
  });
  const comforts = (userId: string) => prisma.supportEvent.findMany({ where: { userId, trigger: 'game_frustration' } });

  it('stores Frenzy sessions (with or without the answers); refuses the retired modes and unknown or inconsistent metrics', async () => {
    const p = await patient();
    const ok = await api().post('/api/v1/games/sessions').set(p.auth).send({
      sessions: [slash(frenzy(4, 2)), slash(frenzy()), slash({ mode: 'zen', ...round }), slash({ ...frenzy(4, 2), mode: 'release' })],
    });
    expect(ok.status).toBe(201);
    expect(ok.body.results.map((r: { status: string }) => r.status)).toEqual(['created', 'created', 'rejected', 'rejected']);
    expect(ok.body.results[0].supportEvent).toBeNull();

    for (const bad of [
      { ...frenzy(3, 2), bombs: 1 }, // nothing beyond the listed metrics
      { ...frenzy(3, 2), frustrationDelta: 1 }, // delta is after − before
      { ...frenzy(3), frustrationDelta: 0 }, // and only when both are answered
      { ...frenzy(6, 2), frustrationDelta: -4 },
      { ...frenzy(3, 2), mode: 'release' }, // retired
      { mode: 'classic', ...round },
      { ...frenzy(), fruitsSliced: -1 },
    ]) {
      const res = await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [slash(bad)] });
      expect(res.body.results[0], JSON.stringify(bad)).toMatchObject({ status: 'rejected', error: 'validation_error' });
    }
  });

  it('"Still feeling a lot?": a 5 after that is higher than before logs a comfort support event', async () => {
    const p = await patient();
    const res = await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [slash(frenzy(2, 5))] });
    expect(res.body.results[0]).toMatchObject({ status: 'created', supportEvent: { level: 'comfort', trigger: 'game_frustration' } });
    const [ev] = await comforts(p.user.id);
    expect(ev.context).toMatchObject({ source: 'game', gameId: 'fresh_slash', sessionId: res.body.results[0].session.id, frustrationBefore: 2, frustrationAfter: 5 });

    // 5 → 5 isn't higher, but it is two 5s in one day.
    const q = await patient();
    const same = await api().post('/api/v1/games/sessions').set(q.auth).send({ sessions: [slash(frenzy(5, 5))] });
    expect(same.body.results[0].supportEvent).toMatchObject({ trigger: 'game_frustration' });

    // Lower after, or a 4: nothing.
    const r = await patient();
    const calmer = await api().post('/api/v1/games/sessions').set(r.auth).send({ sessions: [slash(frenzy(3, 2)), slash(frenzy(1, 4))] });
    expect(calmer.body.results.map((x: { supportEvent: unknown }) => x.supportEvent)).toEqual([null, null]);
    expect(await comforts(r.user.id)).toHaveLength(0);
  });

  it('a second 5 within a day logs it too; one from more than a day ago does not count', async () => {
    const p = await patient();
    const first = await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [slash(frenzy(5, 3))] });
    expect(first.body.results[0].supportEvent).toBeNull();
    const second = await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [slash(frenzy(5, 4))] });
    expect(second.body.results[0].supportEvent).toMatchObject({ level: 'comfort', trigger: 'game_frustration' });

    const q = await patient();
    await api().post('/api/v1/games/sessions').set(q.auth).send({ sessions: [slash(frenzy(5, 3))] });
    await prisma.gameSession.updateMany({ where: { userId: q.user.id }, data: { createdAt: new Date(Date.now() - 25 * 3600 * 1000) } });
    const later = await api().post('/api/v1/games/sessions').set(q.auth).send({ sessions: [slash(frenzy(5, 3))] });
    expect(later.body.results[0].supportEvent).toBeNull();
    // A round with the questions skipped never counts.
    const skipped = await api().post('/api/v1/games/sessions').set(q.auth).send({ sessions: [slash(frenzy())] });
    expect(skipped.body.results[0].supportEvent).toBeNull();
  });

  it("an old Release round's 5 from earlier today still counts towards the second 5", async () => {
    const p = await patient();
    await prisma.gameSession.create({
      data: {
        userId: p.user.id, gameId: 'fresh_slash', mode: 'release', source: 'mobile', completed: true, localHour: 17,
        startedAt: new Date(Date.now() - 3600_000), endedAt: new Date(Date.now() - 3500_000), metrics: { mode: 'release', ...round, frustrationBefore: 5, frustrationAfter: 3, frustrationDelta: -2 },
      },
    });
    const res = await api().post('/api/v1/games/sessions').set(p.auth).send({ sessions: [slash(frenzy(5, 4))] });
    expect(res.body.results[0].supportEvent).toMatchObject({ level: 'comfort', trigger: 'game_frustration' });
  });
});
