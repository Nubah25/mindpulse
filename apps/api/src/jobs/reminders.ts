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
import { addDays, dateOnly, localParts, ymd } from '../lib/time';
import { notifyUser } from '../lib/push';
import { DAYS_AHEAD, ensureReminders, MISSED_AFTER_MS, reminderDto, timingOf } from '../routes/medicine';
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

const MEAL_WORDS: Record<string, string> = { before: 'before food', after: 'after food', with: 'with food', empty: 'on an empty stomach' };

/** "1 tablet · after food · শোবার আগে": the dose and instructions as written, nothing added. */
export const doseLine = (d: { doseText: string; meal: string | null; instructionsText: string | null }) =>
  [d.doseText, d.meal ? MEAL_WORDS[d.meal] : '', d.instructionsText ?? ''].filter(Boolean).join(' · ');

/**
 * Push doses that are due now (several medicines at the same minute: one notification listing them, answered in
 * the app); mark doses older than 2 hours missed. Returns pushes sent. The phone schedules its own notifications
 * too (GET /medicine/schedule); this is the second channel, when FCM is configured.
 */
export async function runMedicineReminders(now = new Date()) {
  const users = await prisma.userPrescription.findMany({
    where: { active: true, status: 'active', user: { status: 'active', deletedAt: null } },
    distinct: ['userId'],
    select: { userId: true },
  });
  let sent = 0;
  for (const u of users) {
    const { tz, prefs } = await timingOf(u.userId);
    const today = localParts(tz, now).date;
    await ensureReminders(u.userId, tz, today, today);
    const due = await prisma.medicineReminder.findMany({
      where: {
        status: 'pending',
        pushedAt: null,
        scheduledFor: { lte: now, gt: new Date(now.getTime() - MISSED_AFTER_MS) },
        prescription: { userId: u.userId, active: true, status: 'active' },
      },
      include: { prescription: true },
      orderBy: { scheduledFor: 'asc' },
    });
    const byMinute = new Map<number, typeof due>();
    for (const r of due) byMinute.set(r.scheduledFor.getTime(), [...(byMinute.get(r.scheduledFor.getTime()) ?? []), r]);
    for (const group of byMinute.values()) {
      const doses = group.map((r) => reminderDto(r, tz, prefs));
      // Claimed first, so an overlapping run never sends the same dose twice.
      const claimed = await prisma.medicineReminder.updateMany({ where: { id: { in: group.map((r) => r.id) }, pushedAt: null }, data: { pushedAt: now } });
      if (claimed.count !== group.length) continue;
      if (doses.length === 1) {
        const d = doses[0];
        await notifyUser(u.userId, {
          title: `Time for ${d.name}`,
          body: doseLine(d) ? `${doseLine(d)} — tap Taken or Skipped.` : 'Tap Taken or Skipped.',
          data: { type: 'medicine_reminder', reminderId: d.id, actions: 'taken,skipped' },
        });
      } else {
        await notifyUser(u.userId, {
          title: 'Time for your medicines',
          body: doses.map((d) => (doseLine(d) ? `${d.name}: ${doseLine(d)}` : d.name)).join('\n'),
          data: { type: 'medicine_reminders', reminderIds: doses.map((d) => d.id).join(',') },
        });
      }
      sent++;
    }
  }
  await prisma.medicineReminder.updateMany({ where: { status: 'pending', scheduledFor: { lt: new Date(now.getTime() - MISSED_AFTER_MS) } }, data: { status: 'missed' } });
  return sent;
}

/**
 * Once a day: every patient with active medicines gets reminders made for the next 14 days (a medicine that
 * continues is extended), finished courses become completed, and unanswered old doses become missed.
 * Returns the number of patients handled.
 */
export async function runDailyMedicine(now = new Date()) {
  const users = await prisma.userPrescription.findMany({
    where: { active: true, status: 'active', user: { status: 'active', deletedAt: null } },
    distinct: ['userId'],
    select: { userId: true },
  });
  for (const u of users) {
    const { tz } = await timingOf(u.userId);
    const today = localParts(tz, now).date;
    await ensureReminders(u.userId, tz, today, ymd(addDays(dateOnly(today), DAYS_AHEAD - 1)));
  }
  await prisma.medicineReminder.updateMany({ where: { status: 'pending', scheduledFor: { lt: new Date(now.getTime() - MISSED_AFTER_MS) } }, data: { status: 'missed' } });
  return users.length;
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
