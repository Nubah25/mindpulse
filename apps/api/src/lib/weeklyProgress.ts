/**
 * Weekly Progress (replaces the daily and weekly check-ins): scoring, trend, pattern flags, next step,
 * safety follow-up and reminder timing. Pure functions; unit-tested.
 *
 * NOT a diagnosis. Five questions about the past 7 days, each 0–3 (higher = more difficulty). The total
 * (0–15) is MindPulse's own tracking score. Only the interest + mood pair (PHQ-2-style) is a validated
 * screen; the validated measure stays the monthly PHQ-9.
 */
import { addDays, localParts, weekdayOf, zonedToUtc } from './time';

export const SCORING_KEY = 'wp-v1';
/** The five scored items, in order. */
export const WP_ITEMS = ['wp_overall', 'wp_sleep', 'wp_interest', 'wp_energy', 'wp_mood'] as const;
export type WpItem = (typeof WP_ITEMS)[number];
export const SLEEP_DETAIL_KEY = 'wp_sleep_detail';
export const SAFETY_KEY = 'wp_safety';
export const SLEEP_CHIPS = ['too_little', 'too_much', 'broken'] as const;
export const SAFETY_ANSWERS = ['no', 'yes', 'declined'] as const;
export type SafetyAnswer = (typeof SAFETY_ANSWERS)[number];

export type Band = 'low' | 'moderate' | 'high';
export type Trend = 'improving' | 'stable' | 'worsening';
export type TrendLabel = Trend | 'first_week' | 'welcome_back';
export type Scores = Record<WpItem, number>;

export const FLAGS = ['core_mood_signs', 'persistent_low_mood', 'sleep_change_pattern', 'energy_function_pattern', 'sustained_high', 'worsening_streak'] as const;
export type Flag = (typeof FLAGS)[number];

const BAND_RANK: Record<Band, number> = { low: 0, moderate: 1, high: 2 };
export const DUE_AFTER_DAYS = 7;
const DAY = 86_400_000;

export function bandOf(total: number): Band {
  return total >= 10 ? 'high' : total >= 5 ? 'moderate' : 'low';
}

export function score(scores: Scores) {
  const total = WP_ITEMS.reduce((s, k) => s + scores[k], 0);
  const coreMoodScore = scores.wp_interest + scores.wp_mood;
  return { total, band: bandOf(total), coreMoodScore };
}

/** §4: the safety follow-up is asked when mood ≥ 2, overall = Poor (3), or the total ≥ 10. */
export function safetyFollowUpNeeded(scores: Scores): boolean {
  return scores.wp_mood >= 2 || scores.wp_overall === 3 || score(scores).total >= 10;
}

/** A completed week, as the rules need it (newest first in history lists). */
export interface WeekRecord {
  submittedAt: Date;
  scoringKey: string;
  total: number;
  band: Band;
  scores: Scores;
  trend: Trend | null;
  flags: string[];
}

/**
 * Trend vs the last completed week with the same scoring key: Improving if the total drops by ≥ 2;
 * Worsening if it rises by ≥ 2 or the band goes up; else Stable. If last week is missing, compare with the
 * most recent week within 3 weeks; otherwise "First week" (never done one) or "Welcome back".
 */
export function trendOf(total: number, band: Band, now: Date, history: WeekRecord[], scoringKey = SCORING_KEY): TrendLabel {
  const same = history.filter((h) => h.scoringKey === scoringKey);
  if (!same.length) return 'first_week';
  const prev = same.find((h) => now.getTime() - h.submittedAt.getTime() <= 21 * DAY);
  if (!prev) return 'welcome_back';
  if (total <= prev.total - 2) return 'improving';
  if (total >= prev.total + 2 || BAND_RANK[band] > BAND_RANK[prev.band]) return 'worsening';
  return 'stable';
}

/** "Consecutive" weeks: the previous completed week is at most 14 days before this one. */
const consecutive = (a: Date, b: Date) => a.getTime() - b.getTime() <= 14 * DAY;

