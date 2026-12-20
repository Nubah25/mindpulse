import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { Prisma } from '@prisma/client';
import { prisma } from '../../src/lib/prisma';
import { encrypt } from '../../src/lib/crypto';
import { GAMES, HELPLINES, QUESTION_SETS } from '../../prisma/seed-data';
import { api, createStaff, registerPatient, resetDb } from '../helpers';

const DAY = 86_400_000;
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
  await prisma.helpline.createMany({ data: HELPLINES });
  admin = await createStaff('admin');
  reviewer = await createStaff('pharmacist_reviewer');
});
afterAll(() => prisma.$disconnect());

/** A patient who has finished sign-up + screening. */
async function onboardedPatient(over: Record<string, unknown> = {}) {
  const p = await registerPatient(over);
  const set = (await api().get('/api/v1/question-sets/baseline/active').set(as(p))).body as { id: string; questions: { id: string }[] };
  const ob = await api().post('/api/v1/me/onboarding').set(as(p)).send({ source: 'web', baseline: { setId: set.id, answers: set.questions.map((q) => ({ questionId: q.id, value: 0 })) } });
  expect(ob.status).toBe(201);
  return p;
}

const draft = (over: Record<string, unknown> = {}) => ({
  name: 'Chamomile tea', category: 'herbal', description: 'A caffeine-free herbal tea some people find calming.', minAge: 12, interactsWith: ['warfarin'], ...over,
});

describe('medicine library: two-person approval', () => {
  it('admin drafts and submits; only a reviewer approves; then patients can see it', async () => {
    const created = await api().post('/api/v1/admin/medicine-library').set(as(admin)).send(draft());
    expect(created.status).toBe(201);
    expect(created.body.status).toBe('draft');
    const id = created.body.id;

    // Roles are separated both ways.
    expect((await api().post('/api/v1/admin/medicine-library').set(as(reviewer)).send(draft({ name: 'Other' }))).status).toBe(403);
    expect((await api().post(`/api/v1/admin/medicine-library/${id}/approve`).set(as(reviewer))).status).toBe(409); // still a draft
    expect((await api().post(`/api/v1/admin/medicine-library/${id}/submit-review`).set(as(admin))).body.status).toBe('in_review');
    expect((await api().post(`/api/v1/admin/medicine-library/${id}/approve`).set(as(admin))).status).toBe(403);

    // Patients see nothing until it is approved.
    const p = await onboardedPatient();
    expect((await api().get('/api/v1/medicine/suggestions').set(as(p))).body).toEqual([]);

    const approved = await api().post(`/api/v1/admin/medicine-library/${id}/approve`).set(as(reviewer));
    expect(approved.status).toBe(200);
    expect(approved.body).toMatchObject({ status: 'approved', reviewedBy: expect.stringContaining('pharmacist_reviewer') });
    const sugg = await api().get('/api/v1/medicine/suggestions').set(as(p));
    expect(sugg.body.map((s: { name: string }) => s.name)).toEqual(['Chamomile tea']);

    // Approved items can't be edited in place; retiring hides them again.
    expect((await api().put(`/api/v1/admin/medicine-library/${id}`).set(as(admin)).send(draft({ name: 'Changed' }))).status).toBe(409);
    expect((await api().post(`/api/v1/admin/medicine-library/${id}/retire`).set(as(reviewer))).body.status).toBe('retired');
    expect((await api().get('/api/v1/medicine/suggestions').set(as(p))).body).toEqual([]);

    const log = await prisma.auditLog.findMany({ where: { entityId: id }, orderBy: { createdAt: 'asc' } });
    expect(log.map((l) => l.action)).toEqual(['medicine.create', 'medicine.submit_review', 'medicine.approve', 'medicine.retire']);
  });

  it('a reviewer can send a medicine back with a note, and the admin sees it', async () => {
    const id = (await api().post('/api/v1/admin/medicine-library').set(as(admin)).send(draft({ name: 'Valerian root' }))).body.id;
    await api().post(`/api/v1/admin/medicine-library/${id}/submit-review`).set(as(admin));
    expect((await api().post(`/api/v1/admin/medicine-library/${id}/return`).set(as(reviewer)).send({})).status).toBe(400); // note required
    const back = await api().post(`/api/v1/admin/medicine-library/${id}/return`).set(as(reviewer)).send({ note: 'Add the sedative interaction' });
    expect(back.body).toMatchObject({ status: 'draft', reviewNote: 'Add the sedative interaction' });
    const edited = await api().put(`/api/v1/admin/medicine-library/${id}`).set(as(admin)).send(draft({ name: 'Valerian root', interactsWith: ['sedatives'] }));
    expect(edited.body.interactsWith).toEqual(['sedatives']);
    expect((await api().post(`/api/v1/admin/medicine-library/${id}/submit-review`).set(as(admin))).body.reviewNote).toBeNull();
  });

  it('prescription-only medicines can never be approved for suggestions', async () => {
    const id = (await api().post('/api/v1/admin/medicine-library').set(as(admin)).send(draft({ name: 'Sertraline', isPrescriptionOnly: true }))).body.id;
    await api().post(`/api/v1/admin/medicine-library/${id}/submit-review`).set(as(admin));
    expect((await api().post(`/api/v1/admin/medicine-library/${id}/approve`).set(as(reviewer))).status).toBe(409);
  });

  it('suggestions are filtered by age and by the patient\'s own medicines', async () => {
    const approve = async (body: Record<string, unknown>) => {
      const id = (await api().post('/api/v1/admin/medicine-library').set(as(admin)).send(draft(body))).body.id;
      await api().post(`/api/v1/admin/medicine-library/${id}/submit-review`).set(as(admin));
      await api().post(`/api/v1/admin/medicine-library/${id}/approve`).set(as(reviewer));
    };
    await approve({ name: 'Magnesium glycinate', minAge: 18, interactsWith: ['levothyroxine'] });
    await approve({ name: 'Oral rehydration salts', minAge: 1, interactsWith: [] });

    const teen = await onboardedPatient({ age: 15 });
    expect((await api().get('/api/v1/medicine/suggestions').set(as(teen))).body.map((s: { name: string }) => s.name)).toEqual(['Oral rehydration salts']);
    const onThyroid = await onboardedPatient({ age: 30, medications: ['Levothyroxine 50mcg'] });
    expect((await api().get('/api/v1/medicine/suggestions').set(as(onThyroid))).body.map((s: { name: string }) => s.name)).toEqual(['Oral rehydration salts']);
  });

  it('patients cannot reach the library at all', async () => {
    const p = await onboardedPatient();
    expect((await api().get('/api/v1/admin/medicine-library').set(as(p))).status).toBe(403);
  });
});

