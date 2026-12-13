import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { Prisma } from '@prisma/client';
import { prisma } from '../../src/lib/prisma';
import { QUESTION_SETS } from '../../prisma/seed-data';
import { api, registerPatient, resetDb } from '../helpers';

const as = (t: { accessToken: string }) => ({ Authorization: `Bearer ${t.accessToken}` });
const DAY = 86_400_000;
const A = (overall: number, sleep: number, interest: number, energy: number, mood: number) =>
  ({ wp_overall: overall, wp_sleep: sleep, wp_interest: interest, wp_energy: energy, wp_mood: mood });

let setId: string;
beforeAll(async () => {
  await resetDb();
  for (const s of QUESTION_SETS) {
    const created = await prisma.questionSet.create({
      data: {
        type: s.type, version: 1, isActive: 'isActive' in s ? s.isActive : true, scoringKey: 'scoringKey' in s ? s.scoringKey : null,
        questions: {
          create: s.questions.map((q, i) => ({
            order: i + 1, key: q.key, text: q.text, textBn: q.textBn ?? null, answerType: q.answerType,
            options: (q.options ?? Prisma.JsonNull) as Prisma.InputJsonValue, isSafetyItem: q.isSafetyItem ?? false,
          })),
        },
      },
    });
    if (s.type === 'weekly_progress') setId = created.id;
  }
});
afterAll(() => prisma.$disconnect());

/** A patient whose Weekly Progress is due (onboarded more than 7 days ago). */
async function duePatient(onboardedDaysAgo = 8) {
  const p = await registerPatient();
  await prisma.patientProfile.update({ where: { userId: p.user.id }, data: { onboardedAt: new Date(Date.now() - onboardedDaysAgo * DAY) } });
  return p;
}
const submit = (p: { accessToken: string }, body: Record<string, unknown>) => api().post('/api/v1/weekly-progress').set(as(p)).send({ setId, ...body });

/** Add an earlier completed week directly (as if answered `daysAgo` days ago). */
async function pastWeek(userId: string, daysAgo: number, s: ReturnType<typeof A>, extra: Partial<Prisma.CheckinUncheckedCreateInput> = {}) {
  const total = Object.values(s).reduce((a, b) => a + b, 0);
  const at = new Date(Date.now() - daysAgo * DAY);
  await prisma.checkin.create({
    data: {
      userId, setId, kind: 'weekly_progress', source: 'mobile', submittedAt: at, cycleStart: at, scoringKey: 'wp-v1',
      totalScore: total, band: total >= 10 ? 'high' : total >= 5 ? 'moderate' : 'low', scores: s, coreMoodScore: s.wp_interest + s.wp_mood, ...extra,
    },
  });
}