/** §6.2 pattern flags — possible depression-related patterns, never a diagnosis. */
export function flagsOf(current: { submittedAt: Date; scores: Scores; band: Band; trend: TrendLabel; coreMoodScore: number }, history: WeekRecord[], scoringKey = SCORING_KEY): Flag[] {
  const same = history.filter((h) => h.scoringKey === scoringKey);
  const prev = same[0] && consecutive(current.submittedAt, same[0].submittedAt) ? same[0] : null;
  const flags: Flag[] = [];
  const core = current.coreMoodScore >= 3;
  if (core) flags.push('core_mood_signs');
  if (core && prev && prev.scores.wp_interest + prev.scores.wp_mood >= 3) flags.push('persistent_low_mood');
  // "2+ of the last 3 weeks": this week and any completed weeks in the 3 weeks before it.
  const recent = [current.scores, ...same.filter((h) => current.submittedAt.getTime() - h.submittedAt.getTime() < 21 * DAY).slice(0, 2).map((h) => h.scores)];
  if (recent.filter((s) => s.wp_sleep >= 2).length >= 2) flags.push('sleep_change_pattern');
  if (recent.filter((s) => s.wp_energy >= 2).length >= 2) flags.push('energy_function_pattern');
  if (current.band === 'high' && prev?.band === 'high') flags.push('sustained_high');
  if (current.trend === 'worsening' && prev?.trend === 'worsening') flags.push('worsening_streak');
  return flags;
}

export type NextStep = 'encourage' | 'extra_support' | 'professional';

/**
 * §6.3: Low (or improving, without flags) → encouragement; Moderate or any pattern flag → extra support;
 * High, sustained_high, persistent_low_mood or worsening_streak → extra support plus a gentle suggestion to
 * talk to a counselor or doctor. (The safety follow-up in §4 always comes first.)
 */
export function nextStepOf(band: Band, flags: string[]): NextStep {
  if (band === 'high' || ['sustained_high', 'persistent_low_mood', 'worsening_streak'].some((f) => flags.includes(f))) return 'professional';
  if (band === 'moderate' || flags.length) return 'extra_support';
  return 'encourage';
}

/** Which area improved most, and which was hardest, vs last week (same scoring key) — for the result screen. */
export function areasOf(scores: Scores, prev: Scores | null): { hardest: WpItem | null; improved: WpItem | null } {
  const hardest = WP_ITEMS.reduce<WpItem | null>((h, k) => (scores[k] > 0 && (h === null || scores[k] > scores[h]) ? k : h), null);
  if (!prev) return { hardest, improved: null };
  const improved = WP_ITEMS.reduce<WpItem | null>((b, k) => {
    const d = prev[k] - scores[k];
    return d > 0 && (b === null || d > prev[b] - scores[b]) ? k : b;
  }, null);
  return { hardest, improved };
}

// ───────────── Due and reminder timing ─────────────

/** Due 7 days after the last completed Weekly Progress (or onboarding); stays due until done; never stacks. */
export function dueSince(lastCompletedAt: Date | null, onboardedAt: Date): Date {
  return addDays(lastCompletedAt ?? onboardedAt, DUE_AFTER_DAYS);
}

/** The person's chosen weekly moment (day 0 = Sunday, "HH:mm", their time zone) at or after `from`. */
export function nextReminderAt(from: Date, tz: string, day: number, time: string): Date {
  const start = localParts(tz, from).date;
  for (let i = 0; i <= 7; i++) {
    const d = new Date(`${start}T00:00:00.000Z`);
    d.setUTCDate(d.getUTCDate() + i);
    const ymd = d.toISOString().slice(0, 10);
    if (weekdayOf(ymd) !== day) continue;
    const at = zonedToUtc(tz, ymd, time);
    if (at.getTime() >= from.getTime()) return at;
  }
  // Same weekday but the time already passed today → next week.
  return zonedToUtc(tz, new Date(Date.parse(`${start}T00:00:00Z`) + 7 * DAY).toISOString().slice(0, 10), time);
}

/** Quiet hours for the nudge: 22:00–08:00 local. */
export const inQuietHours = (tz: string, at: Date) => {
  const h = localParts(tz, at).hour;
  return h >= 22 || h < 8;
};

export type ReminderAction = 'reminder' | 'nudge' | null;

/**
 * What the reminder job should send now (at most one reminder + one nudge per cycle; never stacks):
 * the reminder at the chosen weekly moment once due; one nudge 24 h later if still not done, outside quiet hours.
 */
export function reminderAction(p: {
  now: Date; due: Date; tz: string; day: number; time: string; lastReminderSentAt: Date | null; nudgeSentAt: Date | null;
}): ReminderAction {
  if (p.now < p.due) return null;
  const reminderSent = p.lastReminderSentAt && p.lastReminderSentAt >= p.due;
  if (!reminderSent) return p.now >= nextReminderAt(p.due, p.tz, p.day, p.time) ? 'reminder' : null;
  const nudgeSent = p.nudgeSentAt && p.nudgeSentAt >= p.due;
  if (nudgeSent) return null;
  if (p.now.getTime() - p.lastReminderSentAt!.getTime() < DAY) return null;
  return inQuietHours(p.tz, p.now) ? null : 'nudge';
}
