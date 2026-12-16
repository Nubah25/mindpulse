import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { Prisma } from '@prisma/client';
import { prisma } from '../../src/lib/prisma';
import { encrypt } from '../../src/lib/crypto';
import { GAMES, QUESTION_SETS } from '../../prisma/seed-data';
import { addDays, dateOnly, localParts, ymd } from '../../src/lib/time';
import { computeDailyRisk } from '../../src/risk/engine';
import { auc } from '../../src/lib/modelReports';
import { api, createStaff, registerPatient, resetDb } from '../helpers';

let admin: { accessToken: string };
let reviewer: { accessToken: string };
const as = (t: { accessToken: string }) => ({ Authorization: `Bearer ${t.accessToken}` });

beforeAll(async () => {
  await resetDb();
  for (const s of QUESTION_SETS) {
    await prisma.questionSet.create({
      data: {
        type: s.type, version: 1, isActive: 'isActive' in s ? s.isActive : true, scoringKey: 'scoringKey' in s ? s.scoringKey : null,
        questions: {
          create: s.questions.map((q, i) => ({
            order: i + 1, key: q.key, text: q.text, answerType: q.answerType,
            options: (q.options ?? undefined) as Prisma.InputJsonValue | undefined, isSafetyItem: q.isSafetyItem ?? false,
          })),
        },
      },
    });
  }
  await prisma.game.createMany({ data: GAMES.map((g) => ({ ...g, config: g.config as Prisma.InputJsonValue })) });
  admin = await createStaff('admin');
  reviewer = await createStaff('pharmacist_reviewer');
});
afterAll(() => prisma.$disconnect());

async function onboarded() {
  const p = await registerPatient();
  await prisma.patientProfile.update({ where: { userId: p.user.id }, data: { onboardedAt: new Date(Date.now() - 20 * 86_400_000), timezone: 'Asia/Dhaka', usualSleepHours: 8 } });
  return p;
}

/** A day of journal + game + chat activity that's steadily hard for this person (the risk index's signals). */
async function hardDay(userId: string, daysAgo: number) {
  const at = new Date(`${ymd(addDays(dateOnly(localParts('Asia/Dhaka').date), -daysAgo))}T06:00:00.000Z`);
  await prisma.journalEntry.create({ data: { userId, type: 'text', text: encrypt('a day'), source: 'mobile', createdAt: at, sentimentScore: -0.5, absolutistCount: 2, firstPersonRatio: 0.08 } });
  await prisma.gameSession.create({ data: { userId, gameId: 'echoes_of_joy', startedAt: at, completed: false, localHour: 12, metrics: { pairsFound: 3, mismatches: 8, pairsPerMinute: 1 } } });
  await prisma.chatConversation.create({
    data: { userId, source: 'mobile', startedAt: at, messages: { create: [{ role: 'user', content: encrypt('hi'), createdAt: at, riskLevel: 'concern' }, { role: 'user', content: encrypt('hi'), createdAt: at, riskLevel: 'none' }] } },
  });
}

async function dailyCheckin(userId: string, daysAgo: number, routine: number, mood: number, sleep = 8) {
  const set = await prisma.questionSet.findFirstOrThrow({ where: { type: 'daily' }, include: { questions: true } }); // legacy set (inactive); Phase 3 removes daily inputs from the risk index
  const day = ymd(addDays(dateOnly(localParts('Asia/Dhaka').date), -daysAgo));
  const vals: Record<string, unknown> = { sleep_hours: sleep, mood, meals: 'yes', activity: 'yes', contact: true };
  await prisma.checkin.create({
    data: {
      userId, setId: set.id, kind: 'daily', legacy: true, source: 'mobile', submittedAt: new Date(`${day}T06:00:00.000Z`), totalScore: routine,
      answers: { create: set.questions.map((q) => ({ questionId: q.id, value: vals[q.key] as Prisma.InputJsonValue })) },
    },
  });
}

