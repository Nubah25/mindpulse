/**
 * Loads a person's data, builds daily features in THEIR time zone, computes the
 * rules-v1 index and stores it. High band → extra-support event (once per day).
 */
import type { Prisma } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { addDays, dateOnly, localParts, ymd } from '../lib/time';
import { isLateNight } from '../scoring';
import { createSupportEvent, pushSupportBackup, type SupportEventDto } from '../lib/support';
import { computeRisk, gameStrain, journalStrain, MODEL_VERSION, voiceStrain, type DayFeatures } from './rules';
import { scoreMl } from './ml';

const BASELINE_DAYS = 14;

const avg = (xs: number[]) => (xs.length ? xs.reduce((s, x) => s + x, 0) / xs.length : undefined);

/** Build per-day features for [from, to] (inclusive, local dates). */
async function loadFeatures(userId: string, tz: string, usualSleep: number, fromYmd: string, toYmd: string) {
  // Pad by a day each side so time-zone shifts can't drop rows.
  const from = addDays(dateOnly(fromYmd), -1);
  const to = addDays(dateOnly(toYmd), 2);
  const [checkins, journal, sessions, chatMsgs] = await Promise.all([
    prisma.checkin.findMany({
      where: { userId, kind: 'daily', submittedAt: { gte: from, lt: to } },
      include: { answers: { include: { question: { select: { key: true } } } } },
    }),
    prisma.journalEntry.findMany({
      where: { userId, deletedAt: null, createdAt: { gte: from, lt: to } },
      select: { createdAt: true, sentimentScore: true, absolutistCount: true, firstPersonRatio: true, pitchVariability: true, speechRate: true, pauseRatio: true },
    }),
    prisma.gameSession.findMany({
      where: { userId, startedAt: { gte: from, lt: to } },
      select: { gameId: true, startedAt: true, completed: true, metrics: true, localHour: true },
    }),
    prisma.chatMessage.findMany({
      where: { role: 'user', conversation: { userId }, createdAt: { gte: from, lt: to } },
      select: { createdAt: true },
    }),
  ]);

  type Bucket = { routine: number[]; mood: number[]; sleepGap: number[]; journal: number[]; voice: number[]; games: number[]; lateNight: number; checkedIn: boolean };
  const days = new Map<string, Bucket>();
  const bucket = (at: Date) => {
    const d = localParts(tz, at).date;
    if (!days.has(d)) days.set(d, { routine: [], mood: [], sleepGap: [], journal: [], voice: [], games: [], lateNight: 0, checkedIn: false });
    return days.get(d)!;
  };

  for (const c of checkins) {
    const b = bucket(c.submittedAt);
    b.checkedIn = true;
    b.routine.push(100 - c.totalScore);
    for (const a of c.answers) {
      if (a.question.key === 'mood' && typeof a.value === 'number') b.mood.push(5 - a.value);
      if (a.question.key === 'sleep_hours' && typeof a.value === 'number') b.sleepGap.push(Math.abs(a.value - usualSleep));
    }
  }
  for (const j of journal) {
    const b = bucket(j.createdAt);
    const js = journalStrain(j);
    if (js !== undefined) b.journal.push(js);
    const vs = voiceStrain(j);
    if (vs !== undefined) b.voice.push(vs);
    if (isLateNight(localParts(tz, j.createdAt).hour)) b.lateNight++;
  }
  for (const s of sessions) {
    const b = bucket(s.startedAt);
    b.games.push(gameStrain(s.gameId, s.completed, (s.metrics ?? {}) as Record<string, unknown>));
    if (isLateNight(s.localHour)) b.lateNight++;
  }
  for (const m of chatMsgs) {
    if (isLateNight(localParts(tz, m.createdAt).hour)) bucket(m.createdAt).lateNight++;
  }

  const out = new Map<string, { features: DayFeatures; checkedIn: boolean }>();
  for (let d = dateOnly(fromYmd); d <= dateOnly(toYmd); d = addDays(d, 1)) {
    const key = ymd(d);
    const b = days.get(key);
    if (!b) {
      out.set(key, { features: {}, checkedIn: false });
      continue;
    }
    const sleepGap = avg(b.sleepGap);
    const features: DayFeatures = {
      routine: avg(b.routine),
      mood: avg(b.mood),
      journal: avg(b.journal),
      voice: avg(b.voice),
      games: avg(b.games),
      // Sleep & late-night usage share one 10% component.
      sleep: sleepGap !== undefined || b.lateNight ? (sleepGap ?? 0) + Math.min(b.lateNight, 3) * 0.75 : undefined,
    };
    for (const k of Object.keys(features) as (keyof DayFeatures)[]) if (features[k] === undefined) delete features[k];
    out.set(key, { features, checkedIn: b.checkedIn });
  }
  return out;
}

