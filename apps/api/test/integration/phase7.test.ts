import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import crypto from 'crypto';
import type { Prisma } from '@prisma/client';
import { prisma } from '../../src/lib/prisma';
import { notifyUser, sentPushes, setPushFetch } from '../../src/lib/push';
import { dueToday, runCheckinNudges, runDueNudges, runMedicineReminders } from '../../src/jobs/reminders';
import { localParts } from '../../src/lib/time';
import { QUESTION_SETS } from '../../prisma/seed-data';
import { api, registerPatient, resetDb } from '../helpers';

const as = (t: { accessToken: string }) => ({ Authorization: `Bearer ${t.accessToken}` });
const HOUR = 3_600_000;
/** A UTC instant whose Asia/Dhaka (UTC+6) wall clock is `hh:mm` on the given local date. */
const dhaka = (day: string, hhmm: string) => new Date(new Date(`${day}T${hhmm}:00.000Z`).getTime() - 6 * HOUR);
const pushesFor = (userId: string) => sentPushes.filter((p) => p.userId === userId);

beforeAll(async () => {
  await resetDb();
  for (const s of QUESTION_SETS.filter((q) => q.type === 'daily')) {
    await prisma.questionSet.create({
      data: { type: s.type, version: 1, isActive: true, questions: { create: s.questions.map((q, i) => ({ order: i + 1, key: q.key, text: q.text, answerType: q.answerType, options: (q.options ?? undefined) as Prisma.InputJsonValue | undefined })) } },
    });
  }
});
afterAll(() => prisma.$disconnect());

async function patient(onboardedDaysAgo = 3) {
  const p = await registerPatient();
  await prisma.patientProfile.update({ where: { userId: p.user.id }, data: { onboardedAt: new Date(Date.now() - onboardedDaysAgo * 24 * HOUR), timezone: 'Asia/Dhaka' } });
  return p;
}

describe('medicine reminders job', () => {
  it('pushes a dose once when it is due, with Taken/Skipped data; after 2 hours it is missed', async () => {
    const p = await patient();
    const now = new Date();
    const local = localParts('Asia/Dhaka', new Date(now.getTime() - 10 * 60_000));
    // A dose 10 minutes ago, local time — unless that crosses midnight, then use one at 00:00.
    const time = `${String(local.hour).padStart(2, '0')}:${String(local.minute).padStart(2, '0')}`;
    const created = await api().post('/api/v1/medicine/prescriptions').set(as(p)).send({ name: 'Sertraline', doseText: '50 mg', times: [local.date === localParts('Asia/Dhaka', now).date ? time : '00:00'] });
    expect(created.status).toBe(201);

    await runMedicineReminders(now);
    const mine = pushesFor(p.user.id);
    expect(mine).toHaveLength(1);
    expect(mine[0].msg).toMatchObject({ title: 'Time for Sertraline', data: { type: 'medicine_reminder', actions: 'taken,skipped' } });
    const reminderId = mine[0].msg.data!.reminderId;
    expect((await prisma.medicineReminder.findUniqueOrThrow({ where: { id: reminderId } })).pushedAt).not.toBeNull();

    await runMedicineReminders(now); // never twice
    expect(pushesFor(p.user.id)).toHaveLength(1);

    await runMedicineReminders(new Date(now.getTime() + 3 * HOUR));
    expect((await prisma.medicineReminder.findUniqueOrThrow({ where: { id: reminderId } })).status).toBe('missed');
    // A late "taken" is still accepted (the person may simply have forgotten to tap).
    const late = await api().post(`/api/v1/medicine/reminders/${reminderId}`).set(as(p)).send({ status: 'taken', source: 'mobile' });
    expect(late.body.status).toBe('taken');
  });
});

