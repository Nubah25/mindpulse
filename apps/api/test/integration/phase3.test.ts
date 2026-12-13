import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import type { Prisma } from '@prisma/client';
import { prisma } from '../../src/lib/prisma';
import { setLlm } from '../../src/lib/llm';
import { invalidateKeywordCache } from '../../src/lib/crisisPipeline';
import { computeDailyRisk } from '../../src/risk/engine';
import { runNightlyRisk } from '../../src/jobs';
import { addDays, dateOnly, localParts, ymd } from '../../src/lib/time';
import { CRISIS_KEYWORDS, GAMES, HELPLINES, QUESTION_SETS } from '../../prisma/seed-data';
import { FakeLlm } from '../fakeLlm';
import { encrypt } from '../../src/lib/crypto';
import { api, createStaff, registerPatient, resetDb } from '../helpers';

let dailySet: { id: string; questions: { id: string; key: string }[] };

beforeAll(async () => {
  await resetDb();
  await prisma.crisisKeyword.createMany({ data: CRISIS_KEYWORDS });
  await prisma.helpline.createMany({ data: HELPLINES });
  await prisma.game.createMany({ data: GAMES.map((g) => ({ ...g, config: g.config as Prisma.InputJsonValue })) });
  const daily = QUESTION_SETS.find((s) => s.type === 'daily')!;
  dailySet = await prisma.questionSet.create({
    data: { type: 'daily', version: 1, isActive: false, questions: { create: daily.questions.map((q, i) => ({ order: i + 1, key: q.key, text: q.text, answerType: q.answerType })) } },
    include: { questions: { orderBy: { order: 'asc' } } },
  });
  invalidateKeywordCache();
});
beforeEach(() => setLlm(new FakeLlm()));
afterAll(async () => {
  setLlm(undefined);
  await prisma.$disconnect();
});

async function onboardedPatient() {
  const p = await registerPatient();
  await prisma.patientProfile.update({
    where: { userId: p.user.id },
    data: { onboardedAt: new Date(Date.now() - 30 * 86_400_000), usualSleepHours: 8, timezone: 'Asia/Dhaka' },
  });
  return { ...p, auth: { Authorization: `Bearer ${p.accessToken}` } };
}

/** A legacy daily check-in N days ago (kept for history; must no longer affect the risk index). */
async function legacyDaily(userId: string, daysAgo: number, routine: number) {
  const day = ymd(addDays(dateOnly(localParts('Asia/Dhaka').date), -daysAgo));
  await prisma.checkin.create({
    data: { userId, setId: dailySet.id, kind: 'daily', legacy: true, source: 'mobile', submittedAt: new Date(`${day}T06:00:00.000Z`), totalScore: routine },
  });
}

/**
 * One day of activity N days ago (Dhaka noon): a journal entry (tone), a game session (strain) and chat
 * messages, `flagged` of which the safety classifier marked concern. Late-night (02:00) activity optional.
 */
async function day(userId: string, daysAgo: number, o: { sentiment: number; absolutist?: number; selfBlame: number; completed?: boolean; chat?: number; flagged?: number; lateNight?: number }) {
  const ymdDay = ymd(addDays(dateOnly(localParts('Asia/Dhaka').date), -daysAgo));
  const at = new Date(`${ymdDay}T06:00:00.000Z`); // 12:00 in Dhaka
  await prisma.journalEntry.create({
    data: { userId, type: 'text', text: encrypt('a day'), source: 'mobile', createdAt: at, sentimentScore: o.sentiment, absolutistCount: o.absolutist ?? 0, firstPersonRatio: 0.08 },
  });
  await prisma.gameSession.create({
    data: { userId, gameId: 'echo_dialogue', startedAt: at, endedAt: at, completed: o.completed ?? true, localHour: 12, metrics: { selfBlameShare: o.selfBlame } },
  });
  const n = o.chat ?? 2;
  if (n) {
    await prisma.chatConversation.create({
      data: {
        userId, source: 'mobile', startedAt: at,
        messages: { create: Array.from({ length: n }, (_, i) => ({ role: 'user' as const, content: encrypt('hi'), createdAt: at, riskLevel: i < (o.flagged ?? 0) ? 'concern' : 'none' })) },
      },
    });
  }
  for (let i = 0; i < (o.lateNight ?? 0); i++) {
    await prisma.gameSession.create({ data: { userId, gameId: 'breathsync', startedAt: new Date(`${ymdDay}T20:00:00.000Z`), completed: true, localHour: 2, metrics: {} } });
  }
  return ymdDay;
}
const STEADY = { sentiment: 0.5, selfBlame: 0.1, chat: 2, flagged: 0 };
const HARD = { sentiment: -0.6, absolutist: 3, selfBlame: 0.9, completed: false, chat: 3, flagged: 3 };
const HEAVY_USUAL = { sentiment: -0.5, absolutist: 2, selfBlame: 0.8, completed: false, chat: 2, flagged: 1 };

