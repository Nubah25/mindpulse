import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';
import type { Prisma } from '@prisma/client';
import { prisma } from '../../src/lib/prisma';
import { sentPushes } from '../../src/lib/push';
import { HELPLINES, QUESTION_SETS } from '../../prisma/seed-data';
import { api, createStaff, registerPatient, resetDb } from '../helpers';

let baseline: { id: string; questions: { id: string; key: string }[] };

beforeAll(async () => {
  await resetDb();
  for (const s of QUESTION_SETS) {
    await prisma.questionSet.create({
      data: {
        type: s.type, version: 1, isActive: true,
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

async function fetchBaseline(token: string) {
  const res = await api().get('/api/v1/question-sets/baseline/active').set('Authorization', `Bearer ${token}`);
  expect(res.status).toBe(200);
  baseline = res.body;
  return baseline;
}

/** phq: 9 values, gad: 7 values, in question order. */
function payload(set: typeof baseline, phq: number[], gad: number[]) {
  const phqQs = set.questions.filter((q) => q.key.startsWith('phq9_'));
  const gadQs = set.questions.filter((q) => q.key.startsWith('gad7_'));
  return {
    source: 'web',
    about: {
      age: 21, occupation: 'student', usualSleepHours: 7.5, supportPersonNote: 'My sister',
      priorDiagnosis: 'prefer_not', allergies: ['fish'], currentMedicines: [{ name: 'Vitamin D' }],
    },
    baseline: {
      setId: set.id,
      answers: [...phqQs.map((q, i) => ({ questionId: q.id, value: phq[i] })), ...gadQs.map((q, i) => ({ questionId: q.id, value: gad[i] }))],
    },
    personalize: {
      helpGoals: ['stress', 'sleep'], preferredGames: ['breathsync'], reminderTime: '21:00',
      emergencyContact: { name: 'Sister', phone: '+8801711111111', relation: 'sibling' },
    },
    consent: { acceptedDisclaimer: true, storeVoiceAudio: false, shareWithCounselor: false, analyticsOptIn: true },
  };
}

const MILD_PHQ = [1, 1, 1, 1, 1, 0, 0, 0, 0];
const MILD_GAD = [1, 1, 1, 0, 0, 0, 0];

describe('GET /question-sets/:type/active', () => {
  it('returns the 16 baseline questions in order with PHQ-9 item 9 marked as safety', async () => {
    const p = await registerPatient();
    const set = await fetchBaseline(p.accessToken);
    expect(set.questions).toHaveLength(16);
    expect(set.questions[8]).toMatchObject({ key: 'phq9_9', isSafetyItem: true });
  });
  it('returns the daily set exactly as specified', async () => {
    const p = await registerPatient();
    const res = await api().get('/api/v1/question-sets/daily/active').set('Authorization', `Bearer ${p.accessToken}`);
    expect(res.body.questions.map((q: { key: string }) => q.key)).toEqual(['sleep_hours', 'mood', 'meals', 'activity', 'contact']);
  });
});

describe('POST /me/onboarding', () => {
  it('saves all three sections in one go and creates the baseline assessment', async () => {
    const p = await registerPatient();
    const set = await fetchBaseline(p.accessToken);
    const res = await api().post('/api/v1/me/onboarding').set('Authorization', `Bearer ${p.accessToken}`).send(payload(set, MILD_PHQ, MILD_GAD));
    expect(res.status).toBe(201);
    expect(res.body.supportEvent).toBeNull();
    expect(res.body.me.onboarded).toBe(true);
    expect(res.body.me.profile).toMatchObject({ age: 21, helpGoals: ['stress', 'sleep'], reminderTime: '21:00', consentAnalytics: true, consentStoreVoice: false });
    expect(res.body.me.allergies.map((a: { name: string }) => a.name)).toEqual(['fish']);
    expect(res.body.me.emergencyContacts).toHaveLength(1);
    // Patients never get raw scores back.
    expect(JSON.stringify(res.body.assessment)).not.toMatch(/phq9|gad7|score/i);

    const a = await prisma.assessment.findFirstOrThrow({ where: { userId: p.user.id }, include: { answers: true } });
    expect(a).toMatchObject({ kind: 'baseline', phq9Score: 5, gad7Score: 3, phq9Item9: 0, severityBand: 'mild/minimal', source: 'web' });
    expect(a.answers).toHaveLength(16);

    const login = await api().post('/api/v1/auth/login').send({ email: p.email, password: 'Passw0rd!x' });
    expect(login.body.user.onboarded).toBe(true);
  });

  it('cannot be submitted twice', async () => {
    const p = await registerPatient();
    const set = await fetchBaseline(p.accessToken);
    const body = payload(set, MILD_PHQ, MILD_GAD);
    expect((await api().post('/api/v1/me/onboarding').set('Authorization', `Bearer ${p.accessToken}`).send(body)).status).toBe(201);
    const again = await api().post('/api/v1/me/onboarding').set('Authorization', `Bearer ${p.accessToken}`).send(body);
    expect(again.status).toBe(409);
    expect(await prisma.assessment.count({ where: { userId: p.user.id } })).toBe(1);
  });

  it('PHQ-9 item 9 > 0 opens Emergency Support straight away (server-side)', async () => {
    const p = await registerPatient();
    const set = await fetchBaseline(p.accessToken);
    const before = sentPushes.length;
    const res = await api()
      .post('/api/v1/me/onboarding').set('Authorization', `Bearer ${p.accessToken}`)
      .send(payload(set, [0, 0, 0, 0, 0, 0, 0, 0, 1], MILD_GAD));
    expect(res.status).toBe(201);
    expect(res.body.supportEvent).toMatchObject({ level: 'emergency', trigger: 'phq9_item9' });
    // The backup push is sent after the response (it must never delay it), so wait for it.
    await vi.waitFor(() => expect(sentPushes.length).toBe(before + 1));
    expect(await prisma.supportEvent.count({ where: { userId: p.user.id, level: 'emergency' } })).toBe(1);
  });

  it('PHQ-9 total ≥ 20 (severe) opens Emergency Support', async () => {
    const p = await registerPatient();
    const set = await fetchBaseline(p.accessToken);
    const res = await api()
      .post('/api/v1/me/onboarding').set('Authorization', `Bearer ${p.accessToken}`)
      .send(payload(set, [3, 3, 3, 3, 3, 3, 2, 0, 0], MILD_GAD));
    expect(res.body.supportEvent).toMatchObject({ level: 'emergency', trigger: 'severe_baseline' });
  });

  it('requires the disclaimer, every answer, and the current question set', async () => {
    const p = await registerPatient();
    const set = await fetchBaseline(p.accessToken);
    const auth = { Authorization: `Bearer ${p.accessToken}` };

    const noDisclaimer = payload(set, MILD_PHQ, MILD_GAD);
    (noDisclaimer.consent as { acceptedDisclaimer: boolean }).acceptedDisclaimer = false;
    expect((await api().post('/api/v1/me/onboarding').set(auth).send(noDisclaimer)).status).toBe(400);

    const partial = payload(set, MILD_PHQ, MILD_GAD);
    partial.baseline.answers.pop();
    expect((await api().post('/api/v1/me/onboarding').set(auth).send(partial)).status).toBe(400);

    const outOfRange = payload(set, [4, 0, 0, 0, 0, 0, 0, 0, 0], MILD_GAD);
    expect((await api().post('/api/v1/me/onboarding').set(auth).send(outOfRange)).status).toBe(400);

    const stale = payload(set, MILD_PHQ, MILD_GAD);
    stale.baseline.setId = '00000000-0000-4000-8000-000000000000';
    expect((await api().post('/api/v1/me/onboarding').set(auth).send(stale)).status).toBe(409);

    expect(await prisma.assessment.count({ where: { userId: p.user.id } })).toBe(0);
  });

  it('is patient-only', async () => {
    const admin = await createStaff('admin');
    const set = await fetchBaseline(admin.accessToken);
    const res = await api().post('/api/v1/me/onboarding').set('Authorization', `Bearer ${admin.accessToken}`).send(payload(set, MILD_PHQ, MILD_GAD));
    expect(res.status).toBe(403);
  });
});

describe('Emergency Support', () => {
  it('lists helplines + trusted contact, logs opening and acknowledging', async () => {
    const p = await registerPatient();
    const set = await fetchBaseline(p.accessToken);
    const ob = await api()
      .post('/api/v1/me/onboarding').set('Authorization', `Bearer ${p.accessToken}`)
      .send(payload(set, [0, 0, 0, 0, 0, 0, 0, 0, 2], MILD_GAD));
    const eventId = ob.body.supportEvent.id;

    const em = await api().get(`/api/v1/support/emergency?eventId=${eventId}`).set('Authorization', `Bearer ${p.accessToken}`);
    expect(em.status).toBe(200);
    expect(em.body.helplines.length).toBe(HELPLINES.length);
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

describe('generated Dart client payloads (unset fields serialised as null)', () => {
  it('onboarding accepts a body with nulls for optional fields', async () => {
    const p = await registerPatient();
    const set = await fetchBaseline(p.accessToken);
    const body = payload(set, MILD_PHQ, MILD_GAD) as Record<string, any>;
    body.source = 'mobile';
    Object.assign(body.about, { displayName: null, supportPersonNote: null });
    body.about.currentMedicines = [{ name: 'Vitamin D', notes: null }];
    Object.assign(body.personalize, { timezone: null, country: null, language: null });
    body.personalize.emergencyContact.relation = null;
    Object.assign(body.consent, { storeVoiceAudio: null });
    const res = await api().post('/api/v1/me/onboarding').set('Authorization', `Bearer ${p.accessToken}`).send(body);
    expect(res.status).toBe(201);
    expect(res.body.me.profile).toMatchObject({ displayName: 'Test', timezone: 'Asia/Dhaka', country: 'BD', consentStoreVoice: false });
  });

  it('profile update ignores nulls instead of wiping data; "" clears the support note', async () => {
    const p = await registerPatient();
    const auth = { Authorization: `Bearer ${p.accessToken}` };
    await api().put('/api/v1/me/profile').set(auth).send({ helpGoals: ['sleep'], supportPersonNote: 'Mum', age: 30 });
    const res = await api().put('/api/v1/me/profile').set(auth).send({ consentAnalytics: true, age: null, displayName: null, supportPersonNote: null });
    expect(res.status).toBe(200);
    expect(res.body.profile).toMatchObject({ consentAnalytics: true, age: 30, helpGoals: ['sleep'], supportPersonNote: 'Mum', displayName: 'Test' });
    const cleared = await api().put('/api/v1/me/profile').set(auth).send({ supportPersonNote: '' });
    expect(cleared.body.profile.supportPersonNote).toBeNull();
  });
});
