/**
 * MindPulse scoring rules (spec §7.1, §7.7). Pure functions, no I/O,
 * so every rule is unit-tested in isolation and reused by API + jobs.
 */

export type YesSomeNo = 'yes' | 'some' | 'no';
export type Trend = 'improving' | 'stable' | 'worsening';
export type SupportLevel = 'comfort' | 'extra_support' | 'emergency';

// ───────────── Daily check-in → routine score (0–100) ─────────────

export interface DailyAnswers {
  sleepHours: number; // 0–12
  mood: number; // 1–5 faces
  meals: YesSomeNo;
  activity: YesSomeNo;
  wentOutOrTalked: boolean;
}

/** Hours away from usual sleep at which the sleep component reaches 0. */
export const SLEEP_TOLERANCE_HOURS = 4;

const ysn = (v: YesSomeNo) => (v === 'yes' ? 1 : v === 'some' ? 0.5 : 0);
const clamp = (x: number, lo: number, hi: number) => Math.min(hi, Math.max(lo, x));

export function routineScore(a: DailyAnswers, usualSleepHours = 8) {
  const sleepGap = Math.abs(clamp(a.sleepHours, 0, 12) - usualSleepHours);
  const sleep = 25 * clamp(1 - sleepGap / SLEEP_TOLERANCE_HOURS, 0, 1);
  const mood = 30 * ((clamp(Math.round(a.mood), 1, 5) - 1) / 4);
  const meals = 15 * ysn(a.meals);
  const activity = 15 * ysn(a.activity);
  const contact = a.wentOutOrTalked ? 15 : 0;
  const total = Math.round((sleep + mood + meals + activity + contact) * 10) / 10;
  return { total, components: { sleep, mood, meals, activity, contact } };
}

// ───────────── Weekly check-in (5 items, 0–3 each, total 0–15) ─────────────

export type WeeklyBand = 'low' | 'moderate' | 'high';
const WEEKLY_BAND_RANK: Record<WeeklyBand, number> = { low: 0, moderate: 1, high: 2 };

export function weeklyBand(total: number): WeeklyBand {
  if (total <= 4) return 'low';
  if (total <= 9) return 'moderate';
  return 'high';
}

/** items: [q1..q5] each 0–3. q5 is the safety item. */
export function scoreWeekly(items: number[]) {
  if (items.length !== 5 || items.some((v) => !Number.isInteger(v) || v < 0 || v > 3)) {
    throw new Error('Weekly check-in needs exactly 5 answers, each 0–3');
  }
  const total = items.reduce((s, v) => s + v, 0);
  return { total, band: weeklyBand(total), q5: items[4] };
}

/**
 * Improving: drop ≥ 2. Worsening: rise ≥ 2 OR band goes up. Stable: otherwise (|Δ| ≤ 1).
 * Returns null when there is no previous week to compare with.
 */
export function weeklyTrend(current: number, previous: number | null | undefined): Trend | null {
  if (previous == null) return null;
  const delta = current - previous;
  const bandUp = WEEKLY_BAND_RANK[weeklyBand(current)] > WEEKLY_BAND_RANK[weeklyBand(previous)];
  if (delta >= 2 || bandUp) return 'worsening';
  if (delta <= -2) return 'improving';
  return 'stable';
}

export interface Escalation {
  level: SupportLevel;
  trigger: string;
}

export function weeklyEscalation(
  scored: { total: number; band: WeeklyBand; q5: number },
  trend: Trend | null,
): Escalation | null {
  if (scored.q5 > 0) return { level: 'emergency', trigger: 'weekly_q5' };
  if (scored.band === 'high' || trend === 'worsening') return { level: 'extra_support', trigger: 'weekly_worse' };
  return null;
}

// ───────────── PHQ-9 / GAD-7 ─────────────

export type Phq9Band = 'minimal' | 'mild' | 'moderate' | 'moderately_severe' | 'severe';
export type Gad7Band = 'minimal' | 'mild' | 'moderate' | 'severe';

export function phq9Band(score: number): Phq9Band {
  if (score <= 4) return 'minimal';
  if (score <= 9) return 'mild';
  if (score <= 14) return 'moderate';
  if (score <= 19) return 'moderately_severe';
  return 'severe';
}

export function gad7Band(score: number): Gad7Band {
  if (score <= 4) return 'minimal';
  if (score <= 9) return 'mild';
  if (score <= 14) return 'moderate';
  return 'severe';
}

const PHQ9_RANK: Record<Phq9Band, number> = { minimal: 0, mild: 1, moderate: 2, moderately_severe: 3, severe: 4 };
const GAD7_RANK: Record<Gad7Band, number> = { minimal: 0, mild: 1, moderate: 2, severe: 3 };

function validateItems(items: number[], n: number, label: string) {
  if (items.length !== n || items.some((v) => !Number.isInteger(v) || v < 0 || v > 3)) {
    throw new Error(`${label} needs exactly ${n} answers, each 0–3`);
  }
}