describe('uploaded prescription files (from before scanning)', () => {
  it('staff have no prescription review any more; only the owner can open or delete an old file', async () => {
    const p = await onboardedPatient();
    const other = await onboardedPatient();
    const up = await prisma.prescriptionUpload.create({ data: { userId: (p as unknown as { user: { id: string } }).user.id, filename: 'rx.png', mimeType: 'image/png', sizeBytes: 7, data: encrypt(Buffer.from('PNGDATA').toString('base64')), reviewNote: 'Dose matches.' } });

    // The routes are gone: admins get 404; everyone else is stopped earlier by the admin-only guard on /admin (403).
    for (const who of [admin, reviewer, p]) {
      const gone = [
        await api().get('/api/v1/admin/prescription-reviews').set(as(who)),
        await api().get(`/api/v1/admin/prescription-reviews/${up.id}/file`).set(as(who)),
        await api().post(`/api/v1/admin/prescription-reviews/${up.id}`).set(as(who)).send({ note: 'x' }),
      ];
      for (const r of gone) expect(r.status).toBe(who === admin ? 404 : 403);
    }
    // No new uploads: scans replace them.
    expect((await api().post('/api/v1/medicine/uploads').set(as(p)).set('content-type', 'image/png').send(Buffer.from('PNG'))).status).toBe(404);

    const mine = await api().get('/api/v1/medicine/uploads').set(as(p)).expect(200);
    expect(mine.body).toEqual([expect.objectContaining({ id: up.id, filename: 'rx.png', reviewNote: 'Dose matches.' })]);
    const file = await api().get(`/api/v1/medicine/uploads/${up.id}/file`).set(as(p)).buffer(true).parse((res, cb) => {
      const chunks: Buffer[] = [];
      res.on('data', (c: Buffer) => chunks.push(c));
      res.on('end', () => cb(null, Buffer.concat(chunks)));
    }).expect(200);
    expect(file.headers['content-type']).toBe('image/png');
    expect(file.headers['cache-control']).toBe('private, no-store');
    expect((file.body as Buffer).toString()).toBe('PNGDATA');

    for (const who of [other, admin, reviewer]) {
      expect((await api().get(`/api/v1/medicine/uploads/${up.id}/file`).set(as(who))).status).toBe(404);
      expect((await api().delete(`/api/v1/medicine/uploads/${up.id}`).set(as(who))).status).toBe(404);
    }
    await api().delete(`/api/v1/medicine/uploads/${up.id}`).set(as(p)).expect(204);
    expect(await prisma.prescriptionUpload.count({ where: { id: up.id } })).toBe(0);
  });
});