export interface StoredRisk {
  date: string;
  score: number;
  band: 'low' | 'moderate' | 'high';
  supportEvent: SupportEventDto | null;
}

/** Compute and upsert the index for one local date. Returns null if there is no data at all. */
export async function computeDailyRisk(
  userId: string,
  dateYmd?: string,
  opts: { createEvents?: boolean } = {},
): Promise<StoredRisk | null> {
  const createEvents = opts.createEvents ?? true;
  const profile = await prisma.patientProfile.findUnique({ where: { userId } });
  if (!profile) return null;
  const tz = profile.timezone || 'Asia/Dhaka';
  const day = dateYmd ?? localParts(tz).date;
  const fromYmd = ymd(addDays(dateOnly(day), -BASELINE_DAYS));
  const feats = await loadFeatures(userId, tz, profile.usualSleepHours ?? 8, fromYmd, day);

  const today = feats.get(day)!;
  const history = [...feats.entries()].filter(([d]) => d !== day).map(([, v]) => v.features);
  // Only count a missed check-in once the person has been onboarded for that day.
  const onboardedDay = profile.onboardedAt ? localParts(tz, profile.onboardedAt).date : day;
  const missedCheckin = !today.checkedIn && day > onboardedDay;
  const v1 = computeRisk(today.features, history, { missedCheckin });
  if (!v1) return null;
  // v2 (ML) can only raise the band the transparent rules gave, never lower it (safety first).
  const ml = scoreMl(today.features, history, missedCheckin);
  const useMl = ml !== null && ml.score > v1.score;
  const result = {
    score: useMl ? ml.score : v1.score,
    band: useMl ? ml.band : v1.band,
    components: { ...v1.components, rulesV1: { score: v1.score, band: v1.band }, ...(ml && { ml }) },
  };
  const modelVersion = ml ? ml.version : MODEL_VERSION;

  let supportEvent: SupportEventDto | null = null;
  await prisma.$transaction(async (tx) => {
    await tx.dailyRiskIndex.upsert({
      where: { userId_date: { userId, date: dateOnly(day) } },
      create: { userId, date: dateOnly(day), score: result.score, band: result.band, components: result.components as unknown as Prisma.InputJsonValue, baselineDelta: v1.combinedZ, modelVersion },
      update: { score: result.score, band: result.band, components: result.components as unknown as Prisma.InputJsonValue, baselineDelta: v1.combinedZ, modelVersion },
    });
    if (result.band === 'high' && createEvents) {
      // Rules-driven spikes: at most one prompt per day. ML-only highs (a steady, slow drift): at most
      // one per 7 days, so someone who is struggling steadily isn't nudged every single day.
      const mlOnly = v1.band !== 'high';
      const existing = await tx.supportEvent.findFirst({
        where: mlOnly
          ? { userId, trigger: 'high_daily_risk', createdAt: { gte: addDays(new Date(), -7) } }
          : { userId, trigger: 'high_daily_risk', context: { path: ['date'], equals: day } },
      });
      if (!existing) {
        supportEvent = await createSupportEvent(tx, userId, { level: 'extra_support', trigger: 'high_daily_risk' }, { date: day, model: mlOnly ? modelVersion : 'rules-v1' });
      }
    }
  });
  pushSupportBackup(userId, supportEvent);
  return { date: day, score: result.score, band: result.band, supportEvent };
}

/** Recompute today after new data; never let a failure break the write that triggered it. */
export async function recomputeTodaySafe(userId: string) {
  try {
    return await computeDailyRisk(userId);
  } catch (e) {
    console.error('risk recompute failed', e);
    return null;
  }
}
