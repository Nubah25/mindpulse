import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';
import type { Prisma } from '@prisma/client';
import { prisma } from '../../src/lib/prisma';
import { sentPushes } from '../../src/lib/push';
import { HELPLINES, QUESTION_SETS } from '../../prisma/seed-data';
import { api, createStaff, registerPatient, resetDb, signupBody } from '../helpers';

type BaselineSet = { id: string; questions: { id: string; key: string }[] };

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
  await prisma.helpline.createMany({ data: HELPLINES });
});
afterAll(() => prisma.$disconnect());

async function fetchBaseline(token: string): Promise<BaselineSet> {
  const res = await api().get('/api/v1/question-sets/baseline/active').set('Authorization', `Bearer ${token}`);
  expect(res.status).toBe(200);
  return res.body;
}

/** Screening answers by key: PHQ-9 #1, #2, GAD-7 #1, #2, PHQ-9 #9. */
function screening(set: BaselineSet, a: { phq1?: number; phq2?: number; gad1?: number; gad2?: number; item9?: number } = {}) {
  const v: Record<string, number> = { phq9_1: a.phq1 ?? 1, phq9_2: a.phq2 ?? 0, gad7_1: a.gad1 ?? 1, gad7_2: a.gad2 ?? 0, phq9_9: a.item9 ?? 0 };
  return { source: 'web', baseline: { setId: set.id, answers: set.questions.map((q) => ({ questionId: q.id, value: v[q.key] })) } };
}

const onboard = (token: string, body: object) => api().post('/api/v1/me/onboarding').set('Authorization', `Bearer ${token}`).send(body);

describe('POST /auth/register (the sign-up form)', () => {
  it('saves exactly the sign-up fields: several contacts and medications, sleep from bedtime → wake time', async () => {
    const body = signupBody({
      occupation: 'student', bedtime: '23:30', wakeTime: '07:00',
      emergencyContacts: [
        { name: 'Sister', relation: 'Sister', phone: '+8801711111111' },
        { name: 'Rahim', relation: 'Friend', phone: '+8801722222222' },
      ],
      medications: ['Sertraline 50mg', 'Vitamin D3'],
    });
    const res = await api().post('/api/v1/auth/register').send(body);
    expect(res.status).toBe(201);
    expect(res.body.user.onboarded).toBe(false); // the screening is still to come

    const me = await api().get('/api/v1/me/profile').set('Authorization', `Bearer ${res.body.accessToken}`);
    expect(me.body.profile).toMatchObject({ displayName: 'Test Patient', age: 21, occupation: 'student', bedtime: '23:30', wakeTime: '07:00', usualSleepHours: 7.5 });
    expect(me.body.emergencyContacts.map((c: { name: string }) => c.name).sort()).toEqual(['Rahim', 'Sister']);
    expect(me.body.currentMedicines.map((m: { name: string }) => m.name).sort()).toEqual(['Sertraline 50mg', 'Vitamin D3']);
  });

  it('keeps the optional fields optional', async () => {
    const res = await api().post('/api/v1/auth/register').send(signupBody());
    expect(res.status).toBe(201);
    const me = await api().get('/api/v1/me/profile').set('Authorization', `Bearer ${res.body.accessToken}`);
    expect(me.body.profile).toMatchObject({ occupation: null, bedtime: null, wakeTime: null, usualSleepHours: null });
    expect(me.body.currentMedicines).toEqual([]);
  });

  it('requires name, age, a valid email and at least one emergency contact', async () => {
    const bad = async (over: Record<string, unknown>) => (await api().post('/api/v1/auth/register').send(signupBody(over))).status;
    expect(await bad({ fullName: '' })).toBe(400);
    expect(await bad({ age: undefined })).toBe(400);
    expect(await bad({ age: -5 })).toBe(400);
    expect(await bad({ age: 0 })).toBe(400);
    expect(await bad({ age: 20.5 })).toBe(400);
    expect(await bad({ email: 'not-an-email' })).toBe(400);
    expect(await bad({ emergencyContacts: [] })).toBe(400);
    expect(await bad({ emergencyContacts: [{ name: 'Sister', relation: 'Sister', phone: 'abc' }] })).toBe(400);
    expect(await bad({ emergencyContacts: [{ name: 'Sister', phone: '+8801711111111' }] })).toBe(400); // relationship required
    expect(await bad({ acceptedDisclaimer: false })).toBe(400);
    expect(await bad({ bedtime: '23:00' })).toBe(400); // bedtime without wake-up time
    expect(await bad({ bedtime: '25:00', wakeTime: '07:00' })).toBe(400);
  });

  it('accepts the generated Dart client\'s nulls for unset optional fields', async () => {
    const res = await api().post('/api/v1/auth/register').send(signupBody({ occupation: null, bedtime: null, wakeTime: null, medications: null, language: null, timezone: null }));
    expect(res.status).toBe(201);
  });

  it('has no allergy or other removed fields anywhere in the profile', async () => {
    const p = await registerPatient({ allergies: ['fish'], helpGoals: ['sleep'], priorDiagnosis: 'yes' }); // ignored extras
    const me = await api().get('/api/v1/me/profile').set('Authorization', `Bearer ${p.accessToken}`);
    expect(me.body).not.toHaveProperty('allergies');
    for (const removed of ['supportPersonNote', 'priorDiagnosis', 'helpGoals', 'preferredGames', 'reminderTime', 'consentStoreVoice', 'consentShareCounsel', 'consentAnalytics']) {
      expect(me.body.profile).not.toHaveProperty(removed);
    }
  });
});

