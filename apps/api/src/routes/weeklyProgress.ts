/**
 * Weekly Progress (replaces the daily and weekly check-ins). Not a diagnosis: five questions about the past
 * 7 days, scored on the server only (clients never send scores), with a conditional safety follow-up.
 *
 *   GET  /weekly-progress/status          due?, since when, next due, reminder settings, one-time intro
 *   GET  /weekly-progress/questions       the active question set (EN + BN) and the follow-up rules
 *   POST /weekly-progress                 answers → record, trend, flags, next step, any support event
 *   GET  /weekly-progress/history         the last N weeks for the chart (gaps as null)
 *   GET  /me/reminders/weekly             reminder day, time, push on/off, time zone
 *   PUT  /me/reminders/weekly
 *
 * Stored in the `checkins` table (kind = weekly_progress). Safety: "Yes" to the follow-up opens Emergency
 * Support (an emergency support event, as the crisis rules do); "I'd rather not say" shows gentle support.
 */
import { Router } from 'express';
import { z } from 'zod';
import { Prisma, type Checkin, type Question } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, requireRole } from '../middleware/auth';
import { createSupportEvent, pushSupportBackup, type SupportEventDto } from '../lib/support';
import { addDays } from '../lib/time';
import {
  SAFETY_ANSWERS, SAFETY_KEY, SLEEP_CHIPS, SLEEP_DETAIL_KEY, WP_ITEMS, areasOf, dueSince, flagsOf, nextStepOf, safetyFollowUpNeeded, score,
  trendOf, type Band, type NextStep, type SafetyAnswer, type Scores, type Trend, type WeekRecord,
} from '../lib/weeklyProgress';
import { WP_INTRO, WP_INTRO_BN } from '../../prisma/seed-data';
import { dueInfo } from './assessments';

export const weeklyProgressRouter = Router();
weeklyProgressRouter.use('/weekly-progress', requireAuth, requireRole('patient'));
weeklyProgressRouter.use('/me/reminders', requireAuth, requireRole('patient'));

export const DISCLAIMER = {
  en: "Weekly Progress helps you notice patterns in how you've been feeling. It isn't a diagnosis. If you're struggling, talking to a counselor or doctor can help — and support is always one tap away.",
  bn: 'সাপ্তাহিক অগ্রগতি আপনাকে নিজের অনুভূতির ধরন লক্ষ করতে সাহায্য করে। এটি কোনো রোগনির্ণয় নয়। কষ্ট হলে একজন কাউন্সেলর বা ডাক্তারের সাথে কথা বলা সাহায্য করতে পারে — আর সহায়তা সবসময় এক ট্যাপ দূরে।',
};
/** The follow-up rules, sent to clients so they ask exactly when the server expects an answer. */
export const FOLLOW_UP_RULES = {
  sleepDetail: { item: 'wp_sleep', min: 1 },
  safety: { anyOf: [{ item: 'wp_mood', min: 2 }, { item: 'wp_overall', equals: 3 }, { totalMin: 10 }] },
} as const;

const notFound = (what = 'Not found') => new HttpError(404, what, 'not_found');

// ───────────── Question set ─────────────

async function activeSet() {
  const set = await prisma.questionSet.findFirst({
    where: { type: 'weekly_progress', isActive: true },
    orderBy: { version: 'desc' },
    include: { questions: { orderBy: { order: 'asc' } } },
  });
  if (!set || !set.scoringKey) throw notFound('No active Weekly Progress question set');
  return set as typeof set & { scoringKey: string };
}

const questionDto = (q: Question) => ({ id: q.id, key: q.key, order: q.order, text: q.text, textBn: q.textBn, answerType: q.answerType, options: q.options });

// ───────────── Status ─────────────

async function profileOf(userId: string) {
  const p = await prisma.patientProfile.findUnique({ where: { userId } });
  if (!p) throw notFound('No profile');
  return p;
}

const lastCompleted = (userId: string) =>
  prisma.checkin.findFirst({ where: { userId, kind: 'weekly_progress', legacy: false }, orderBy: { submittedAt: 'desc' } });

