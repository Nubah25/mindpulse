/** Reminders from schedules (phase 4): generation, the phone's dose list, prompts, edits, status, the daily job. */
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { prisma } from '../../src/lib/prisma';
import { env } from '../../src/lib/env';
import { sentPushes } from '../../src/lib/push';
import { runMedicineReminders } from '../../src/jobs/reminders';
import { addDays, dateOnly, localParts, ymd } from '../../src/lib/time';
import { api, registerPatient, resetDb } from '../helpers';

type Tok = { accessToken: string; user: { id: string } };
const as = (t: { accessToken: string }) => ({ Authorization: `Bearer ${t.accessToken}` });
const TZ = 'Asia/Dhaka';
const today = () => localParts(TZ).date;
/** A local date n days from today (Dhaka). */
const day = (n: number) => ymd(addDays(dateOnly(today()), n));
const hhmm = (at: Date) => {
  const l = localParts(TZ, at);
  return `${l.date} ${String(l.hour).padStart(2, '0')}:${String(l.minute).padStart(2, '0')}`;
};
/** A medicine's reminders as "date time status", in time order. */
const reminders = async (prescriptionId: string) =>
  (await prisma.medicineReminder.findMany({ where: { prescriptionId }, orderBy: { scheduledFor: 'asc' } })).map((r) => `${hhmm(r.scheduledFor)} ${r.status}`);

async function patient() {
  const p = (await registerPatient()) as Tok;
  await prisma.patientProfile.update({ where: { userId: p.user.id }, data: { timezone: TZ, wakeTime: null, bedtime: null } });
  return p;
}
const add = (p: Tok, body: Record<string, unknown>) => api().post('/api/v1/medicine/prescriptions').set(as(p)).send(body);

beforeAll(() => resetDb());
afterAll(() => prisma.$disconnect());

describe('a medicine with a schedule (the same form as a checked scan)', () => {
  it('before food, ½ in the morning and 1 at night for 10 days: reminders at 07:30 and 20:30, nothing after the end', async () => {
    const p = await patient();
    const res = await add(p, {
      name: 'Tab. Calm', strengthText: '10 mg', form: 'tablet', startDate: day(1),
      phases: [{ slots: { morning: '½', night: '1' }, meal: 'before', duration: { n: 10, unit: 'day' } }],
    }).expect(201);
    expect(res.body).toMatchObject({ source: 'manual', status: 'active', startDate: day(1), endDate: day(10), strengthText: '10 mg', form: 'tablet', times: [] });
    expect(res.body.phases[0]).toMatchObject({ slots: { morning: '½', night: '1' }, meal: 'before' });

    const r = await reminders(res.body.id);
    expect(r).toHaveLength(20);
    expect(r[0]).toBe(`${day(1)} 07:30 pending`);
    expect(r[1]).toBe(`${day(1)} 20:30 pending`);
    expect(r.at(-1)).toBe(`${day(10)} 20:30 pending`);
  });

  it('the dose must be copied from the prescription: a slot with no dose and no dose text is refused; so is no schedule at all', async () => {
    const p = await patient();
    const r1 = await add(p, { name: 'Tab. X', phases: [{ slots: { night: '' } }] }).expect(400);
    expect(JSON.stringify(r1.body)).toContain('doseText');
    await add(p, { name: 'Tab. X', doseText: '1 tablet', phases: [{ slots: { night: '' } }] }).expect(201);
    await add(p, { name: 'Tab. Y', doseText: '1' }).expect(400);
    await add(p, { name: 'Tab. Y', doseText: '1', times: [] }).expect(400);
  });

  it('the older apps still work: times in, times out; a medicine with an end gives them no times (they would repeat it forever)', async () => {
    const p = await patient();
    const old = await add(p, { name: 'Sertraline', doseText: '50 mg', times: ['20:00', '08:00'] }).expect(201);
    expect(old.body).toMatchObject({ times: ['08:00', '20:00'], endDate: null, status: 'active' });
    const course = await add(p, { name: 'Amox', doseText: '1', phases: [{ times: ['09:00'], duration: { n: 5, unit: 'day' } }] }).expect(201);
    expect(course.body.times).toEqual([]);
  });

  it("today's doses show each slot's own dose as written, with its meal", async () => {
    const p = await patient();
    await add(p, { name: 'Tab. Half', doseText: '', startDate: today(), phases: [{ slots: { morning: '½', night: '1' }, meal: 'after' }] }).expect(201);
    const { body } = await api().get('/api/v1/medicine/today').set(as(p)).expect(200);
    expect(body.doses.map((d: { time: string; doseText: string; meal: string }) => `${d.time} ${d.doseText} ${d.meal}`)).toEqual(['08:15 ½ after', '21:15 1 after']);
  });
});