describe('monthly assessments', () => {
  type Due = { due: boolean; phq9: { id: string; questions: { id: string }[] }; gad7: { id: string; questions: { id: string }[] } };
  const answers = (d: Due, phq: number[], gad: number[]) => ({
    source: 'web',
    phq9: { setId: d.phq9.id, answers: d.phq9.questions.map((q, i) => ({ questionId: q.id, value: phq[i] })) },
    gad7: { setId: d.gad7.id, answers: d.gad7.questions.map((q, i) => ({ questionId: q.id, value: gad[i] })) },
  });
  const ageAssessments = (userId: string, days: number) =>
    prisma.$executeRaw`UPDATE assessments SET created_at = created_at - make_interval(days => ${days}::int) WHERE user_id = ${userId}::uuid`;

  it('is due 30 days after the last one; first verdict is empty; a later rise is "worsening" with extra support', async () => {
    const p = await onboardedPatient();
    const d0 = (await api().get('/api/v1/assessments/due').set(as(p))).body as Due;
    expect(d0.due).toBe(false); // the sign-up screening was just now
    expect(d0.phq9.questions).toHaveLength(9);
    expect(d0.gad7.questions).toHaveLength(7);
    expect((await api().post('/api/v1/assessments').set(as(p)).send(answers(d0, [1, 1, 0, 0, 0, 0, 0, 0, 0], [1, 0, 0, 0, 0, 0, 0]))).status).toBe(409);

    await ageAssessments(p.user.id, 31);
    const d1 = (await api().get('/api/v1/assessments/due').set(as(p))).body as Due;
    expect(d1.due).toBe(true);
    const first = await api().post('/api/v1/assessments').set(as(p)).send(answers(d1, [1, 1, 0, 0, 0, 0, 0, 0, 0], [1, 0, 0, 0, 0, 0, 0]));
    expect(first.status).toBe(201);
    expect(first.body).toEqual({ assessment: expect.objectContaining({ kind: 'monthly', verdict: null }), supportEvent: null });
    expect(JSON.stringify(first.body)).not.toMatch(/score|phq9Score|gad7Score/);

    await ageAssessments(p.user.id, 31);
    const d2 = (await api().get('/api/v1/assessments/due').set(as(p))).body as Due;
    const second = await api().post('/api/v1/assessments').set(as(p)).send(answers(d2, [2, 2, 2, 2, 1, 1, 0, 0, 0], [2, 2, 1, 1, 0, 0, 0]));
    expect(second.body.assessment.verdict).toBe('worsening');
    expect(second.body.supportEvent).toMatchObject({ level: 'extra_support' });

    const list = await api().get('/api/v1/assessments').set(as(p));
    expect(list.body.map((a: { kind: string; verdict: string | null }) => [a.kind, a.verdict])).toEqual([['monthly', 'worsening'], ['monthly', null], ['baseline', null]]);
  });

  it('a self-harm answer above 0 opens Emergency Support', async () => {
    const p = await onboardedPatient();
    await ageAssessments(p.user.id, 31);
    const d = (await api().get('/api/v1/assessments/due').set(as(p))).body as Due;
    const res = await api().post('/api/v1/assessments').set(as(p)).send(answers(d, [0, 0, 0, 0, 0, 0, 0, 0, 1], [0, 0, 0, 0, 0, 0, 0]));
    expect(res.body.supportEvent).toMatchObject({ level: 'emergency', trigger: 'phq9_item9' });
  });

  it('needs all 16 answers on the current sets', async () => {
    const p = await onboardedPatient();
    await ageAssessments(p.user.id, 31);
    const d = (await api().get('/api/v1/assessments/due').set(as(p))).body as Due;
    const partial = answers(d, [0, 0, 0, 0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0, 0]);
    partial.gad7.answers.pop();
    expect((await api().post('/api/v1/assessments').set(as(p)).send(partial)).status).toBe(400);
  });
});