export async function statusOf(userId: string, now = new Date()) {
  const [p, last, legacy] = await Promise.all([
    profileOf(userId),
    lastCompleted(userId),
    prisma.checkin.findFirst({ where: { userId, legacy: true }, select: { id: true } }),
  ]);
  const since = dueSince(last?.submittedAt ?? null, p.onboardedAt ?? p.createdAt);
  const due = now >= since;
  return {
    due,
    dueSince: due ? since : null,
    nextDueAt: since,
    lastCompletedAt: last?.submittedAt ?? null,
    // Existing users only, once: "Check-ins are now Weekly Progress — just 5 questions once a week."
    showIntro: !p.weeklyIntroSeenAt && !!legacy,
    reminder: { day: p.weeklyReminderDay, time: p.weeklyReminderTime, pushEnabled: p.weeklyPushEnabled, timezone: p.timezone },
  };
}

weeklyProgressRouter.get(
  '/weekly-progress/status',
  asyncHandler(async (req, res) => {
    res.json(await statusOf(req.user!.id));
  }),
);

weeklyProgressRouter.get(
  '/weekly-progress/questions',
  asyncHandler(async (_req, res) => {
    const set = await activeSet();
    const byKey = new Map(set.questions.map((q) => [q.key, q]));
    res.json({
      setId: set.id,
      version: set.version,
      scoringKey: set.scoringKey,
      intro: { en: WP_INTRO, bn: WP_INTRO_BN },
      questions: WP_ITEMS.map((k) => questionDto(byKey.get(k)!)),
      sleepDetail: byKey.get(SLEEP_DETAIL_KEY) ? { ...questionDto(byKey.get(SLEEP_DETAIL_KEY)!), showWhen: FOLLOW_UP_RULES.sleepDetail } : null,
      safety: { ...questionDto(byKey.get(SAFETY_KEY)!), showWhen: FOLLOW_UP_RULES.safety },
      disclaimer: DISCLAIMER,
    });
  }),
);

// ───────────── Submit ─────────────

const submitSchema = z.object({
  setId: z.string().uuid(),
  answers: z.record(z.string(), z.number().int().min(0).max(3)),
  sleepDetail: z.enum(SLEEP_CHIPS).nullish(),
  safety: z.enum(SAFETY_ANSWERS).nullish(),
  source: z.enum(['mobile', 'web']).default('web'),
  /** Answered offline: when the person actually answered (kept if within the last 7 days). */
  answeredAt: z.coerce.date().optional(),
});
export type SubmitInput = z.infer<typeof submitSchema>;

const toWeek = (c: Checkin): WeekRecord => ({
  submittedAt: c.submittedAt,
  scoringKey: c.scoringKey ?? '',
  total: c.totalScore,
  band: c.band as Band,
  scores: c.scores as unknown as Scores,
  trend: c.trend as Trend | null,
  flags: c.flags,
});

/**
 * Score, store and react to one Weekly Progress. `fromLegacyClient`: an old app that can't show the safety
 * follow-up — if it would have been asked, gentle support is shown instead (never silently skipped).
 */
