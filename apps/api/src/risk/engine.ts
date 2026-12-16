/**
 * Loads a person's data, builds daily features in THEIR time zone, computes the
 * rules-v2 index (plus the ML score) and stores it. High band → extra-support event.
 * No daily check-in data is used any more (Weekly Progress replaced the daily check-in).
 */
import type { Prisma } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { addDays, dateOnly, localParts, ymd } from '../lib/time';
import { isLateNight } from '../scoring';
import { createSupportEvent, pushSupportBackup, type SupportEventDto } from '../lib/support';
import { computeRisk, gamesDayValue, journalStrain, MODEL_VERSION, voiceStrain, type DayFeatures } from './rules';
import { scoreMl } from './ml';

const BASELINE_DAYS = 14;

const avg = (xs: number[]) => (xs.length ? xs.reduce((s, x) => s + x, 0) / xs.length : undefined);

/** Build per-day features for [from, to] (inclusive, local dates). */
async function loadFeatures(userId: string, tz: string, fromYmd: string, toYmd: string) {
  // Pad by a day each side so time-zone shifts can't drop rows.
  const from = addDays(dateOnly(fromYmd), -1);
  const to = addDays(dateOnly(toYmd), 2);
  const [journal, sessions, chatMsgs] = await Promise.all([
    prisma.journalEntry.findMany({
      // A voice note counts on the day it was recorded (it may upload later, from the phone's queue).
      where: { userId, deletedAt: null, OR: [{ createdAt: { gte: from, lt: to } }, { recordedAt: { gte: from, lt: to } }] },
      select: { createdAt: true, recordedAt: true, sentimentScore: true, absolutistCount: true, firstPersonRatio: true, pitchVariability: true, speechRate: true, pauseRatio: true },
    }),
    // 14 more days back, so every day in range has its own play-frequency baseline.
    prisma.gameSession.findMany({
      where: { userId, startedAt: { gte: addDays(from, -BASELINE_DAYS), lt: to } },
      select: { gameId: true, startedAt: true, completed: true, localHour: true, game: { select: { isActive: true } } },
    }),
    prisma.chatMessage.findMany({
      where: { role: 'user', conversation: { userId }, createdAt: { gte: from, lt: to } },
      select: { createdAt: true, riskLevel: true },
    }),
  ]);

  type Bucket = { journal: number[]; voice: number[]; echoes: boolean[]; chat: number; chatFlagged: number; lateNight: number };
  const days = new Map<string, Bucket>();
  const bucket = (at: Date) => {
    const d = localParts(tz, at).date;
    if (!days.has(d)) days.set(d, { journal: [], voice: [], echoes: [], chat: 0, chatFlagged: 0, lateNight: 0 });
    return days.get(d)!;
  };
  for (const j of journal) {
    const at = j.recordedAt ?? j.createdAt;
    const b = bucket(at);
    // Voice notes are never analysed: their text and sound values are null, so they add nothing here (not a
    // zero, which would look like a good day). The weight goes to the signals that do exist that day.
    const js = journalStrain(j);
    if (js !== undefined) b.journal.push(js);
    const vs = voiceStrain(j);
    if (vs !== undefined) b.voice.push(vs);
    if (isLateNight(localParts(tz, at).hour)) b.lateNight++;
  }
  // Voluntary plays per day, counting only games that are still in the Games section (retired ones never count).
  const plays = new Map<string, number>();
  for (const s of sessions) {
    const d = localParts(tz, s.startedAt).date;
    if (s.game.isActive) plays.set(d, (plays.get(d) ?? 0) + 1);
    if (s.startedAt < from) continue; // baseline only
    const b = bucket(s.startedAt);
    if (s.gameId === 'echoes_of_joy') b.echoes.push(s.completed);
    if (isLateNight(s.localHour)) b.lateNight++;
  }
  for (const m of chatMsgs) {
    const b = bucket(m.createdAt);
    // Only the classifier's verdict is used — never the message text.
    if (m.riskLevel) {
      b.chat++;
      if (m.riskLevel === 'concern' || m.riskLevel === 'crisis') b.chatFlagged++;
    }
    if (isLateNight(localParts(tz, m.createdAt).hour)) b.lateNight++;
  }

  const out = new Map<string, { features: DayFeatures }>();
  for (let d = dateOnly(fromYmd); d <= dateOnly(toYmd); d = addDays(d, 1)) {
    const key = ymd(d);
    const b = days.get(key);
    if (!b) {
      out.set(key, { features: {} });
      continue;
    }
    const previous = Array.from({ length: BASELINE_DAYS }, (_, i) => plays.get(ymd(addDays(d, -(i + 1)))) ?? 0);
    const features: DayFeatures = {
      journal: avg(b.journal),
      voice: avg(b.voice),
      games: gamesDayValue(b.echoes, plays.get(key) ?? 0, previous),
      chat: b.chat ? b.chatFlagged / b.chat : undefined,
      // Any activity that day gives a late-night value (usually 0), so a change stands out against the person's own days.
      late_night: Math.min(b.lateNight, 3),
    };
    for (const k of Object.keys(features) as (keyof DayFeatures)[]) if (features[k] === undefined) delete features[k];
    out.set(key, { features });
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
  const feats = await loadFeatures(userId, tz, fromYmd, day);

  const today = feats.get(day)!;
  const history = [...feats.entries()].filter(([d]) => d !== day).map(([, v]) => v.features);
  const rules = computeRisk(today.features, history);
  if (!rules) return null;
  // The ML score can only raise the band the transparent rules gave, never lower it (safety first).
  const ml = scoreMl(today.features, history);
  const useMl = ml !== null && ml.score > rules.score;
  const result = {
    score: useMl ? ml.score : rules.score,
    band: useMl ? ml.band : rules.band,
    components: { ...rules.components, rules: { version: MODEL_VERSION, score: rules.score, band: rules.band }, ...(ml && { ml }) },
  };
  const modelVersion = ml ? ml.version : MODEL_VERSION;

  let supportEvent: SupportEventDto | null = null;
  await prisma.$transaction(async (tx) => {
    await tx.dailyRiskIndex.upsert({
      where: { userId_date: { userId, date: dateOnly(day) } },
      create: { userId, date: dateOnly(day), score: result.score, band: result.band, components: result.components as unknown as Prisma.InputJsonValue, baselineDelta: rules.combinedZ, modelVersion },
      update: { score: result.score, band: result.band, components: result.components as unknown as Prisma.InputJsonValue, baselineDelta: rules.combinedZ, modelVersion },
    });
    if (result.band === 'high' && createEvents) {
      // Rules-driven spikes: at most one prompt per day. ML-only highs (a steady, slow drift): at most
      // one per 7 days, so someone who is struggling steadily isn't nudged every single day.
      const mlOnly = rules.band !== 'high';
      const existing = await tx.supportEvent.findFirst({
        where: mlOnly
          ? { userId, trigger: 'high_daily_risk', createdAt: { gte: addDays(new Date(), -7) } }
          : { userId, trigger: 'high_daily_risk', context: { path: ['date'], equals: day } },
      });
      if (!existing) {
        supportEvent = await createSupportEvent(tx, userId, { level: 'extra_support', trigger: 'high_daily_risk' }, { date: day, model: mlOnly ? modelVersion : MODEL_VERSION });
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
