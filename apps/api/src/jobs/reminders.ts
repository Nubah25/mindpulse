/**
 * Reminder jobs (spec §10), run every 15 minutes by the long-running server:
 *   - medicine: push each dose when it's due (with Taken / Skipped actions in the app); a dose not
 *     answered within 2 hours becomes `missed`
 *   - Weekly Progress: one reminder at the person's chosen day and time once it's due, then at most one
 *     gentle nudge 24 h later (outside 22:00–08:00) — never more than two per week, never stacking
 *   - monthly: "your check is ready" at 10:00 local on the day it becomes due, then once a week while open
 * Each function is plain and takes `now`, so tests drive the clock.
 */
import { prisma } from '../lib/prisma';
import { dateOnly, localParts } from '../lib/time';
import { notifyUser } from '../lib/push';
import { ensureReminders, MISSED_AFTER_MS } from '../routes/medicine';
import { monthlyDueAt } from '../routes/assessments';
import { dueSince, reminderAction } from '../lib/weeklyProgress';

const DAY = 86_400_000;
export const DUE_NUDGE_HOUR = 10;
const WINDOW_MIN = 15; // the cron interval: each local quarter-hour is handled exactly once

const inWindow = (tz: string, now: Date, hour: number) => {
  const l = localParts(tz, now);
  return l.hour === hour && l.minute < WINDOW_MIN;
};

async function patients() {
  return prisma.patientProfile.findMany({
    where: { onboardedAt: { not: null }, user: { status: 'active', deletedAt: null, role: 'patient' } },
    select: {
      userId: true, timezone: true, onboardedAt: true, phq9DueEarlyAt: true,
      weeklyReminderDay: true, weeklyReminderTime: true, weeklyPushEnabled: true, lastReminderSentAt: true, nudgeSentAt: true,
    },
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

export const WP_REMINDER = { title: 'Your Weekly Progress', body: '5 quick questions about your week — under a minute.' };
export const WP_NUDGE = { title: 'Your Weekly Progress', body: "Whenever you're ready — your Weekly Progress is waiting." };

/**
 * Weekly Progress reminders. Idempotent: each send is claimed with a conditional update first
 * (last_reminder_sent_at / nudge_sent_at for this cycle), so overlapping runs never send twice.
 */
export async function runWeeklyProgressReminders(now = new Date()) {
  let sent = 0;
  for (const p of await patients()) {
    if (!p.weeklyPushEnabled) continue; // the in-app card still shows
    const tz = p.timezone || 'Asia/Dhaka';
    const last = await prisma.checkin.findFirst({
      where: { userId: p.userId, kind: 'weekly_progress', legacy: false }, orderBy: { submittedAt: 'desc' }, select: { submittedAt: true },
    });
    const due = dueSince(last?.submittedAt ?? null, p.onboardedAt!);
    const action = reminderAction({
      now, due, tz, day: p.weeklyReminderDay, time: p.weeklyReminderTime, lastReminderSentAt: p.lastReminderSentAt, nudgeSentAt: p.nudgeSentAt,
    });
    if (!action) continue;
    const claimed = action === 'reminder'
      ? await prisma.patientProfile.updateMany({
          where: { userId: p.userId, OR: [{ lastReminderSentAt: null }, { lastReminderSentAt: { lt: due } }] },
          data: { lastReminderSentAt: now },
        })
      : await prisma.patientProfile.updateMany({
          where: { userId: p.userId, lastReminderSentAt: { gte: due }, OR: [{ nudgeSentAt: null }, { nudgeSentAt: { lt: due } }] },
          data: { nudgeSentAt: now },
        });
    if (claimed.count !== 1) continue;
    // Tapping opens straight to question 1.
    await notifyUser(p.userId, { ...(action === 'reminder' ? WP_REMINDER : WP_NUDGE), data: { type: 'weekly_progress', action } });
    sent++;
  }
  return sent;
}

/** Due today: today is the local date it became due, or a whole number of weeks after it. */
export function dueToday(dueDate: string, today: string) {
  const days = Math.round((dateOnly(today).getTime() - dateOnly(dueDate).getTime()) / DAY);
  return days >= 0 && days % 7 === 0;
}

/** 10:00 local: the monthly check on the day it becomes due (then weekly while still open). */
export async function runDueNudges(now = new Date()) {
  let sent = 0;
  for (const p of await patients()) {
    const tz = p.timezone || 'Asia/Dhaka';
    if (!inWindow(tz, now, DUE_NUDGE_HOUR)) continue;
    const today = localParts(tz, now).date;
    const monthly = await prisma.assessment.findFirst({ where: { userId: p.userId }, orderBy: { createdAt: 'desc' }, select: { createdAt: true } });
    // Same due rule as GET /assessments/due (30 days, or earlier after a worrying Weekly Progress).
    const monthlyDue = monthlyDueAt(monthly?.createdAt ?? p.onboardedAt!, p.phq9DueEarlyAt);
    if (dueToday(localParts(tz, monthlyDue).date, today)) {
      await notifyUser(p.userId, { title: 'Your monthly check is ready', body: 'About 3 minutes · 16 questions.', data: { type: 'monthly' } });
      sent++;
    }
  }
  return sent;
}