export async function submitWeeklyProgress(userId: string, input: SubmitInput, opts: { fromLegacyClient?: boolean } = {}) {
  const now = new Date();
  const [active, given, status, history] = await Promise.all([
    activeSet(),
    prisma.questionSet.findUnique({ where: { id: input.setId }, include: { questions: true } }),
    statusOf(userId, now),
    prisma.checkin.findMany({ where: { userId, kind: 'weekly_progress', legacy: false }, orderBy: { submittedAt: 'desc' }, take: 6 }),
  ]);
  // A wording-only update (same scoring key) while someone was answering is fine; a new scoring is not.
  if (!given || given.type !== 'weekly_progress' || given.scoringKey !== active.scoringKey) {
    throw new HttpError(409, 'The questions changed — please reload and try again', 'stale_question_set');
  }
  if (!status.due) throw new HttpError(409, "You've already done this week's Weekly Progress.", 'not_due');

  // Exactly the five scored items, each with a value the question offers.
  const keys = Object.keys(input.answers);
  if (keys.length !== WP_ITEMS.length || WP_ITEMS.some((k) => !(k in input.answers))) {
    throw new HttpError(422, `Answer all five questions: ${WP_ITEMS.join(', ')}`, 'invalid_answers');
  }
  const scores = Object.fromEntries(WP_ITEMS.map((k) => [k, input.answers[k]])) as Scores;
  const { total, band, coreMoodScore } = score(scores);

  const safetyNeeded = safetyFollowUpNeeded(scores);
  let safety: SafetyAnswer | null = safetyNeeded ? input.safety ?? null : null;
  if (safetyNeeded && !safety) {
    if (!opts.fromLegacyClient) throw new HttpError(422, 'Please answer the last question (or choose “I’d rather not say”).', 'safety_answer_required');
    safety = 'declined'; // an old app couldn't ask: treat as "rather not say" → gentle support
  }
  const sleepChip = scores.wp_sleep >= 1 ? input.sleepDetail ?? null : null;

  const submittedAt = input.answeredAt && input.answeredAt <= now && input.answeredAt >= addDays(now, -7) ? input.answeredAt : now;
  const weeks = history.map(toWeek);
  const trend = trendOf(total, band, submittedAt, weeks, active.scoringKey);
  const flags = flagsOf({ submittedAt, scores, band, trend, coreMoodScore }, weeks, active.scoringKey);
  const nextStep: NextStep = nextStepOf(band, flags);
  const prevSame = weeks.find((w) => w.scoringKey === active.scoringKey) ?? null;

  // The monthly PHQ-9 comes forward when the result is worrying and the next one is more than 14 days away.
  let phq9Early = false;
  if (nextStep === 'professional') {
    const info = await dueInfo(userId);
    phq9Early = info.nextDueAt.getTime() - now.getTime() > 14 * 86_400_000;
  }

  const byKey = new Map(given.questions.map((q) => [q.key, q]));
  let supportEvent: SupportEventDto | null = null;
  let record: Checkin;
  try {
    record = await prisma.$transaction(async (tx) => {
      const c = await tx.checkin.create({
        data: {
          userId, setId: given.id, kind: 'weekly_progress', source: input.source, submittedAt,
          totalScore: total, band, trend: trend === 'first_week' || trend === 'welcome_back' ? null : trend,
          scoringKey: active.scoringKey, scores: scores as unknown as Prisma.InputJsonValue, coreMoodScore, flags, sleepChip,
          safetyAnswer: safety, periodStart: addDays(submittedAt, -7), periodEnd: submittedAt, cycleStart: status.nextDueAt,
          answers: {
            create: [
              ...WP_ITEMS.map((k) => ({ questionId: byKey.get(k)!.id, value: scores[k] })),
              ...(sleepChip && byKey.get(SLEEP_DETAIL_KEY) ? [{ questionId: byKey.get(SLEEP_DETAIL_KEY)!.id, value: sleepChip }] : []),
              ...(safety && byKey.get(SAFETY_KEY) ? [{ questionId: byKey.get(SAFETY_KEY)!.id, value: safety }] : []),
            ],
          },
        },
      });
      // §4 first: the safety follow-up always takes priority over the result.
      if (safety === 'yes') {
        supportEvent = await createSupportEvent(tx, userId, { level: 'emergency', trigger: 'weekly_progress_safety' }, { checkinId: c.id, answer: 'yes' });
      } else if (safety === 'declined') {
        supportEvent = await createSupportEvent(tx, userId, { level: 'extra_support', trigger: 'weekly_progress_safety' }, { checkinId: c.id, answer: 'declined' });
      } else if (nextStep === 'professional') {
        supportEvent = await createSupportEvent(tx, userId, { level: 'extra_support', trigger: 'weekly_progress_pattern' }, { checkinId: c.id, band, flags });
      }
      if (phq9Early) await tx.patientProfile.update({ where: { userId }, data: { phq9DueEarlyAt: now } });
      return c;
    });
  } catch (e) {
    // Two submissions for the same week (double tap, or a phone and the web at once): keep the first.
    if (e instanceof Prisma.PrismaClientKnownRequestError && e.code === 'P2002') {
      throw new HttpError(409, "You've already done this week's Weekly Progress.", 'not_due');
    }
    throw e;
  }
  pushSupportBackup(userId, supportEvent);

  return {
    record: {
      id: record.id, submittedAt: record.submittedAt, scoringKey: active.scoringKey, total, band, coreMoodScore, scores, trend, flags,
      sleepChip, safetyAnswer: safety,
    },
    previous: prevSame ? { submittedAt: prevSame.submittedAt, total: prevSame.total, band: prevSame.band, scores: prevSame.scores } : null,
    areas: areasOf(scores, prevSame?.scores ?? null),
    nextStep,
    phq9Early,
    supportEvent,
    disclaimer: DISCLAIMER,
  };
}