describe('daily risk index (rules-v2 + ML v3, no daily check-in data)', () => {
  it('a steady fortnight then a much harder day → high band, explained components, one extra-support event', async () => {
    const p = await onboardedPatient();
    for (let d = 14; d >= 1; d--) await day(p.user.id, d, STEADY);
    const today = await day(p.user.id, 0, HARD);

    const r = await computeDailyRisk(p.user.id);
    expect(r).toMatchObject({ date: today, band: 'high' });
    expect(r!.supportEvent).toMatchObject({ level: 'extra_support', trigger: 'high_daily_risk' });

    const row = await prisma.dailyRiskIndex.findFirstOrThrow({ where: { userId: p.user.id, date: dateOnly(today) } });
    const comps = row.components as Record<string, { basis: string; z: number }>;
    expect(Object.keys(comps)).toEqual(expect.arrayContaining(['journal', 'games', 'chat', 'late_night']));
    expect(Object.keys(comps)).not.toEqual(expect.arrayContaining(['routine']));
    expect(comps.journal.basis).toBe('personal');
    expect(row.modelVersion).toMatch(/^ml-v3/);
    expect(row.components).toMatchObject({ rules: { version: 'rules-v2', band: 'high' }, ml: { version: row.modelVersion } });

    // Recomputing the same day doesn't create a second event.
    const again = await computeDailyRisk(p.user.id);
    expect(again!.supportEvent).toBeNull();
    expect(await prisma.supportEvent.count({ where: { userId: p.user.id, trigger: 'high_daily_risk' } })).toBe(1);
  });

  it('a typical day is low; patients see only soft labels', async () => {
    const p = await onboardedPatient();
    for (let d = 14; d >= 0; d--) await day(p.user.id, d, STEADY);
    const res = await api().get('/api/v1/risk/today').set(p.auth);
    expect(res.body).toMatchObject({ band: 'low', label: 'a good stretch' });
    expect(res.body.nextStep).toBeTruthy();
    expect(JSON.stringify(res.body)).not.toMatch(/score|depression/i);

    const trend = await api().get('/api/v1/risk/daily').set(p.auth);
    expect(trend.status).toBe(200);
    expect(trend.body.at(-1)).toMatchObject({ band: 'low', label: 'a good stretch' });
  });

  it('old daily check-ins (legacy) no longer change the index at all', async () => {
    const a = await onboardedPatient();
    const b = await onboardedPatient();
    for (let d = 14; d >= 0; d--) {
      await day(a.user.id, d, STEADY);
      await day(b.user.id, d, STEADY);
      await legacyDaily(b.user.id, d, d === 0 ? 5 : 90); // a terrible "routine" today — ignored
    }
    const ra = await computeDailyRisk(a.user.id, undefined, { createEvents: false });
    const rb = await computeDailyRisk(b.user.id, undefined, { createEvents: false });
    expect(rb!.score).toBe(ra!.score);
    expect(rb!.band).toBe('low');
  });

  it('a day with no activity at all has no index (never a "missed check-in" penalty)', async () => {
    const p = await onboardedPatient();
    for (let d = 14; d >= 1; d--) await day(p.user.id, d, STEADY);
    expect(await computeDailyRisk(p.user.id, undefined, { createEvents: false })).toBeNull();
  });

  it('slow drift: a steadily hard fortnight looks "typical" to the rules, but the ML model raises the band', async () => {
    const p = await onboardedPatient();
    for (let d = 14; d >= 0; d--) await day(p.user.id, d, HEAVY_USUAL);
    const r = await computeDailyRisk(p.user.id, undefined, { createEvents: false });
    const row = await prisma.dailyRiskIndex.findFirstOrThrow({ where: { userId: p.user.id, date: dateOnly(r!.date) } });
    const c = row.components as { rules: { band: string; score: number }; ml: { score: number } };
    expect(c.rules.band).toBe('low'); // same as their own last 14 days
    expect(c.ml.score).toBeGreaterThan(c.rules.score);
    expect(r!.band).not.toBe('low');
    expect(row.score).toBe(c.ml.score);
  });

  it('RISK_MODEL=rules switches the ML model off', async () => {
    process.env.RISK_MODEL = 'rules';
    try {
      const p = await onboardedPatient();
      for (let d = 14; d >= 0; d--) await day(p.user.id, d, HEAVY_USUAL);
      const r = await computeDailyRisk(p.user.id, undefined, { createEvents: false });
      const row = await prisma.dailyRiskIndex.findFirstOrThrow({ where: { userId: p.user.id, date: dateOnly(r!.date) } });
      expect(row.modelVersion).toBe('rules-v2');
      expect(r!.band).toBe('low');
    } finally {
      delete process.env.RISK_MODEL;
    }
  });

  it('nightly job computes yesterday only for users at 02:xx local time', async () => {
    const p = await onboardedPatient();
    await day(p.user.id, 0, STEADY); // the run below is at 02:30 tomorrow, so it scores today
    const at0230Dhaka = new Date(`${localParts('Asia/Dhaka').date}T20:30:00.000Z`); // 02:30 next day in Dhaka (UTC+6)
    const notNow = new Date(`${localParts('Asia/Dhaka').date}T06:30:00.000Z`); // 12:30 Dhaka
    expect(await runNightlyRisk(notNow)).toBe(0);
    expect(await runNightlyRisk(at0230Dhaka)).toBeGreaterThanOrEqual(1);
    const yesterdayOfRun = ymd(addDays(dateOnly(localParts('Asia/Dhaka', at0230Dhaka).date), -1));
    expect(await prisma.dailyRiskIndex.count({ where: { userId: p.user.id, date: dateOnly(yesterdayOfRun) } })).toBe(1);
  });
});