describe('status and questions', () => {
  it('a new user is due 7 days after onboarding; the reminder defaults to Sunday 20:00', async () => {
    const fresh = await duePatient(2);
    const s = await api().get('/api/v1/weekly-progress/status').set(as(fresh));
    expect(s.status).toBe(200);
    expect(s.body).toMatchObject({ due: false, dueSince: null, lastCompletedAt: null, showIntro: false, reminder: { day: 0, time: '20:00', pushEnabled: true } });
    expect(new Date(s.body.nextDueAt).getTime()).toBeGreaterThan(Date.now() + 4 * DAY);
    const due = await duePatient(8);
    expect((await api().get('/api/v1/weekly-progress/status').set(as(due))).body.due).toBe(true);
  });

  it('serves the five questions (EN + BN), the follow-up rules and the disclaimer — never a score', async () => {
    const p = await duePatient();
    const q = await api().get('/api/v1/weekly-progress/questions').set(as(p));
    expect(q.body.scoringKey).toBe('wp-v1');
    expect(q.body.intro.en).toBe('Take a minute to look back on the past 7 days. There are no right or wrong answers.');
    expect(q.body.questions.map((x: { key: string }) => x.key)).toEqual(['wp_overall', 'wp_sleep', 'wp_interest', 'wp_energy', 'wp_mood']);
    expect(q.body.questions[0].options.map((o: { label: string; value: number }) => `${o.label}=${o.value}`)).toEqual(['Good=0', 'Okay=1', 'Not so good=2', 'Poor=3']);
    expect(q.body.questions.every((x: { textBn: string }) => x.textBn.length > 10)).toBe(true);
    expect(q.body.sleepDetail.showWhen).toEqual({ item: 'wp_sleep', min: 1 });
    expect(q.body.safety.showWhen.anyOf).toHaveLength(3);
    expect(q.body.disclaimer.en).toMatch(/isn't a diagnosis/);
    expect(JSON.stringify(q.body)).not.toMatch(/depression|depressed/i);
  });
});

describe('submitting', () => {
  it('scores on the server (client scores ignored), bands and the first-week trend; one per cycle', async () => {
    const p = await duePatient();
    const r = await submit(p, { answers: A(1, 1, 1, 1, 0), total: 0, band: 'low', sleepDetail: 'broken', source: 'mobile' });
    expect(r.status).toBe(201);
    expect(r.body.record).toMatchObject({ total: 4, band: 'low', coreMoodScore: 1, trend: 'first_week', flags: [], sleepChip: 'broken', safetyAnswer: null });
    expect(r.body).toMatchObject({ nextStep: 'encourage', supportEvent: null, previous: null, areas: { hardest: 'wp_overall' } });
    expect(r.body.disclaimer.en).toMatch(/isn't a diagnosis/);
    // Done for this week: the next one is due in 7 days, and a second answer is refused.
    const s = (await api().get('/api/v1/weekly-progress/status').set(as(p))).body;
    expect(s).toMatchObject({ due: false });
    expect(Math.round((new Date(s.nextDueAt).getTime() - Date.now()) / DAY)).toBe(7);
    expect((await submit(p, { answers: A(0, 0, 0, 0, 0) })).status).toBe(409);
  });

  it('refuses incomplete or out-of-range answers', async () => {
    const p = await duePatient();
    expect((await submit(p, { answers: { wp_overall: 1, wp_sleep: 1 } })).status).toBe(422);
    expect((await submit(p, { answers: { ...A(1, 1, 1, 1, 1), extra: 2 } })).status).toBe(422);
    expect((await submit(p, { answers: A(1, 1, 1, 1, 4) })).status).toBe(400);
    expect((await submit(p, { answers: A(1, 1, 1, 1, 1), setId: '00000000-0000-4000-8000-000000000000' })).status).toBe(409);
  });

  it('the sleep detail is kept only when sleep was a problem (never scored)', async () => {
    const p = await duePatient();
    const r = await submit(p, { answers: A(0, 0, 0, 0, 0), sleepDetail: 'too_much' });
    expect(r.body.record.sleepChip).toBeNull();
  });
});

describe('safety follow-up (§4)', () => {
  it('is required when mood ≥ 2, overall = Poor, or total ≥ 10 — and ignored otherwise', async () => {
    for (const answers of [A(0, 0, 0, 0, 2), A(3, 0, 0, 0, 0), A(2, 3, 2, 2, 1)]) {
      const p = await duePatient();
      const r = await submit(p, { answers });
      expect(r.status).toBe(422);
      expect(r.body.error.code).toBe('safety_answer_required');
    }
    const p = await duePatient();
    const r = await submit(p, { answers: A(1, 1, 1, 1, 1), safety: 'yes' });
    expect(r.status).toBe(201);
    expect(r.body.record.safetyAnswer).toBeNull(); // not asked → not stored, no event
    expect(r.body.supportEvent).toBeNull();
  });

  it('"Yes" opens Emergency Support every time: an emergency support event, pushed to the person', async () => {
    const p = await duePatient();
    const r = await submit(p, { answers: A(1, 0, 1, 1, 2), safety: 'yes' });
    expect(r.status).toBe(201);
    expect(r.body.supportEvent).toMatchObject({ level: 'emergency', trigger: 'weekly_progress_safety' });
    expect(await prisma.supportEvent.count({ where: { userId: p.user.id, level: 'emergency' } })).toBe(1);
  });

  it(`"I'd rather not say" shows gentle support (extra support), never forcing anything; "No" adds nothing`, async () => {
    const p = await duePatient();
    const r = await submit(p, { answers: A(1, 0, 1, 1, 2), safety: 'declined' });
    expect(r.body.supportEvent).toMatchObject({ level: 'extra_support', trigger: 'weekly_progress_safety' });
    const q = await duePatient();
    const n = await submit(q, { answers: A(1, 0, 1, 1, 2), safety: 'no' });
    expect(n.body.record.safetyAnswer).toBe('no');
    expect(n.body.supportEvent).toBeNull();
  });
});

describe('trend, patterns and next steps over several weeks', () => {
  it('compares with last week and names what improved; a missed week is a neutral gap', async () => {
    const p = await duePatient(30);
    await pastWeek(p.user.id, 14, A(2, 2, 1, 2, 1)); // total 8
    const r = await submit(p, { answers: A(1, 1, 1, 1, 1), sleepDetail: 'too_little' }); // total 5, compared with 2 weeks ago
    expect(r.body.record.trend).toBe('improving');
    expect(r.body.previous.total).toBe(8);
    expect(r.body.areas).toMatchObject({ improved: 'wp_overall' });
    const h = await api().get('/api/v1/weekly-progress/history?weeks=12').set(as(p));
    expect(h.body.weeks).toHaveLength(12);
    expect(h.body.weeks.at(-1).record).toMatchObject({ total: 5, nextStep: 'extra_support' });
    expect(h.body.weeks.at(-2).record).toBeNull(); // the missed week
    expect(h.body.weeks.at(-3).record.total).toBe(8);
    expect(h.body.bands).toEqual({ low: [0, 4], moderate: [5, 9], high: [10, 15] });
  });

  it('two weeks of core low-mood signs → persistent_low_mood, extra support, and the PHQ-9 comes forward', async () => {
    const p = await duePatient(30);
    // Last monthly check 2 days ago: the next would be 28 days away — more than 14, so it comes forward.
    await prisma.assessment.create({ data: { userId: p.user.id, kind: 'monthly', phq9Score: 5, gad7Score: 4, phq9Item9: 0, severityBand: 'mild', createdAt: new Date(Date.now() - 2 * DAY) } });
    expect((await api().get('/api/v1/assessments/due').set(as(p))).body.due).toBe(false);
    await pastWeek(p.user.id, 7, A(1, 0, 2, 1, 1)); // core 3
    const r = await submit(p, { answers: A(1, 0, 1, 1, 2), safety: 'no' }); // core 3 again
    expect(r.body.record.flags).toEqual(expect.arrayContaining(['core_mood_signs', 'persistent_low_mood']));
    expect(r.body.nextStep).toBe('professional');
    expect(r.body.supportEvent).toMatchObject({ level: 'extra_support', trigger: 'weekly_progress_pattern' });
    expect(r.body.phq9Early).toBe(true);
    expect((await api().get('/api/v1/assessments/due').set(as(p))).body.due).toBe(true);
  });

  it('High two weeks running → sustained_high; sleep hard in 2 of 3 weeks → sleep pattern', async () => {
    const p = await duePatient(30);
    await pastWeek(p.user.id, 7, A(2, 3, 2, 2, 2)); // 11, high
    const r = await submit(p, { answers: A(2, 3, 2, 2, 1), safety: 'no', sleepDetail: 'broken' }); // 10, high
    expect(r.body.record.band).toBe('high');
    expect(r.body.record.flags).toEqual(expect.arrayContaining(['sustained_high', 'sleep_change_pattern', 'energy_function_pattern']));
    expect(r.body.nextStep).toBe('professional');
  });

  it('weeks scored with another version are never compared', async () => {
    const p = await duePatient(30);
    await pastWeek(p.user.id, 7, A(3, 3, 3, 3, 3), { scoringKey: 'wp-v0' });
    const r = await submit(p, { answers: A(0, 0, 0, 0, 0) });
    expect(r.body.record.trend).toBe('first_week');
    expect(r.body.previous).toBeNull();
  });

  it('answered offline: the time it was answered is kept (if within the last week)', async () => {
    const p = await duePatient();
    const answeredAt = new Date(Date.now() - 3 * 3_600_000);
    const r = await submit(p, { answers: A(0, 0, 0, 0, 0), answeredAt: answeredAt.toISOString() });
    expect(new Date(r.body.record.submittedAt).getTime()).toBe(answeredAt.getTime());
  });
});

describe('reminder settings and the one-time intro', () => {
  it('reads and updates day, time, push and time zone; refuses bad values', async () => {
    const p = await duePatient();
    expect((await api().get('/api/v1/me/reminders/weekly').set(as(p))).body).toEqual({ day: 0, time: '20:00', pushEnabled: true, timezone: 'Asia/Dhaka' });
    const r = await api().put('/api/v1/me/reminders/weekly').set(as(p)).send({ day: 5, time: '09:30', pushEnabled: false, timezone: 'Europe/London' });
    expect(r.body).toEqual({ day: 5, time: '09:30', pushEnabled: false, timezone: 'Europe/London' });
    for (const bad of [{ day: 7 }, { time: '25:00' }, { timezone: 'Mars/Olympus' }]) {
      expect((await api().put('/api/v1/me/reminders/weekly').set(as(p)).send(bad)).status).toBe(400);
    }
  });

  it('existing users (with old check-ins) see "Check-ins are now Weekly Progress" once', async () => {
    const p = await duePatient();
    const daily = await prisma.questionSet.findFirstOrThrow({ where: { type: 'daily' } });
    await prisma.checkin.create({ data: { userId: p.user.id, setId: daily.id, kind: 'daily', legacy: true, source: 'mobile', totalScore: 70 } });
    expect((await api().get('/api/v1/weekly-progress/status').set(as(p))).body.showIntro).toBe(true);
    await api().put('/api/v1/me/reminders/weekly').set(as(p)).send({ day: 0, time: '20:00', introSeen: true });
    expect((await api().get('/api/v1/weekly-progress/status').set(as(p))).body.showIntro).toBe(false);
  });
});

describe('the old check-in endpoints (one release)', () => {
  it('daily returns 410 Gone with a clear message', async () => {
    const p = await duePatient();
    for (const r of [
      await api().get('/api/v1/checkins/next?kind=daily').set(as(p)),
      await api().post('/api/v1/checkins').set(as(p)).send({ kind: 'daily', setId, answers: [{ questionId: setId, value: 1 }] }),
    ]) {
      expect(r.status).toBe(410);
      expect(r.body.error.message).toMatch(/Weekly Progress/);
    }
  });

  it('weekly is an alias for Weekly Progress; an old app that cannot ask the safety question gets gentle support', async () => {
    const p = await duePatient();
    const next = await api().get('/api/v1/checkins/next?kind=weekly').set(as(p));
    expect(next.body.set.questions).toHaveLength(5);
    const values: Record<string, number> = A(2, 1, 2, 1, 2);
    const r = await api().post('/api/v1/checkins').set(as(p)).send({
      kind: 'weekly', source: 'mobile', setId: next.body.set.id,
      answers: next.body.set.questions.map((q: { id: string; key: string }) => ({ questionId: q.id, value: values[q.key] })),
    });
    expect(r.status).toBe(201);
    expect(r.body.supportEvent).toMatchObject({ level: 'extra_support', trigger: 'weekly_progress_safety' });
    const rec = await prisma.checkin.findFirstOrThrow({ where: { userId: p.user.id, kind: 'weekly_progress' } });
    expect(rec).toMatchObject({ totalScore: 8, safetyAnswer: 'declined', legacy: false });
  });
});
