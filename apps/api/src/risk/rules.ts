/**
 * Daily risk index v1 — transparent rules (spec §7.7). Pure functions only.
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

export const WEIGHTS = { routine: 0.25, mood: 0.2, journal: 0.2, voice: 0.1, games: 0.15, sleep: 0.1 } as const;
export type Component = keyof typeof WEIGHTS;
export type DayFeatures = Partial<Record<Component, number>>;

/** Used when there are fewer than MIN_BASELINE_DAYS of history for a component. */
export const REFERENCE: Record<Component, { neutral: number; scale: number }> = {
  routine: { neutral: 35, scale: 20 }, // 100 − routine score
  mood: { neutral: 1.5, scale: 1 }, // 5 − mood (0..4)
  journal: { neutral: 0, scale: 0.6 },
  voice: { neutral: 0, scale: 0.5 },
  games: { neutral: 0.3, scale: 0.25 },
  sleep: { neutral: 1, scale: 1.5 }, // hours off usual + late-night activity
};

export const MIN_BASELINE_DAYS = 4;
const SD_FLOOR_FRACTION = 0.5; // of the reference scale, so a very regular fortnight doesn't make small changes look extreme
const Z_CAP = 3;
export const MISSED_CHECKIN_Z = 0.3; // a missed check-in is a signal, never a penalty
export const MODEL_VERSION = 'rules-v1';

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
  components: Partial<Record<Component, { value: number; z: number; weight: number; basis: 'personal' | 'reference' }>> & {
    missedCheckin?: boolean;
  };
}

/** Returns null when there is no data at all for the day. */
export function computeRisk(today: DayFeatures, history: DayFeatures[], opts: { missedCheckin: boolean }): RiskResult | null {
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
  if (opts.missedCheckin && !components.routine) {
    // A missed check-in stands in for the routine component as a mild signal (spec: signal, never a penalty).
    components.missedCheckin = true;
    wSum += WEIGHTS.routine;
    zSum += WEIGHTS.routine * MISSED_CHECKIN_Z;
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

/** Per-session game strain in roughly 0..1 using whichever metrics the game logs. */
export function gameStrain(gameId: string, completed: boolean, m: Record<string, unknown>) {
  const n = (k: string) => (typeof m[k] === 'number' ? (m[k] as number) : undefined);
  const parts: number[] = [completed ? 0 : 1];
  switch (gameId) {
    case 'thought_cloud_sorter': {
      const bias = n('negativeBiasRatio');
      if (bias !== undefined) parts.push(clamp((bias - 0.8) / 0.8, 0, 1));
      break;
    }
    case 'echo_dialogue': {
      const s = n('selfBlameShare');
      if (s !== undefined) parts.push(s);
      break;
    }
    case 'perspective_lens': {
      const d = n('delta');
      if (d !== undefined) parts.push(clamp((d + 35) / 35, 0, 1)); // smaller drop = less relief
      break;
    }
    case 'grounding_54321': {
      const sdMs = n('interTapStdMs');
      if (sdMs !== undefined) parts.push(clamp((sdMs - 400) / 1200, 0, 1));
      break;
    }
    case 'breathsync': {
      const j = n('holdErrorStd');
      if (j !== undefined) parts.push(clamp((j - 0.2) / 0.6, 0, 1));
      break;
    }
    case 'gratitude_constellation': {
      const lat = n('firstTagLatencyMs');
      if (lat !== undefined) parts.push(clamp((lat - 2500) / 8000, 0, 1));
      break;
    }
    case 'tiny_steps_garden': {
      const q = n('questsDone');
      if (q !== undefined) parts.push(clamp((3 - q) / 3, 0, 1));
      break;
    }
  }
  return parts.reduce((s, x) => s + x, 0) / parts.length;
}

export function softLabelFor(band: RiskBand) {
  return band === 'high' ? 'a tougher day' : band === 'moderate' ? 'steady' : 'a good stretch';
}

export function nextStepFor(band: RiskBand) {
  return band === 'high'
    ? 'Be gentle with yourself today. A short breathing exercise or your Safe Box might help, and support is always here.'
    : band === 'moderate'
      ? 'A short walk, a glass of water or a few minutes of BreathSync can help keep things steady.'
      : 'Keep doing what is working — maybe note one good thing in your journal.';
}