describe('game sessions', () => {
  const base = { startedAt: new Date(Date.now() - 300_000).toISOString(), endedAt: new Date().toISOString(), completed: true, localHour: 20 };

  it('logs metrics and returns no support event for ordinary play', async () => {
    const p = await onboardedPatient();
    const res = await api().post('/api/v1/games/breathsync/sessions').set(p.auth).send({ ...base, metrics: { dropOffSecond: 180, holdErrorStd: 0.21 } });
    expect(res.status).toBe(201);
    expect(res.body).toMatchObject({ riskLevel: 'none', supportEvent: null });
    const list = await api().get('/api/v1/games/breathsync/sessions').set(p.auth);
    expect(list.body[0].metrics).toMatchObject({ dropOffSecond: 180, lateNight: false });
  });

  it('a Lantern Drift worry with crisis words → emergency support, text stored encrypted', async () => {
    const p = await onboardedPatient();
    const res = await api().post('/api/v1/games/lantern_drift/sessions').set(p.auth)
      .send({ ...base, localHour: 2, metrics: { lanterns: 1 }, freeText: 'sometimes I want to die' });
    expect(res.body.riskLevel).toBe('crisis');
    expect(res.body.supportEvent).toMatchObject({ level: 'emergency', trigger: 'crisis_words' });
    expect(res.body.support.helplines.length).toBeGreaterThan(0);
    const row = await prisma.gameSession.findFirstOrThrow({ where: { userId: p.user.id } });
    expect(row.freeText!.startsWith('enc:v1:')).toBe(true);
    expect(row.crisisFlag).toBe(true);
    expect((row.metrics as { lateNight: boolean }).lateNight).toBe(true);
  });

  it('late-night worry with concern → comfort event tagged late_night_distress', async () => {
    const p = await onboardedPatient();
    const res = await api().post('/api/v1/games/lantern_drift/sessions').set(p.auth)
      .send({ ...base, localHour: 3, metrics: {}, freeText: 'I feel hopeless about everything' });
    expect(res.body.supportEvent).toMatchObject({ level: 'comfort', trigger: 'late_night_distress' });
  });

  it('ignores free text for games that do not collect it, and validates input', async () => {
    const p = await onboardedPatient();
    await api().post('/api/v1/games/grounding_54321/sessions').set(p.auth).send({ ...base, metrics: { interTapMeanMs: 1800 }, freeText: 'kill myself' });
    const row = await prisma.gameSession.findFirstOrThrow({ where: { userId: p.user.id } });
    expect(row.freeText).toBeNull();
    expect((await api().post('/api/v1/games/nope/sessions').set(p.auth).send({ ...base, metrics: {} })).status).toBe(404);
    expect((await api().post('/api/v1/games/breathsync/sessions').set(p.auth).send({ ...base, localHour: 25, metrics: {} })).status).toBe(400);
    expect((await api().post('/api/v1/games/breathsync/sessions').set(p.auth).send({ ...base, metrics: { nested: { a: 1 } } })).status).toBe(400);
  });
});