describe('GET /question-sets/:type/active', () => {
  it('returns the 5 screening questions with the self-harm item last and marked as safety', async () => {
    const p = await registerPatient();
    const set = await fetchBaseline(p.accessToken);
    expect(set.questions.map((q) => q.key)).toEqual(['phq9_1', 'phq9_2', 'gad7_1', 'gad7_2', 'phq9_9']);
    expect(set.questions[4]).toMatchObject({ key: 'phq9_9', isSafetyItem: true });
  });
  it('returns the Weekly Progress set exactly as specified; the daily set is no longer active', async () => {
    const p = await registerPatient();
    const res = await api().get('/api/v1/question-sets/weekly_progress/active').set('Authorization', `Bearer ${p.accessToken}`);
    expect(res.body.questions.map((q: { key: string }) => q.key)).toEqual(['wp_overall', 'wp_sleep', 'wp_interest', 'wp_energy', 'wp_mood', 'wp_sleep_detail', 'wp_safety']);
    expect((await api().get('/api/v1/question-sets/daily/active').set('Authorization', `Bearer ${p.accessToken}`)).status).toBe(404);
  });
});

describe('POST /me/onboarding (the screening)', () => {
  it('scores PHQ-4, stores the baseline, and finishes onboarding', async () => {
    const p = await registerPatient();
    const set = await fetchBaseline(p.accessToken);
    const res = await onboard(p.accessToken, screening(set, { phq1: 1, phq2: 1, gad1: 2, gad2: 0 }));
    expect(res.status).toBe(201);
    expect(res.body.supportEvent).toBeNull();
    expect(res.body.me.onboarded).toBe(true);
    // Patients never get raw scores back.
    expect(JSON.stringify(res.body.assessment)).not.toMatch(/phq|gad|score/i);

    const a = await prisma.assessment.findFirstOrThrow({ where: { userId: p.user.id }, include: { answers: true } });
    expect(a).toMatchObject({ kind: 'baseline', phq9Score: 2, gad7Score: 2, phq9Item9: 0, severityBand: 'phq4_mild', source: 'web' });
    expect(a.answers).toHaveLength(5);

    const login = await api().post('/api/v1/auth/login').send({ email: p.email, password: 'Passw0rd!x' });
    expect(login.body.user.onboarded).toBe(true);
  });

  it('cannot be submitted twice', async () => {
    const p = await registerPatient();
    const set = await fetchBaseline(p.accessToken);
    expect((await onboard(p.accessToken, screening(set))).status).toBe(201);
    expect((await onboard(p.accessToken, screening(set))).status).toBe(409);
    expect(await prisma.assessment.count({ where: { userId: p.user.id } })).toBe(1);
  });

  it('a self-harm answer > 0 opens Emergency Support straight away (server-side)', async () => {
    const p = await registerPatient();
    const set = await fetchBaseline(p.accessToken);
    const before = sentPushes.length;
    const res = await onboard(p.accessToken, screening(set, { phq1: 0, gad1: 0, item9: 1 }));
    expect(res.status).toBe(201);
    expect(res.body.supportEvent).toMatchObject({ level: 'emergency', trigger: 'phq9_item9' });
    // The backup push is sent after the response (it must never delay it), so wait for it.
    await vi.waitFor(() => expect(sentPushes.length).toBe(before + 1));
    expect(await prisma.supportEvent.count({ where: { userId: p.user.id, level: 'emergency' } })).toBe(1);
  });

  it('a severe PHQ-4 (≥ 9) opens Emergency Support', async () => {
    const p = await registerPatient();
    const set = await fetchBaseline(p.accessToken);
    const res = await onboard(p.accessToken, screening(set, { phq1: 3, phq2: 3, gad1: 2, gad2: 1 }));
    expect(res.body.supportEvent).toMatchObject({ level: 'emergency', trigger: 'severe_baseline' });
  });

  it('requires every answer, valid values and the current question set', async () => {
    const p = await registerPatient();
    const set = await fetchBaseline(p.accessToken);

    const partial = screening(set);
    partial.baseline.answers.pop();
    expect((await onboard(p.accessToken, partial)).status).toBe(400);

    expect((await onboard(p.accessToken, screening(set, { phq1: 4 }))).status).toBe(400);

    const stale = screening(set);
    stale.baseline.setId = '00000000-0000-4000-8000-000000000000';
    expect((await onboard(p.accessToken, stale)).status).toBe(409);

    expect(await prisma.assessment.count({ where: { userId: p.user.id } })).toBe(0);
  });

  it('is patient-only', async () => {
    const admin = await createStaff('admin');
    const set = await fetchBaseline(admin.accessToken);
    expect((await onboard(admin.accessToken, screening(set))).status).toBe(403);
  });
});

