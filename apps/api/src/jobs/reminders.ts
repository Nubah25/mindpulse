/**
 * Reminder jobs (spec §10), run every 15 minutes by the long-running server:
 *   - medicine: push each dose when it's due (with Taken / Skipped actions in the app); a dose not
 *     answered within 2 hours becomes `missed`
 *   - daily check-in: a gentle nudge at 20:00 local if today's check-in isn't done
 *   - weekly / monthly: "your check is ready" at 10:00 local on the day it becomes due, then once a
 *     week while it's still open — never daily nagging
 * Each function is plain and takes `now`, so tests drive the clock.
 */
import { prisma } from '../lib/prisma';
import { dateOnly, localParts } from '../lib/time';
import { notifyUser } from '../lib/push';
import { ensureReminders, MISSED_AFTER_MS } from '../routes/medicine';
import { MONTHLY_INTERVAL_DAYS } from '../routes/assessments';

const DAY = 86_400_000;
const WEEK = 7 * DAY;
export const CHECKIN_NUDGE_HOUR = 20;
export const DUE_NUDGE_HOUR = 10;
const WINDOW_MIN = 15; // the cron interval: each local quarter-hour is handled exactly once

const inWindow = (tz: string, now: Date, hour: number) => {
  const l = localParts(tz, now);
  return l.hour === hour && l.minute < WINDOW_MIN;
};

async function patients() {
  return prisma.patientProfile.findMany({
    where: { onboardedAt: { not: null }, user: { status: 'active', deletedAt: null, role: 'patient' } },
    select: { userId: true, timezone: true, onboardedAt: true },
  });
}

/** Push doses that are due now; mark doses older than 2 hours missed. Returns pushes sent. */
export async function runMedicineReminders(now = new Date()) {
  const users = await prisma.userPrescription.findMany({
    where: { active: true, user: { status: 'active', deletedAt: null } },
    distinct: ['userId'],
    select: { userId: true, user: { select: { profile: { select: { timezone: true } } } } },
  });
  let sent = 0;
  for (const u of users) {
    const tz = u.user.profile?.timezone || 'Asia/Dhaka';
    const today = localParts(tz, now).date;
    await ensureReminders(u.userId, tz, today, today);
    const due = await prisma.medicineReminder.findMany({
      where: {
        status: 'pending',
        pushedAt: null,
        scheduledFor: { lte: now, gt: new Date(now.getTime() - MISSED_AFTER_MS) },
        prescription: { userId: u.userId, active: true },
      },
      include: { prescription: { select: { name: true, doseText: true } } },
      orderBy: { scheduledFor: 'asc' },
    });
    for (const r of due) {
      await notifyUser(u.userId, {
        title: `Time for ${r.prescription.name}`,
        body: r.prescription.doseText ? `${r.prescription.doseText} — tap Taken or Skipped.` : 'Tap Taken or Skipped.',
        data: { type: 'medicine_reminder', reminderId: r.id, actions: 'taken,skipped' },
      });
      await prisma.medicineReminder.update({ where: { id: r.id }, data: { pushedAt: now } });
      sent++;
    }
  }
  await prisma.medicineReminder.updateMany({ where: { status: 'pending', scheduledFor: { lt: new Date(now.getTime() - MISSED_AFTER_MS) } }, data: { status: 'missed' } });
  return sent;
}

/** 20:00 local: a nudge for anyone who hasn't done today's check-in. */
export async function runCheckinNudges(now = new Date()) {
  let sent = 0;
  for (const p of await patients()) {
    const tz = p.timezone || 'Asia/Dhaka';
    if (!inWindow(tz, now, CHECKIN_NUDGE_HOUR)) continue;
    const today = localParts(tz, now).date;
    const last = await prisma.checkin.findFirst({ where: { userId: p.userId, kind: 'daily' }, orderBy: { submittedAt: 'desc' }, select: { submittedAt: true } });
    if (last && localParts(tz, last.submittedAt).date === today) continue;
    await notifyUser(p.userId, { title: 'A minute for yourself?', body: 'Your daily check-in takes about a minute.', data: { type: 'checkin', kind: 'daily' } });
    sent++;
  }
  return sent;
}

/** Due today: today is the local date it became due, or a whole number of weeks after it. */
export function dueToday(dueDate: string, today: string) {
  const days = Math.round((dateOnly(today).getTime() - dateOnly(dueDate).getTime()) / DAY);
  return days >= 0 && days % 7 === 0;
}

/** 10:00 local: weekly and monthly checks on the day they become due (then weekly while still open). */
export async function runDueNudges(now = new Date()) {
  let sent = 0;
  for (const p of await patients()) {
    const tz = p.timezone || 'Asia/Dhaka';
    if (!inWindow(tz, now, DUE_NUDGE_HOUR)) continue;
    const today = localParts(tz, now).date;
    const [weekly, monthly] = await Promise.all([
      prisma.checkin.findFirst({ where: { userId: p.userId, kind: 'weekly' }, orderBy: { submittedAt: 'desc' }, select: { submittedAt: true } }),
      prisma.assessment.findFirst({ where: { userId: p.userId }, orderBy: { createdAt: 'desc' }, select: { createdAt: true } }),
    ]);
    // Same due rules as GET /checkins/next (weekly, 12 h grace) and GET /assessments/due (30 days).
    const weeklyDue = weekly ? new Date(weekly.submittedAt.getTime() + WEEK - 12 * 3_600_000) : new Date(p.onboardedAt!.getTime() + WEEK);
    if (dueToday(localParts(tz, weeklyDue).date, today)) {
      await notifyUser(p.userId, { title: 'Your weekly check-in is ready', body: 'Five short questions about the past week.', data: { type: 'checkin', kind: 'weekly' } });
      sent++;
    }
    const monthlyDue = new Date((monthly?.createdAt ?? p.onboardedAt!).getTime() + MONTHLY_INTERVAL_DAYS * DAY);
    if (dueToday(localParts(tz, monthlyDue).date, today)) {
      await notifyUser(p.userId, { title: 'Your monthly check is ready', body: 'About 3 minutes · 16 questions.', data: { type: 'monthly' } });
      sent++;
    }
  }
  return sent;
}