describe('admin access', () => {
  it('every Phase 6 admin route is admin-only (patients and reviewers get 403)', async () => {
    const p = await onboarded();
    for (const path of ['/admin/analytics', '/admin/moderation', '/admin/model-reports', '/admin/audit-logs', '/admin/question-sets']) {
      expect((await api().get(`/api/v1${path}`).set(as(p))).status).toBe(403);
      expect((await api().get(`/api/v1${path}`).set(as(reviewer))).status).toBe(403);
      expect((await api().get(`/api/v1${path}`).set(as(admin))).status).toBe(200);
    }
  });
});

describe('analytics: aggregate only, groups under 10 hidden', () => {
  it('hides everything while fewer than 10 people are behind a number, then shows it', async () => {
    const small = await api().get('/api/v1/admin/analytics?days=30').set(as(admin));
    expect(small.body.minGroupSize).toBe(10);
    expect(small.body.activeUsers).toBeNull();
    expect(small.body.chatbot).toBeNull();
    expect(small.body.games.find((g: { gameId: string }) => g.gameId === 'fresh_slash')?.avgFrustrationDelta ?? null).toBeNull();

    expect(small.body.weeklyCompletion).toBeNull();
    expect(small.body.weeklyBands).toBeNull();

    // 11 more patients (onboarded 8 days ago, so one Weekly Progress was due), each with an answer and a game.
    const wpSet = await prisma.questionSet.findFirstOrThrow({ where: { type: 'weekly_progress' } });
    for (let i = 0; i < 11; i++) {
      const p = await onboarded();
      await prisma.patientProfile.update({ where: { userId: p.user.id }, data: { onboardedAt: addDays(new Date(), -8) } });
      await prisma.checkin.create({
        data: { userId: p.user.id, setId: wpSet.id, kind: 'weekly_progress', source: 'web', totalScore: i < 6 ? 3 : 7, band: i < 6 ? 'low' : 'moderate', scoringKey: 'wp-v1', submittedAt: addDays(new Date(), -1) },
      });
      await prisma.gameSession.create({ data: { userId: p.user.id, gameId: 'echoes_of_joy', startedAt: new Date(), completed: i % 2 === 0, localHour: 20, metrics: {}, source: 'web' } });
      // A Fresh Slash Release round: tension 4 before, 2 or 3 after.
      const after = i % 2 === 0 ? 2 : 3;
      await prisma.gameSession.create({ data: { userId: p.user.id, gameId: 'fresh_slash', mode: 'release', startedAt: new Date(), completed: true, localHour: 20, metrics: { mode: 'release', frustrationBefore: 4, frustrationAfter: after, frustrationDelta: after - 4 }, source: 'web' } });
    }
    const big = await api().get('/api/v1/admin/analytics?days=30').set(as(admin));
    expect(big.body.activeUsers).toBeGreaterThanOrEqual(11);
    expect(big.body.weeklyCompletion).toBeGreaterThan(0);
    expect(big.body.weeklyCompletion).toBeLessThanOrEqual(1);
    expect(big.body.weeklyBands).toMatchObject({ total: 11, high: null }); // fewer than 10 per band → hidden
    expect(big.body.weeks.at(-1)).toHaveProperty('weeklyProgress');
    const echoes = big.body.games.find((g: { gameId: string }) => g.gameId === 'echoes_of_joy');
    expect(echoes).toMatchObject({ players: 11, sessions: 11 });
    // Fresh Slash: the average change in tension after a Release round (6 × −2 and 5 × −1 → −1.55).
    expect(big.body.games.find((g: { gameId: string }) => g.gameId === 'fresh_slash')).toMatchObject({ players: 11, avgFrustrationDelta: -1.55 });
    expect(echoes).not.toHaveProperty('avgFrustrationDelta');
    // Games nobody (or < 10 people) played stay hidden.
    expect(big.body.games.find((g: { gameId: string }) => g.gameId === 'mindword') ?? { players: null, sessions: null }).toMatchObject({ players: null, sessions: null });
    // Nothing identifying leaks into the payload.
    expect(JSON.stringify(big.body)).not.toMatch(/@test\.dev|userId|email/);
    expect((await api().get('/api/v1/admin/analytics?days=12').set(as(admin))).status).toBe(400);
  });
});