describe('Emergency Support', () => {
  it('lists helplines + every emergency contact, logs opening and acknowledging', async () => {
    const p = await registerPatient({
      emergencyContacts: [
        { name: 'Sister', relation: 'Sister', phone: '+8801711111111' },
        { name: 'Rahim', relation: 'Friend', phone: '+8801722222222' },
      ],
    });
    const set = await fetchBaseline(p.accessToken);
    const ob = await onboard(p.accessToken, screening(set, { item9: 2 }));
    const eventId = ob.body.supportEvent.id;

    const em = await api().get(`/api/v1/support/emergency?eventId=${eventId}`).set('Authorization', `Bearer ${p.accessToken}`);
    expect(em.status).toBe(200);
    expect(em.body.helplines.length).toBe(HELPLINES.length);
    expect(em.body.emergencyContacts).toHaveLength(2);
    expect(em.body.emergencyContacts[0]).toMatchObject({ name: 'Sister', phone: '+8801711111111' });
    expect(em.body.emergencyNumber).toBe('999');
    expect(em.body.disclaimer).toMatch(/does not diagnose/);
    expect(em.body.pendingEvents.map((e: { id: string }) => e.id)).toContain(eventId);
    expect((await prisma.supportEvent.findUniqueOrThrow({ where: { id: eventId } })).shownAt).not.toBeNull();

    expect((await api().post(`/api/v1/support/events/${eventId}/ack`).set('Authorization', `Bearer ${p.accessToken}`)).status).toBe(204);
    expect((await prisma.supportEvent.findUniqueOrThrow({ where: { id: eventId } })).acknowledgedAt).not.toBeNull();
    const after = await api().get('/api/v1/support/emergency').set('Authorization', `Bearer ${p.accessToken}`);
    expect(after.body.pendingEvents).toHaveLength(0);
  });

  it('cannot acknowledge someone else’s event', async () => {
    const a = await registerPatient();
    const b = await registerPatient();
    const ev = await prisma.supportEvent.create({ data: { userId: a.user.id, trigger: 'weekly_q5', level: 'emergency' } });
    expect((await api().post(`/api/v1/support/events/${ev.id}/ack`).set('Authorization', `Bearer ${b.accessToken}`)).status).toBe(404);
  });
});

describe('PUT /me/profile', () => {
  it('updates only sign-up fields, re-derives sleep hours, and ignores nulls instead of wiping data', async () => {
    const p = await registerPatient({ bedtime: '23:00', wakeTime: '07:00' });
    const auth = { Authorization: `Bearer ${p.accessToken}` };
    const res = await api().put('/api/v1/me/profile').set(auth).send({ wakeTime: '06:00', age: null, displayName: null });
    expect(res.status).toBe(200);
    expect(res.body.profile).toMatchObject({ bedtime: '23:00', wakeTime: '06:00', usualSleepHours: 7, age: 21, displayName: 'Test Patient' });
  });
});