describe('admin console API', () => {
  it('is admin-only', async () => {
    const p = await onboardedPatient();
    const reviewer = await createStaff('pharmacist_reviewer');
    expect((await api().get('/api/v1/admin/crisis-keywords').set(p.auth)).status).toBe(403);
    expect((await api().get('/api/v1/admin/helplines').set('Authorization', `Bearer ${reviewer.accessToken}`)).status).toBe(403);
  });

  it('a new crisis keyword takes effect immediately, and is audit-logged', async () => {
    const admin = await createStaff('admin');
    const auth = { Authorization: `Bearer ${admin.accessToken}` };
    const p = await onboardedPatient();
    const conv = await api().post('/api/v1/chat/conversations').set(p.auth).send({});
    const before = await api().post(`/api/v1/chat/conversations/${conv.body.id}/messages`).set(p.auth).send({ content: 'I want to disappear forever' });
    expect(before.body.riskLevel).toBe('none');

    const add = await api().post('/api/v1/admin/crisis-keywords').set(auth).send({ phrase: '  Disappear   Forever!', language: 'en', severity: 3 });
    expect(add.status).toBe(201);
    expect(add.body.phrase).toBe('disappear forever');
    expect((await api().post('/api/v1/admin/crisis-keywords').set(auth).send({ phrase: 'disappear forever', language: 'en', severity: 3 })).status).toBe(409);

    const after = await api().post(`/api/v1/chat/conversations/${conv.body.id}/messages`).set(p.auth).send({ content: 'I want to disappear forever' });
    expect(after.body.riskLevel).toBe('crisis');
    expect(await prisma.auditLog.count({ where: { entityType: 'crisis_keyword', action: 'create' } })).toBe(1);
  });

  it('helplines: create, verify, deactivate — patients only see active ones', async () => {
    const admin = await createStaff('admin');
    const auth = { Authorization: `Bearer ${admin.accessToken}` };
    const created = await api().post('/api/v1/admin/helplines').set(auth).send({ country: 'bd', name: 'Test line', phone: '+880 1234-567', hours: '24/7' });
    expect(created.body).toMatchObject({ country: 'BD', isActive: true, verified: false });
    const upd = await api().put(`/api/v1/admin/helplines/${created.body.id}`).set(auth).send({ verified: true });
    expect(upd.body).toMatchObject({ verified: true, isActive: true });
    await api().put(`/api/v1/admin/helplines/${created.body.id}`).set(auth).send({ isActive: false });
    const p = await onboardedPatient();
    const em = await api().get('/api/v1/support/emergency').set(p.auth);
    expect(em.body.helplines.map((h: { name: string }) => h.name)).not.toContain('Test line');
  });

  it('game content edits keep the shape the games need', async () => {
    const admin = await createStaff('admin');
    const auth = { Authorization: `Bearer ${admin.accessToken}` };
    const games = await api().get('/api/v1/admin/games').set(auth);
    const tcs = games.body.find((g: { id: string }) => g.id === 'thought_cloud_sorter');
    const ok = await api().put('/api/v1/admin/games/thought_cloud_sorter/config').set(auth)
      .send({ config: { ...tcs.config, negative: [...tcs.config.negative, 'I can’t do anything right'] } });
    expect(ok.status).toBe(200);
    const p = await onboardedPatient();
    const pub = await api().get('/api/v1/games').set(p.auth);
    expect(pub.body.find((g: { id: string }) => g.id === 'thought_cloud_sorter').config.negative).toContain('I can’t do anything right');

    expect((await api().put('/api/v1/admin/games/thought_cloud_sorter/config').set(auth).send({ config: { negative: ['x'] } })).body.error.message).toMatch(/balanced/);
    expect((await api().put('/api/v1/admin/games/thought_cloud_sorter/config').set(auth).send({ config: { ...tcs.config, negative: 'x' } })).status).toBe(400);
    expect((await api().put('/api/v1/admin/games/thought_cloud_sorter/config').set(auth).send({ config: { ...tcs.config, negative: [] } })).status).toBe(400);
    expect(await prisma.auditLog.count({ where: { entityType: 'game_config' } })).toBe(1);
  });
});