weeklyProgressRouter.post(
  '/weekly-progress',
  asyncHandler(async (req, res) => {
    const body = submitSchema.parse(req.body);
    res.status(201).json(await submitWeeklyProgress(req.user!.id, body));
  }),
);

// ───────────── History (chart) ─────────────

weeklyProgressRouter.get(
  '/weekly-progress/history',
  asyncHandler(async (req, res) => {
    const { weeks } = z.object({ weeks: z.coerce.number().int().min(1).max(52).default(12) }).parse(req.query);
    const userId = req.user!.id;
    const now = new Date();
    const set = await activeSet();
    const rows = await prisma.checkin.findMany({
      where: { userId, kind: 'weekly_progress', legacy: false, scoringKey: set.scoringKey, submittedAt: { gte: addDays(now, -7 * weeks) } },
      orderBy: { submittedAt: 'desc' },
    });
    // One slot per 7-day window ending now, oldest first; a week with no answer is a neutral gap (null).
    const slots = Array.from({ length: weeks }, (_, i) => {
      const end = addDays(now, -7 * (weeks - 1 - i));
      const start = addDays(end, -7);
      const r = rows.find((x) => x.submittedAt > start && x.submittedAt <= end);
      return {
        weekStart: start,
        weekEnd: end,
        record: r ? { id: r.id, submittedAt: r.submittedAt, total: r.totalScore, band: r.band, scores: r.scores, trend: r.trend, flags: r.flags, sleepChip: r.sleepChip, nextStep: nextStepOf(r.band as Band, r.flags) } : null,
      };
    });
    res.json({ scoringKey: set.scoringKey, bands: { low: [0, 4], moderate: [5, 9], high: [10, 15] }, weeks: slots });
  }),
);

// ───────────── Reminder settings ─────────────

const reminderDto = (p: { weeklyReminderDay: number; weeklyReminderTime: string; weeklyPushEnabled: boolean; timezone: string }) => ({
  day: p.weeklyReminderDay, time: p.weeklyReminderTime, pushEnabled: p.weeklyPushEnabled, timezone: p.timezone,
});

const validTz = (tz: string) => {
  try {
    new Intl.DateTimeFormat('en', { timeZone: tz });
    return true;
  } catch {
    return false;
  }
};

weeklyProgressRouter.get(
  '/me/reminders/weekly',
  asyncHandler(async (req, res) => {
    res.json(reminderDto(await profileOf(req.user!.id)));
  }),
);

weeklyProgressRouter.put(
  '/me/reminders/weekly',
  asyncHandler(async (req, res) => {
    const body = z
      .object({
        day: z.number().int().min(0).max(6).optional(),
        time: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/).optional(),
        pushEnabled: z.boolean().optional(),
        timezone: z.string().max(64).refine(validTz, 'Unknown time zone').optional(),
        /** The one-time "Check-ins are now Weekly Progress" sheet was shown. */
        introSeen: z.boolean().optional(),
      })
      .parse(req.body);
    const userId = req.user!.id;
    await profileOf(userId);
    const p = await prisma.patientProfile.update({
      where: { userId },
      data: {
        ...(body.day !== undefined && { weeklyReminderDay: body.day }),
        ...(body.time !== undefined && { weeklyReminderTime: body.time }),
        ...(body.pushEnabled !== undefined && { weeklyPushEnabled: body.pushEnabled }),
        ...(body.timezone !== undefined && { timezone: body.timezone }),
        ...(body.introSeen && { weeklyIntroSeenAt: new Date() }),
      },
    });
    res.json(reminderDto(p));
  }),
);