describe("the phone's dose list", () => {
  it('doses at the same minute come together; the day before the end brings “Last day … tomorrow”', async () => {
    const p = await patient();
    const a = (await add(p, { name: 'Tab. A', doseText: '1', startDate: day(1), phases: [{ slots: { night: '' }, duration: { n: 5, unit: 'day' } }] })).body;
    const b = (await add(p, { name: 'Tab. B', doseText: '2 tsf', startDate: day(1), phases: [{ slots: { night: '' } }] })).body;
    const { body } = await api().get('/api/v1/medicine/schedule?days=7').set(as(p)).expect(200);
    expect(body).toMatchObject({ timezone: TZ, from: today(), to: day(6) });
    expect(body.doseTimes[0]).toMatchObject({ date: day(1), time: '21:00' });
    expect(body.doseTimes[0].doses.map((d: { name: string; doseText: string }) => `${d.name} ${d.doseText}`)).toEqual(['Tab. A 1', 'Tab. B 2 tsf']);
    expect(body.doseTimes.filter((g: { doses: unknown[] }) => g.doses.length === 2)).toHaveLength(5); // A ends after 5 days
    expect(body.doseTimes).toHaveLength(6);
    expect(body.prompts).toEqual([expect.objectContaining({ kind: 'last_day_tomorrow', prescriptionId: a.id, name: 'Tab. A', date: day(4), time: '10:00' })]);
    expect(b.endDate).toBeNull();
  });

  it('“Still taking …?” every 30 days for a medicine that continues', async () => {
    const p = await patient();
    const m = (await add(p, { name: 'Tab. Long', doseText: '1', startDate: day(-25), phases: [{ slots: { morning: '' } }] })).body;
    const { body } = await api().get('/api/v1/medicine/schedule').set(as(p)).expect(200);
    expect(body.prompts).toEqual([expect.objectContaining({ kind: 'still_taking', prescriptionId: m.id, date: day(5) })]);
  });

  it('asks for at most 28 days; only past doses are left out', async () => {
    const p = await patient();
    await api().get('/api/v1/medicine/schedule?days=29').set(as(p)).expect(400);
    await add(p, { name: 'Tab. Every', doseText: '1', times: ['00:00'] });
    const { body } = await api().get('/api/v1/medicine/schedule?days=28').set(as(p)).expect(200);
    expect(body.doseTimes).toHaveLength(27); // today's 00:00 has passed
    expect(body.doseTimes.every((g: { at: string }) => new Date(g.at).getTime() > Date.now())).toBe(true);
  });
});

describe('changes move upcoming reminders; answers stay', () => {
  it('editing the schedule regenerates the upcoming reminders and keeps an answered one', async () => {
    const p = await patient();
    const m = (await add(p, { name: 'Tab. Edit', doseText: '1', startDate: day(1), phases: [{ slots: { night: '' } }] })).body;
    const first = await prisma.medicineReminder.findFirstOrThrow({ where: { prescriptionId: m.id }, orderBy: { scheduledFor: 'asc' } });
    await prisma.medicineReminder.update({ where: { id: first.id }, data: { status: 'taken' } });
    await api().put(`/api/v1/medicine/prescriptions/${m.id}`).set(as(p)).send({ name: 'Tab. Edit', doseText: '1', phases: [{ slots: { morning: '' } }] }).expect(200);
    const r = await reminders(m.id);
    expect(r).toContain(`${day(1)} 21:00 taken`);
    expect(r.filter((x) => x.endsWith('pending')).every((x) => x.includes(' 08:00 '))).toBe(true);
    expect(r.filter((x) => x.includes(' 21:00 '))).toHaveLength(1);
  });

  it('new daily times move upcoming reminders for medicines timed by meal; clock-time medicines stay put', async () => {
    const p = await patient();
    const meal = (await add(p, { name: 'Tab. Meal', doseText: '1', startDate: day(1), phases: [{ slots: { night: '' }, meal: 'after' }] })).body;
    const clock = (await add(p, { name: 'Tab. Clock', doseText: '1', startDate: day(1), phases: [{ times: ['22:00'] }] })).body;
    await api().put('/api/v1/me/medicine-settings').set(as(p)).send({ dailyTimes: { wake: '07:00', breakfast: '08:30', lunch: '13:00', dinner: '20:00', bedtime: '23:30' }, mealOffsets: { before: 20, after: 10 } }).expect(200);
    expect((await reminders(meal.id)).every((x) => x.includes(' 20:10 '))).toBe(true);
    expect((await reminders(clock.id)).every((x) => x.includes(' 22:00 '))).toBe(true);
  });

  it('pause stops reminders, carry on brings them back; stopped stays stopped; nothing is shown to the older apps meanwhile', async () => {
    const p = await patient();
    const m = (await add(p, { name: 'Sertraline', doseText: '50 mg', times: ['08:00'] })).body;
    const paused = await api().post(`/api/v1/medicine/prescriptions/${m.id}/status`).set(as(p)).send({ status: 'paused' }).expect(200);
    expect(paused.body).toMatchObject({ status: 'paused', times: [] });
    expect((await reminders(m.id)).filter((x) => x.endsWith('pending'))).toEqual([]);
    expect((await api().get('/api/v1/medicine/schedule').set(as(p))).body.doseTimes).toEqual([]);

    await api().post(`/api/v1/medicine/prescriptions/${m.id}/status`).set(as(p)).send({ status: 'active' }).expect(200);
    expect((await reminders(m.id)).filter((x) => x.endsWith('pending')).length).toBeGreaterThan(10);

    await api().post(`/api/v1/medicine/prescriptions/${m.id}/status`).set(as(p)).send({ status: 'stopped' }).expect(200);
    const list = (await api().get('/api/v1/medicine/prescriptions').set(as(p))).body;
    expect(list).toEqual([expect.objectContaining({ id: m.id, status: 'stopped', times: [] })]); // still listed, as stopped
  });

  it('a finished course becomes completed by itself and cannot just be switched back on', async () => {
    const p = await patient();
    const m = (await add(p, { name: 'Amox', doseText: '1', startDate: day(-10), phases: [{ slots: { morning: '' }, duration: { n: 3, unit: 'day' } }] }).expect(201)).body;
    expect(m).toMatchObject({ status: 'completed', endDate: day(-8) });
    expect(await reminders(m.id)).toEqual([]); // no made-up history before it was added
    const res = await api().post(`/api/v1/medicine/prescriptions/${m.id}/status`).set(as(p)).send({ status: 'active' }).expect(409);
    expect(res.body.error.code).toBe('course_finished');
    // Editing its schedule to carry on makes it active again.
    const again = await api().put(`/api/v1/medicine/prescriptions/${m.id}`).set(as(p)).send({ name: 'Amox', doseText: '1', startDate: day(-10), phases: [{ slots: { morning: '' }, duration: { n: 20, unit: 'day' } }] }).expect(200);
    expect(again.body).toMatchObject({ status: 'active', endDate: day(9) });
  });

  it("someone else's medicine: 404 for edit and status", async () => {
    const p = await patient();
    const other = await patient();
    const m = (await add(p, { name: 'Mine', doseText: '1', times: ['08:00'] })).body;
    await api().post(`/api/v1/medicine/prescriptions/${m.id}/status`).set(as(other)).send({ status: 'stopped' }).expect(404);
    await api().put(`/api/v1/medicine/prescriptions/${m.id}`).set(as(other)).send({ name: 'x', times: ['08:00'] }).expect(404);
  });
});