describe('check-in and due nudges', () => {
  it('20:00 local nudge only for people who have not checked in today', async () => {
    const a = await patient();
    const b = await patient();
    const today = localParts('Asia/Dhaka').date;
    const set = await prisma.questionSet.findFirstOrThrow({ where: { type: 'daily', isActive: true } });
    await prisma.checkin.create({ data: { userId: b.user.id, setId: set.id, kind: 'daily', source: 'web', submittedAt: dhaka(today, '09:00'), totalScore: 70 } });

    expect(await runCheckinNudges(dhaka(today, '19:50'))).toBe(0); // not the window
    await runCheckinNudges(dhaka(today, '20:05'));
    expect(pushesFor(a.user.id).map((x) => x.msg.data?.kind)).toEqual(['daily']);
    expect(pushesFor(b.user.id)).toHaveLength(0);
  });

  it('weekly check is announced on the day it becomes due (10:00 local), not every day', async () => {
    const p = await patient(7); // onboarded exactly a week ago → weekly due today
    const today = localParts('Asia/Dhaka').date;
    await runDueNudges(dhaka(today, '10:03'));
    expect(pushesFor(p.user.id).map((x) => x.msg.title)).toContain('Your weekly check-in is ready');
    const q = await patient(9); // due two days ago → quiet today
    await runDueNudges(dhaka(today, '10:03'));
    expect(pushesFor(q.user.id)).toHaveLength(0);
  });

  it('dueToday: the due date, then every 7 days while still open', () => {
    expect(dueToday('2026-12-01', '2026-12-01')).toBe(true);
    expect(dueToday('2026-12-01', '2026-12-03')).toBe(false);
    expect(dueToday('2026-12-01', '2026-12-08')).toBe(true);
    expect(dueToday('2026-12-09', '2026-12-08')).toBe(false);
  });
});

describe('FCM HTTP v1 sender', () => {
  it('signs a service-account JWT, sends to each device, and drops tokens FCM says are gone', async () => {
    const p = await patient();
    const reg = await api().post('/api/v1/devices').set(as(p)).send({ platform: 'android', fcmToken: `good-${Date.now()}` });
    expect(reg.status).toBe(201);
    await api().post('/api/v1/devices').set(as(p)).send({ platform: 'android', fcmToken: `gone-${Date.now()}` });

    const { privateKey } = crypto.generateKeyPairSync('rsa', { modulusLength: 2048, privateKeyEncoding: { type: 'pkcs8', format: 'pem' }, publicKeyEncoding: { type: 'spki', format: 'pem' } });
    const env = { FCM_PROJECT_ID: 'demo-project', FCM_CLIENT_EMAIL: 'push@demo-project.iam.gserviceaccount.com', FCM_PRIVATE_KEY: privateKey.replace(/\n/g, '\\n') };
    Object.assign(process.env, env);
    const calls: { url: string; body: string }[] = [];
    setPushFetch((async (url: string, init?: RequestInit) => {
      calls.push({ url: String(url), body: String(init?.body ?? '') });
      if (String(url).includes('oauth2')) return new Response(JSON.stringify({ access_token: 'ya29.test', expires_in: 3600 }), { status: 200 });
      const token = JSON.parse(String(init!.body)).message.token as string;
      return token.startsWith('gone-') ? new Response('{"error":{"status":"NOT_FOUND","details":[{"errorCode":"UNREGISTERED"}]}}', { status: 404 }) : new Response('{}', { status: 200 });
    }) as typeof fetch);
    try {
      const ok = await notifyUser(p.user.id, { title: 'Time for X', body: 'Tap Taken or Skipped.', data: { type: 'medicine_reminder', reminderId: 'r1' } });
      expect(ok).toBe(1);
      const auth = new URLSearchParams(calls[0].body);
      expect(auth.get('grant_type')).toBe('urn:ietf:params:oauth:grant-type:jwt-bearer');
      expect(auth.get('assertion')!.split('.')).toHaveLength(3);
      const sends = calls.filter((c) => c.url.includes('/v1/projects/demo-project/messages:send'));
      expect(sends).toHaveLength(2);
      expect(JSON.parse(sends[0].body).message).toMatchObject({ notification: { title: 'Time for X' }, data: { type: 'medicine_reminder' }, android: { notification: { channel_id: 'medicine' } } });
      const left = await prisma.device.findMany({ where: { userId: p.user.id } });
      expect(left.map((d) => d.fcmToken.split('-')[0])).toEqual(['good']);
    } finally {
      for (const k of Object.keys(env)) delete process.env[k];
      setPushFetch((...a) => fetch(...a));
    }
  });
});