describe('progress report', () => {
  it('summarises the period in soft labels and counts — never scores — and exports a PDF', async () => {
    const p = await onboardedPatient({ fullName: 'Nadia Karim', bedtime: '23:00', wakeTime: '07:00' });
    // A daily check-in from before Weekly Progress: kept as legacy history, and still in the report.
    const dailySet = await prisma.questionSet.findFirstOrThrow({ where: { type: 'daily' }, include: { questions: true } });
    const v: Record<string, unknown> = { sleep_hours: 7, mood: 4, meals: 'yes', activity: 'some', contact: true };
    await prisma.checkin.create({
      data: {
        userId: p.user.id, setId: dailySet.id, kind: 'daily', legacy: true, source: 'mobile', totalScore: 80,
        answers: { create: dailySet.questions.map((q) => ({ questionId: q.id, value: v[q.key] as never })) },
      },
    });
    expect((await api().get('/api/v1/checkins/next?kind=daily').set(as(p))).status).toBe(410);
    await api().post('/api/v1/journal/text').set(as(p)).send({ text: 'A calm and good day, I feel lighter.' });

    let r = await api().get('/api/v1/reports/summary?period=week').set(as(p));
    expect(r.status).toBe(200);
    expect(r.body.weeklyProgress).toEqual({ latest: null, weeksAnswered: 0, weeks: [] });

    // Two Weekly Progress weeks: latest band and trend, and the 12-week list.
    const wpSet = await prisma.questionSet.findFirstOrThrow({ where: { type: 'weekly_progress', isActive: true } });
    for (const [daysAgo, total, band, trend] of [[9, 8, 'moderate', null], [2, 4, 'low', 'improving']] as const) {
      await prisma.checkin.create({
        data: { userId: p.user.id, setId: wpSet.id, kind: 'weekly_progress', source: 'web', scoringKey: 'wp-v1', totalScore: total, band, trend, submittedAt: new Date(Date.now() - daysAgo * 86_400_000) },
      });
    }
    r = await api().get('/api/v1/reports/summary?period=week').set(as(p));
    expect(r.body).toMatchObject({
      period: 'week', name: 'Nadia Karim',
      weeklyProgress: { latest: { band: 'low', trend: 'improving' }, weeksAnswered: 2, weeks: [{ total: 8, band: 'moderate' }, { total: 4, band: 'low' }] },
      // The old daily check-in is still there, as history.
      earlier: { daily: 1, weekly: 0, mood: 'good', sleepHours: 7 },
      journal: { entries: 1, calm: 1 }, monthlyCheck: { lastVerdict: null },
    });
    expect(r.body).not.toHaveProperty('routine');
    expect(r.body).not.toHaveProperty('checkins');
    expect(JSON.stringify(r.body)).not.toMatch(/phq|gad|score|depress/i);
    // The month view shows the same 12 weeks.
    expect((await api().get('/api/v1/reports/monthly').set(as(p))).body.weeklyProgress.weeksAnswered).toBe(2);

    const pdf = await api().get('/api/v1/reports/export.pdf?period=month').set(as(p)).buffer(true).parse((res, cb) => {
      const chunks: Buffer[] = [];
      res.on('data', (c: Buffer) => chunks.push(c));
      res.on('end', () => cb(null, Buffer.concat(chunks)));
    });
    expect(pdf.status).toBe(200);
    expect(pdf.headers['content-type']).toBe('application/pdf');
    expect((pdf.body as Buffer).subarray(0, 5).toString()).toBe('%PDF-');
  });

  it('is patient-only', async () => {
    expect((await api().get('/api/v1/reports/summary').set(as(admin))).status).toBe(403);
  });
});
