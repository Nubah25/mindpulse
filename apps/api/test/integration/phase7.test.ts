import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import crypto from 'crypto';
import type { Prisma } from '@prisma/client';
import { prisma } from '../../src/lib/prisma';
import { notifyUser, sentPushes, setPushFetch } from '../../src/lib/push';
import { dueToday, runDueNudges, runMedicineReminders, runWeeklyProgressReminders } from '../../src/jobs/reminders';
import { addDays, localParts, weekdayOf } from '../../src/lib/time';
import { QUESTION_SETS } from '../../prisma/seed-data';
import { api, registerPatient, resetDb } from '../helpers';

const as = (t: { accessToken: string }) => ({ Authorization: `Bearer ${t.accessToken}` });
const HOUR = 3_600_000;
/** A UTC instant whose Asia/Dhaka (UTC+6) wall clock is `hh:mm` on the given local date. */
const dhaka = (day: string, hhmm: string) => new Date(new Date(`${day}T${hhmm}:00.000Z`).getTime() - 6 * HOUR);
const pushesFor = (userId: string) => sentPushes.filter((p) => p.userId === userId);

beforeAll(async () => {
  await resetDb();
  for (const s of QUESTION_SETS.filter((q) => q.type === 'weekly_progress')) {
    await prisma.questionSet.create({
      data: { type: s.type, version: 1, isActive: true, scoringKey: 'wp-v1', questions: { create: s.questions.map((q, i) => ({ order: i + 1, key: q.key, text: q.text, answerType: q.answerType, options: (q.options ?? undefined) as Prisma.InputJsonValue | undefined })) } },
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

describe('Weekly Progress reminders and the monthly notice', () => {
  it('no daily check-in reminder fires for anyone any more', async () => {
    const a = await patient(1); // onboarded yesterday: not due for Weekly Progress yet
    const today = localParts('Asia/Dhaka').date;
    for (const t of ['10:03', '20:05', '20:20']) {
      await runWeeklyProgressReminders(dhaka(today, t));
      await runDueNudges(dhaka(today, t));
    }
    expect(pushesFor(a.user.id)).toEqual([]);
    expect(sentPushes.filter((x) => x.msg.data?.kind === 'daily')).toEqual([]);
  });

  it('one reminder at the chosen day and time, one nudge 24 h later, never more — and none if push is off or it is done', async () => {
    const today = localParts('Asia/Dhaka').date;
    const yesterday = new Date(Date.parse(`${today}T00:00:00Z`) - 86_400_000).toISOString().slice(0, 10);
    const p = await patient(10); // due since 3 days ago
    await prisma.patientProfile.update({ where: { userId: p.user.id }, data: { weeklyReminderDay: weekdayOf(yesterday), weeklyReminderTime: '20:00' } });

    await runWeeklyProgressReminders(dhaka(yesterday, '19:50'));
    expect(pushesFor(p.user.id)).toHaveLength(0); // not yet
    await runWeeklyProgressReminders(dhaka(yesterday, '20:05'));
    await runWeeklyProgressReminders(dhaka(yesterday, '20:20')); // a second run never sends again
    expect(pushesFor(p.user.id).map((x) => [x.msg.title, x.msg.body, x.msg.data?.type])).toEqual([
      ['Your Weekly Progress', '5 quick questions about your week — under a minute.', 'weekly_progress'],
    ]);
    await runWeeklyProgressReminders(dhaka(today, '19:00')); // under 24 h
    expect(pushesFor(p.user.id)).toHaveLength(1);
    await runWeeklyProgressReminders(dhaka(today, '20:10'));
    await runWeeklyProgressReminders(dhaka(today, '21:00'));
    expect(pushesFor(p.user.id).map((x) => x.msg.body)).toEqual([
      '5 quick questions about your week — under a minute.',
      "Whenever you're ready — your Weekly Progress is waiting.",
    ]);
    // Two a week at most: nothing more while it's still open.
    await runWeeklyProgressReminders(addDays(dhaka(today, '20:10'), 2));
    expect(pushesFor(p.user.id)).toHaveLength(2);

    // Push turned off: nothing (the in-app card still shows).
    const off = await patient(10);
    await prisma.patientProfile.update({ where: { userId: off.user.id }, data: { weeklyReminderDay: weekdayOf(yesterday), weeklyPushEnabled: false } });
    await runWeeklyProgressReminders(dhaka(yesterday, '20:05'));
    expect(pushesFor(off.user.id)).toHaveLength(0);

    // Done this week: not due, so no reminder.
    const done = await patient(10);
    await prisma.patientProfile.update({ where: { userId: done.user.id }, data: { weeklyReminderDay: weekdayOf(yesterday) } });
    const wp = await prisma.questionSet.findFirstOrThrow({ where: { type: 'weekly_progress' } });
    await prisma.checkin.create({ data: { userId: done.user.id, setId: wp.id, kind: 'weekly_progress', source: 'web', submittedAt: dhaka(yesterday, '09:00'), totalScore: 3, band: 'low', scoringKey: 'wp-v1' } });
    await runWeeklyProgressReminders(dhaka(yesterday, '20:05'));
    expect(pushesFor(done.user.id)).toHaveLength(0);
  });

  it('new user end to end: sign-up → no reminder before day 7 → first reminder → answer → result → quiet again', async () => {
    const p = await patient(8); // onboarded 8 days ago → due since yesterday (same time of day)
    const dayOf = (daysAgo: number) => localParts('Asia/Dhaka', new Date(Date.now() - daysAgo * 24 * HOUR)).date;
    const remindAt = async (day: string) => {
      await prisma.patientProfile.update({ where: { userId: p.user.id }, data: { weeklyReminderDay: weekdayOf(day), weeklyReminderTime: '20:00', lastReminderSentAt: null, nudgeSentAt: null } });
      await runWeeklyProgressReminders(dhaka(day, '20:05'));
    };
    // Day 6 after sign-up (two days ago): not due yet, so the reminder slot passes silently.
    await remindAt(dayOf(2));
    expect(pushesFor(p.user.id)).toHaveLength(0);

    // Day 7+: the first reminder, which deep-links to the questions.
    await remindAt(dayOf(0));
    const reminders = pushesFor(p.user.id);
    expect(reminders).toHaveLength(1);
    expect(reminders[0].msg.data?.type).toBe('weekly_progress');

    // Answer → result.
    const status = await api().get('/api/v1/weekly-progress/status').set(as(p));
    expect(status.body.due).toBe(true);
    const q = await api().get('/api/v1/weekly-progress/questions').set(as(p));
    const res = await api().post('/api/v1/weekly-progress').set(as(p)).send({
      setId: q.body.setId, source: 'mobile', answers: { wp_overall: 1, wp_sleep: 1, wp_interest: 0, wp_energy: 1, wp_mood: 0 },
    });
    expect(res.status).toBe(201);
    expect(res.body.record).toMatchObject({ total: 3, band: 'low', trend: 'first_week' });
    expect(res.body.nextStep).toBe('encourage');
    expect(res.body.disclaimer.en).toMatch(/isn't a diagnosis/);
    expect(JSON.stringify(res.body)).not.toMatch(/depress/i);

    // Done: not due, no further reminder or nudge this week; it shows in the history.
    expect((await api().get('/api/v1/weekly-progress/status').set(as(p))).body.due).toBe(false);
    await runWeeklyProgressReminders(addDays(new Date(), 1));
    expect(pushesFor(p.user.id)).toHaveLength(1);
    const slots = (await api().get('/api/v1/weekly-progress/history').set(as(p))).body.weeks as { record: { total: number } | null }[];
    expect(slots).toHaveLength(12); // the 12-week chart, with gaps as null
    expect(slots.filter((w) => w.record).map((w) => w.record!.total)).toEqual([3]);
  });

  it('the nudge waits out quiet hours (22:00–08:00)', async () => {
    const today = localParts('Asia/Dhaka').date;
    const yesterday = new Date(Date.parse(`${today}T00:00:00Z`) - 86_400_000).toISOString().slice(0, 10);
    const p = await patient(10);
    await prisma.patientProfile.update({ where: { userId: p.user.id }, data: { weeklyReminderDay: weekdayOf(yesterday), weeklyReminderTime: '22:30' } });
    await runWeeklyProgressReminders(dhaka(yesterday, '22:35'));
    expect(pushesFor(p.user.id)).toHaveLength(1);
    await runWeeklyProgressReminders(dhaka(today, '22:40')); // 24 h later, but quiet hours
    expect(pushesFor(p.user.id)).toHaveLength(1);
    await runWeeklyProgressReminders(addDays(dhaka(today, '08:05'), 1)); // next morning
    expect(pushesFor(p.user.id)).toHaveLength(2);
  });

  it('the monthly check is still announced on the day it becomes due (10:00 local)', async () => {
    const p = await patient(30);
    const today = localParts('Asia/Dhaka').date;
    await runDueNudges(dhaka(today, '10:03'));
    expect(pushesFor(p.user.id).map((x) => x.msg.title)).toEqual(['Your monthly check is ready']);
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
