/**
 * Daily risk index v2 — transparent rules (spec §7.7). Pure functions only.
 *
 * v2 (December 2026): the daily check-in was removed (Weekly Progress replaced it), so the routine and
 * mood components and the "missed check-in" signal are gone. The index runs on the signals that remain:
 * journal tone, voice, games, chat (the share of messages the safety classifier marked concern/crisis)
 * and late-night activity — re-weighted to sum to 1.
 *
 * Games revamp (December 2026): the old games and their per-game formulas are gone. The games component is
 * now (see gamesDayValue) Echoes of Joy as before (not finishing = strain) plus how much the person's
 * voluntary play dropped below their own 14-day habit. The new games' other metrics are logged only, for
 * the AI team to study; retired games never count (so the revamp itself can't look like a drop).
 *
 * Each component is a daily "strain" value where HIGHER = more strain. Today's
 * value is turned into a z-score against the person's own previous 14 days
 * (never compared with other people). Components are combined with fixed
 * weights (re-normalised over those available), then mapped to 0–100:
 *     score = 30 + 20 × z   (clamped)
 * so a typical day for this person ≈ 30 (low), one SD worse ≈ 50 (moderate),
 * two SD worse ≈ 70 (high). With too little history, a fixed reference is used.
 */
import { riskBand, type RiskBand } from '../scoring';

export const WEIGHTS = { journal: 0.3, voice: 0.15, games: 0.25, chat: 0.15, late_night: 0.15 } as const;
export type Component = keyof typeof WEIGHTS;
export type DayFeatures = Partial<Record<Component, number>>;

/** Used when there are fewer than MIN_BASELINE_DAYS of history for a component. */
export const REFERENCE: Record<Component, { neutral: number; scale: number }> = {
  journal: { neutral: 0, scale: 0.6 },
  voice: { neutral: 0, scale: 0.5 },
  games: { neutral: 0.3, scale: 0.25 },
  chat: { neutral: 0.05, scale: 0.25 }, // share of the day's messages marked concern/crisis
  late_night: { neutral: 0.2, scale: 0.8 }, // activities between 01:00 and 04:00, 0–3
};

export const MIN_BASELINE_DAYS = 4;
const SD_FLOOR_FRACTION = 0.5; // of the reference scale, so a very regular fortnight doesn't make small changes look extreme
const Z_CAP = 3;
export const MODEL_VERSION = 'rules-v2';

const mean = (xs: number[]) => xs.reduce((s, x) => s + x, 0) / xs.length;
const sd = (xs: number[]) => {
  const m = mean(xs);
  return Math.sqrt(xs.reduce((s, x) => s + (x - m) ** 2, 0) / Math.max(1, xs.length - 1));
};
const clamp = (x: number, lo: number, hi: number) => Math.min(hi, Math.max(lo, x));

export function componentZ(component: Component, today: number, history: number[]) {
  const ref = REFERENCE[component];
  if (history.length < MIN_BASELINE_DAYS) {
    return { z: clamp((today - ref.neutral) / ref.scale, -Z_CAP, Z_CAP), basis: 'reference' as const };
  }
  const s = Math.max(sd(history), ref.scale * SD_FLOOR_FRACTION);
  return { z: clamp((today - mean(history)) / s, -Z_CAP, Z_CAP), basis: 'personal' as const };
}

export interface RiskResult {
  score: number;
  band: RiskBand;
  combinedZ: number;
  components: Partial<Record<Component, { value: number; z: number; weight: number; basis: 'personal' | 'reference' }>>;
}

/** Returns null when there is no data at all for the day. */
export function computeRisk(today: DayFeatures, history: DayFeatures[]): RiskResult | null {
  const components: RiskResult['components'] = {};
  let wSum = 0;
  let zSum = 0;
  for (const c of Object.keys(WEIGHTS) as Component[]) {
    const v = today[c];
    if (v === undefined || !Number.isFinite(v)) continue;
    const hist = history.map((h) => h[c]).filter((x): x is number => x !== undefined && Number.isFinite(x));
    const { z, basis } = componentZ(c, v, hist);
    components[c] = { value: round(v), z: round(z), weight: WEIGHTS[c], basis };
    wSum += WEIGHTS[c];
    zSum += WEIGHTS[c] * z;
  }
  if (wSum === 0) return null;
  const combinedZ = zSum / wSum;
  const score = Math.round(clamp(30 + 20 * combinedZ, 0, 100));
  return { score, band: riskBand(score), combinedZ: round(combinedZ), components };
}

const round = (x: number) => Math.round(x * 1000) / 1000;

// ───────────── feature extraction helpers (pure) ─────────────

export function journalStrain(e: { sentimentScore: number | null; absolutistCount: number | null; firstPersonRatio: number | null }) {
  if (e.sentimentScore == null) return undefined;
  return -e.sentimentScore + 0.25 * (e.absolutistCount ?? 0) + 2 * ((e.firstPersonRatio ?? 0.08) - 0.08);
}

export function voiceStrain(e: { pitchVariability: number | null; speechRate: number | null; pauseRatio: number | null }) {
  if (e.pitchVariability == null && e.pauseRatio == null && e.speechRate == null) return undefined;
  // Flat pitch, slow speech and long pauses all point the same way.
  return (e.pauseRatio ?? 0.25) - 0.25 - ((e.pitchVariability ?? 30) - 30) / 60 - ((e.speechRate ?? 3.5) - 3.5) / 4;
}

/** Echoes of Joy, as before the revamp: not finishing a session counts as strain. */
export const echoesStrain = (completed: boolean): number => (completed ? 0 : 1);

/**
 * Voluntary play against the person's own habit: how far today's plays fall below their average over the
 * previous 14 days (0 = as usual or more, 1 = none at all). Only once there is a habit — play on at least
 * MIN_BASELINE_DAYS of those days — otherwise undefined (no signal, never a penalty).
 */
export function playDropStrain(playsToday: number, previousDays: number[]) {
  if (previousDays.filter((n) => n > 0).length < MIN_BASELINE_DAYS) return undefined;
  const usual = previousDays.reduce((s, n) => s + n, 0) / previousDays.length;
  return usual > 0 ? clamp((usual - playsToday) / usual, 0, 1) : undefined;
}

/**
 * A day's games value: each Echoes of Joy session (completion) plus the play-frequency drop. Computed only on
 * days with some app activity, so a day nobody used the app is still "no data". Must match
 * `games_day_value` in apps/ai/app/features.py.
 */
export function gamesDayValue(echoesCompleted: boolean[], playsToday: number, previousDays: number[]) {
  const parts: number[] = echoesCompleted.map(echoesStrain);
  const drop = playDropStrain(playsToday, previousDays);
  if (drop !== undefined) parts.push(drop);
  return parts.length ? round(parts.reduce((s, x) => s + x, 0) / parts.length) : undefined;
}

export function softLabelFor(band: RiskBand) {
  return band === 'high' ? 'a tougher day' : band === 'moderate' ? 'steady' : 'a good stretch';
}

export function nextStepFor(band: RiskBand) {
  return band === 'high'
    ? 'Be gentle with yourself today. A short breathing exercise or your Safe Box might help, and support is always here.'
    : band === 'moderate'
      ? 'A short walk, a glass of water or a few quiet minutes with a calming game can help keep things steady.'
      : 'Keep doing what is working — maybe note one good thing in your journal.';
}