describe('the daily job (Vercel Cron)', () => {
  it('refuses without the secret; with it, makes reminders 14 days ahead for a medicine that continues', async () => {
    const p = await patient();
    const m = (await add(p, { name: 'Tab. Daily', doseText: '1', phases: [{ slots: { bedtime: '' } }] })).body;
    await prisma.medicineReminder.deleteMany({ where: { prescriptionId: m.id } });

    const saved = env.CRON_SECRET;
    try {
      env.CRON_SECRET = '';
      await api().get('/api/v1/internal/cron/daily').set('Authorization', 'Bearer ').expect(401); // not configured: never runs
      env.CRON_SECRET = 'test-cron-secret-123456';
      await api().get('/api/v1/internal/cron/daily').expect(401);
      await api().get('/api/v1/internal/cron/daily').set('Authorization', 'Bearer wrong-secret-0000000').expect(401);
      const ok = await api().get('/api/v1/internal/cron/daily').set('Authorization', 'Bearer test-cron-secret-123456').expect(200);
      expect(ok.body.medicine).toBeGreaterThanOrEqual(1);
    } finally {
      env.CRON_SECRET = saved;
    }
    const r = await reminders(m.id);
    expect(r).toHaveLength(14);
    expect(r[0].startsWith(`${today()} 23:00`)).toBe(true);
    expect(r.at(-1)!.startsWith(`${day(13)} 23:00`)).toBe(true);
  });
});

describe('server push (when FCM is set up): one notification for doses at the same minute', () => {
  it('two medicines due together → one push listing both; one alone → Taken / Skipped', async () => {
    const p = await patient();
    const now = new Date();
    const l = localParts(TZ, new Date(now.getTime() - 10 * 60_000));
    const time = l.date === today() ? `${String(l.hour).padStart(2, '0')}:${String(l.minute).padStart(2, '0')}` : '00:00';
    await add(p, { name: 'Tab. A', doseText: '1', instructionsText: 'শোবার আগে', phases: [{ times: [time] }] }).expect(201);
    await add(p, { name: 'Tab. B', doseText: '½', phases: [{ times: [time] }] }).expect(201);
    await runMedicineReminders(now);
    const mine = sentPushes.filter((x) => x.userId === p.user.id);
    expect(mine).toHaveLength(1);
    expect(mine[0].msg).toMatchObject({ title: 'Time for your medicines', body: 'Tab. A: 1 · শোবার আগে\nTab. B: ½', data: { type: 'medicine_reminders' } });
    expect(String(mine[0].msg.data!.reminderIds).split(',')).toHaveLength(2);
    await runMedicineReminders(now); // never twice
    expect(sentPushes.filter((x) => x.userId === p.user.id)).toHaveLength(1);
  });
});