describe('moderation queue', () => {
  it('lists flags without text; reveal needs a reason and is audit-logged; resolve once', async () => {
    const p = await onboarded();
    const entry = await prisma.journalEntry.create({ data: { userId: p.user.id, type: 'text', text: encrypt('a flagged sentence'), crisisFlag: true, source: 'web' } });
    const flag = await prisma.moderationFlag.create({ data: { userId: p.user.id, sourceType: 'journal', sourceId: entry.id, reason: 'crisis' } });

    const list = await api().get('/api/v1/admin/moderation').set(as(admin));
    const row = list.body.find((f: { id: string }) => f.id === flag.id);
    expect(row).toMatchObject({ sourceType: 'journal', reason: 'crisis', status: 'open' });
    expect(row.subject).toMatch(/^P-[0-9A-F]{6}$/);
    expect(JSON.stringify(list.body)).not.toMatch(/flagged sentence|@test\.dev/);

    expect((await api().post(`/api/v1/admin/moderation/${flag.id}/reveal`).set(as(admin)).send({})).status).toBe(400);
    const reveal = await api().post(`/api/v1/admin/moderation/${flag.id}/reveal`).set(as(admin)).send({ reason: 'Checking the crisis match was correct' });
    expect(reveal.body.text).toBe('a flagged sentence');
    expect(await prisma.auditLog.count({ where: { action: 'reveal', entityType: 'moderation_flag', entityId: flag.id } })).toBe(1);

    const done = await api().post(`/api/v1/admin/moderation/${flag.id}/resolve`).set(as(admin)).send({ status: 'reviewed' });
    expect(done.body.status).toBe('reviewed');
    expect((await api().post(`/api/v1/admin/moderation/${flag.id}/resolve`).set(as(admin)).send({ status: 'dismissed' })).status).toBe(409);
    expect((await api().get('/api/v1/admin/moderation?status=reviewed').set(as(admin))).body.map((f: { id: string }) => f.id)).toContain(flag.id);
  });
});

describe('question-set editor (versioned)', () => {
  it('a wording edit creates and activates a new version with the same locked scoring (wp-v1); past answers keep the old wording', async () => {
    type QSet = { id: string; version: number; questions: { id: string; key: string; text: string; options: { value: number | string; label: string }[] }[] };
    const v1 = (await api().get('/api/v1/question-sets/weekly_progress/active').set(as(await onboarded()))).body as QSet;
    const answers = { wp_overall: 0, wp_sleep: 0, wp_interest: 0, wp_energy: 0, wp_mood: 0 };
    const p = await onboarded();
    await prisma.patientProfile.update({ where: { userId: p.user.id }, data: { onboardedAt: new Date(Date.now() - 8 * 86_400_000) } });
    const sub = await api().post('/api/v1/weekly-progress').set(as(p)).send({ setId: v1.id, answers });
    expect(sub.status).toBe(201);

    const edits = v1.questions.map((q, i) => ({ key: q.key, text: i === 0 ? `${q.text} (this week)` : q.text, options: q.options }));
    // Option values are fixed (scoring depends on them), and every question must be sent.
    const badOptions = edits.map((e, i) => (i === 1 ? { ...e, options: e.options.map((o) => ({ ...o, value: Number(o.value) + 1 })) } : e));
    expect((await api().post(`/api/v1/admin/question-sets/${v1.id}/versions`).set(as(admin)).send({ questions: badOptions })).status).toBe(422);
    expect((await api().post(`/api/v1/admin/question-sets/${v1.id}/versions`).set(as(admin)).send({ questions: edits.slice(1) })).status).toBe(422);

    const created = await api().post(`/api/v1/admin/question-sets/${v1.id}/versions`).set(as(admin)).send({ questions: edits });
    expect(created.status).toBe(201);
    expect(created.body).toMatchObject({ type: 'weekly_progress', version: v1.version + 1, isActive: true });
    expect((await prisma.questionSet.findUniqueOrThrow({ where: { id: created.body.id } })).scoringKey).toBe('wp-v1');
    const q = (await api().get('/api/v1/weekly-progress/questions').set(as(p))).body;
    expect(q.setId).toBe(created.body.id);
    expect(q.questions[0].text).toMatch(/\(this week\)$/);

    // The earlier answer still points at version 1 and its original wording.
    const old = await prisma.checkin.findUniqueOrThrow({ where: { id: sub.body.record.id }, include: { set: true } });
    expect(old.set.version).toBe(v1.version);
    expect((await prisma.question.findFirstOrThrow({ where: { setId: v1.id, order: 1 } })).text).toBe(v1.questions[0].text);

    // A form loaded before a wording-only edit is still scored (same scoring key), so nobody loses their answers.
    const p2 = await onboarded();
    await prisma.patientProfile.update({ where: { userId: p2.user.id }, data: { onboardedAt: new Date(Date.now() - 8 * 86_400_000) } });
    expect((await api().post('/api/v1/weekly-progress').set(as(p2)).send({ setId: v1.id, answers })).status).toBe(201);
    // Only the active version can be edited; and it's audit-logged.
    expect((await api().post(`/api/v1/admin/question-sets/${v1.id}/versions`).set(as(admin)).send({ questions: edits })).status).toBe(409);
    expect(await prisma.auditLog.count({ where: { action: 'new_version', entityType: 'question_set', entityId: created.body.id } })).toBe(1);
  });
});