export function scorePhq9(items: number[]) {
  validateItems(items, 9, 'PHQ-9');
  const total = items.reduce((s, v) => s + v, 0);
  return { total, band: phq9Band(total), item9: items[8] };
}

export function scoreGad7(items: number[]) {
  validateItems(items, 7, 'GAD-7');
  const total = items.reduce((s, v) => s + v, 0);
  return { total, band: gad7Band(total) };
}

/** Per-instrument verdict: Improving ≤ −5; Worsening ≥ +5 or band up; else Stable. */
function instrumentVerdict(delta: number, bandUp: boolean): Trend {
  if (delta >= 5 || bandUp) return 'worsening';
  if (delta <= -5) return 'improving';
  return 'stable';
}

/**
 * Monthly verdict compared with the previous assessment (monthly, or the baseline).
 * Combined: Worsening if either instrument worsens; Improving if at least one improves
 * and neither worsens; otherwise Stable.
 */
export function monthlyVerdict(
  current: { phq9: number; gad7: number },
  previous: { phq9: number; gad7: number } | null | undefined,
): { verdict: Trend | null; phq9: Trend | null; gad7: Trend | null } {
  if (!previous) return { verdict: null, phq9: null, gad7: null };
  const phq9 = instrumentVerdict(
    current.phq9 - previous.phq9,
    PHQ9_RANK[phq9Band(current.phq9)] > PHQ9_RANK[phq9Band(previous.phq9)],
  );
  const gad7 = instrumentVerdict(
    current.gad7 - previous.gad7,
    GAD7_RANK[gad7Band(current.gad7)] > GAD7_RANK[gad7Band(previous.gad7)],
  );
  let verdict: Trend = 'stable';
  if (phq9 === 'worsening' || gad7 === 'worsening') verdict = 'worsening';
  else if (phq9 === 'improving' || gad7 === 'improving') verdict = 'improving';
  return { verdict, phq9, gad7 };
}

// ───────────── Sign-up screening: PHQ-4 (PHQ-2 + GAD-2) + PHQ-9 item 9 ─────────────

export type Phq4Band = 'normal' | 'mild' | 'moderate' | 'severe';

/** PHQ-4 total 0–12: 0–2 normal, 3–5 mild, 6–8 moderate, 9–12 severe (Kroenke et al., 2009). */
export function phq4Band(total: number): Phq4Band {
  if (total <= 2) return 'normal';
  if (total <= 5) return 'mild';
  if (total <= 8) return 'moderate';
  return 'severe';
}

/** items: PHQ-9 #1, #2, GAD-7 #1, #2 and PHQ-9 #9 (each 0–3). */
export function scoreBaseline(a: { phq1: number; phq2: number; gad1: number; gad2: number; item9: number }) {
  const all = [a.phq1, a.phq2, a.gad1, a.gad2, a.item9];
  if (all.some((v) => !Number.isInteger(v) || v < 0 || v > 3)) throw new Error('Screening needs 5 answers, each 0–3');
  const phq2 = a.phq1 + a.phq2;
  const gad2 = a.gad1 + a.gad2;
  const total = phq2 + gad2;
  // A PHQ-2 or GAD-2 score of 3+ is the usual "screen positive" cut-off.
  return { phq2, gad2, total, band: phq4Band(total), item9: a.item9, depressionPositive: phq2 >= 3, anxietyPositive: gad2 >= 3 };
}

/** Baseline rule: item 9 > 0, or a severe PHQ-4 (≥ 9) → Emergency Support before home. */
export function baselineEscalation(phq4Total: number, item9: number): Escalation | null {
  if (item9 > 0) return { level: 'emergency', trigger: 'phq9_item9' };
  if (phq4Total >= 9) return { level: 'emergency', trigger: 'severe_baseline' };
  return null;
}

/** Monthly rule: item 9 > 0 → Emergency; Worsening → extra support. */
export function monthlyEscalation(item9: number, verdict: Trend | null): Escalation | null {
  if (item9 > 0) return { level: 'emergency', trigger: 'phq9_item9' };
  if (verdict === 'worsening') return { level: 'extra_support', trigger: 'weekly_worse' };
  return null;
}

// ───────────── Daily risk index bands & soft labels ─────────────

export type RiskBand = 'low' | 'moderate' | 'high';

export function riskBand(score: number): RiskBand {
  if (score < 40) return 'low';
  if (score < 70) return 'moderate';
  return 'high';
}

/** What the patient sees — never a raw score. */
export function softLabel(band: RiskBand): string {
  return band === 'high' ? 'a tougher day' : band === 'moderate' ? 'steady' : 'a good stretch';
}

/** 1–4 AM local time is "late night" for Safe Box / distress rules. */
export function isLateNight(localHour: number) {
  return localHour >= 1 && localHour < 4;
}