describe('model reports & audit log', () => {
  it('lists the trained model, re-evaluates on demand, and the audit log pages newest first', async () => {
    const r = await api().get('/api/v1/admin/model-reports').set(as(admin));
    expect(r.body.active).toMatch(/^ml-v3/);
    expect(r.body.rules).toBe('rules-v2');
    const training = r.body.reports.find((x: { modelName: string }) => x.modelName === 'risk-ml');
    expect(training.metrics.logisticRegression.auc).toBeGreaterThan(0.7);
    // The report records what changed and why (the daily check-in was removed).
    expect(training.metrics.change).toMatch(/Daily check-in removed/);
    expect(training.metrics.featureNames.join()).not.toMatch(/routine|mood|missed_checkin/);
    const ev = await api().post('/api/v1/admin/model-reports/evaluate').set(as(admin));
    expect(ev.status).toBe(201);
    expect(ev.body).toMatchObject({ modelName: 'risk-ml-eval', metrics: { kind: 'evaluation', rules: 'rules-v2' } });
    expect(ev.body.metrics.data).toMatch(/Weekly Progress/);

    const page1 = await api().get('/api/v1/admin/audit-logs?limit=2').set(as(admin));
    expect(page1.body.items).toHaveLength(2);
    expect(page1.body.items[0].action).toBe('evaluate');
    expect(page1.body.entityTypes).toEqual(expect.arrayContaining(['moderation_flag', 'question_set', 'model_report']));
    const page2 = await api().get(`/api/v1/admin/audit-logs?limit=2&before=${encodeURIComponent(page1.body.nextBefore)}`).set(as(admin));
    expect(new Date(page2.body.items[0].createdAt) < new Date(page1.body.items[1].createdAt) || page2.body.items[0].id !== page1.body.items[0].id).toBe(true);
    const reveals = await api().get('/api/v1/admin/audit-logs?action=reveal').set(as(admin));
    expect(reveals.body.items.every((i: { action: string }) => i.action === 'reveal')).toBe(true);
  });

  it('AUC helper: perfect, random-ish, and one-class inputs', () => {
    expect(auc([0.1, 0.2, 0.8, 0.9], [0, 0, 1, 1])).toBe(1);
    expect(auc([0.5, 0.5, 0.5, 0.5], [0, 1, 0, 1])).toBe(0.5);
    expect(auc([0.1, 0.2], [1, 1])).toBeNull();
  });
});

describe('ML-only highs nudge at most once a week', () => {
  it('a steadily hard fortnight → one extra-support event, not one per day', async () => {
    const p = await onboarded();
    for (let d = 16; d >= 0; d--) await hardDay(p.user.id, d);
    const today = localParts('Asia/Dhaka').date;
    const yesterday = ymd(addDays(dateOnly(today), -1));
    const first = await computeDailyRisk(p.user.id, yesterday);
    expect(first!.band).toBe('high');
    expect(first!.supportEvent).toMatchObject({ level: 'extra_support', trigger: 'high_daily_risk' });
    const second = await computeDailyRisk(p.user.id, today);
    expect(second!.band).toBe('high');
    expect(second!.supportEvent).toBeNull();
  });
});
