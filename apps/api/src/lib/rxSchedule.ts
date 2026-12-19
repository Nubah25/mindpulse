/**
 * The schedule of one medicine: one or more phases, one after another (a taper is two or more).
 *
 * Timing only. A phase says WHEN doses fall; the dose itself is text copied from the prescription
 * (`slots[slot]`, the medicine's `doseText`) and is never computed, converted or rounded here.
 */
import { z } from 'zod';
import { addDays, dateOnly, ymd } from './time';

export const SLOTS = ['morning', 'noon', 'evening', 'night', 'bedtime'] as const;
export type Slot = (typeof SLOTS)[number];

export const MEALS = ['before', 'after', 'with', 'empty', 'none'] as const;
export type Meal = (typeof MEALS)[number];

export const REPEATS = ['daily', 'alternate', 'weekly'] as const;
export type Repeat = (typeof REPEATS)[number];

export const DURATION_UNITS = ['day', 'week', 'month'] as const;

export const FORMS = ['tablet', 'capsule', 'syrup', 'drops', 'injection', 'cream', 'other'] as const;
export type Form = (typeof FORMS)[number];

const HHMM = /^([01]\d|2[0-3]):[0-5]\d$/;
/** As written, e.g. "1", "½", "১", "2 tsf". Empty: the medicine's own dose text (e.g. "BD" with "1 tablet"). */
const doseToken = z.string().trim().max(40);

export const phaseSchema = z
  .object({
    /** Which parts of the day, each with its dose text as written (e.g. { morning: "1", night: "1" }). */
    slots: z.partialRecord(z.enum(SLOTS), doseToken).default({}),
    /** The patient's own clock time for a slot of this medicine (overrides their daily times). */
    slotTimes: z.partialRecord(z.enum(SLOTS), z.string().regex(HHMM)).default({}),
    /** Exact clock times, for medicines typed in by hand with times. Used instead of slots when set. */
    times: z.array(z.string().regex(HHMM)).max(6).default([]),
    meal: z.enum(MEALS).default('none'),
    repeat: z.enum(REPEATS).default('daily'),
    /** 0 = Sunday … 6 = Saturday; weekly phases only. */
    weekday: z.number().int().min(0).max(6).nullable().default(null),
    /** How long this phase lasts; null = continue (no end date). */
    duration: z.object({ n: z.number().int().min(1).max(366), unit: z.enum(DURATION_UNITS) }).nullable().default(null),
    /** Only when needed: no scheduled reminders (the patient can still log a dose). */
    asNeeded: z.boolean().default(false),
  })
  .superRefine((p, ctx) => {
    const hasWhen = p.asNeeded || p.times.length > 0 || Object.keys(p.slots).length > 0;
    if (!hasWhen) ctx.addIssue({ code: 'custom', message: 'Say when this medicine is taken', path: ['slots'] });
    if (p.repeat === 'weekly' && p.weekday === null && !p.asNeeded) ctx.addIssue({ code: 'custom', message: 'Pick the day of the week', path: ['weekday'] });
  });

export type Phase = z.infer<typeof phaseSchema>;

/** Every phase but the last needs a length, or the next one would never start. */
export const phasesSchema = z
  .array(phaseSchema)
  .min(1)
  .max(6)
  .superRefine((ps, ctx) => {
    ps.slice(0, -1).forEach((p, i) => {
      if (!p.duration) ctx.addIssue({ code: 'custom', message: 'Only the last part of a schedule can continue without an end', path: [i, 'duration'] });
    });
  });

/** A medicine typed in by hand with clock times: one daily phase, no end (how every older medicine was migrated). */
export const phasesFromTimes = (times: string[]): Phase[] => [
  { slots: {}, slotTimes: {}, times: [...new Set(times)].sort(), meal: 'none', repeat: 'daily', weekday: null, duration: null, asNeeded: false },
];

/** The local date a phase of `duration` that starts on `start` ends on (inclusive). Calendar arithmetic only. */
export function phaseEnd(start: string, duration: NonNullable<Phase['duration']>): string {
  const d = dateOnly(start);
  if (duration.unit === 'day') return ymd(addDays(d, duration.n - 1));
  if (duration.unit === 'week') return ymd(addDays(d, duration.n * 7 - 1));
  // Months: the same day number n months later, minus one day (31 Jan + 1 month → 28/29 Feb, clamped).
  const y = d.getUTCFullYear(), m = d.getUTCMonth() + duration.n, day = d.getUTCDate();
  const lastOfTarget = new Date(Date.UTC(y, m + 1, 0)).getUTCDate();
  return ymd(addDays(new Date(Date.UTC(y, m, Math.min(day, lastOfTarget))), -1));
}

/** Each phase with its local start and end dates (end null = continues). */
export function phaseRanges(phases: Phase[], start: string): { phase: Phase; start: string; end: string | null }[] {
  const out: { phase: Phase; start: string; end: string | null }[] = [];
  let from = start;
  for (const phase of phases) {
    const end = phase.duration ? phaseEnd(from, phase.duration) : null;
    out.push({ phase, start: from, end });
    if (!end) break;
    from = ymd(addDays(dateOnly(end), 1));
  }
  return out;
}

/** The medicine's last day (local), or null when it continues. */
export function endDateOf(phases: Phase[], start: string): string | null {
  const r = phaseRanges(phases, start);
  return r.length === phases.length ? r[r.length - 1].end : null;
}

// ───────────── the patient's daily times (timing preferences only) ─────────────

export const dailyTimesSchema = z.object({
  wake: z.string().regex(HHMM),
  breakfast: z.string().regex(HHMM),
  lunch: z.string().regex(HHMM),
  dinner: z.string().regex(HHMM),
  bedtime: z.string().regex(HHMM),
});
export type DailyTimes = z.infer<typeof dailyTimesSchema>;

export const mealOffsetsSchema = z.object({
  /** Minutes before a meal for "before food". */
  before: z.number().int().min(0).max(120),
  /** Minutes after a meal for "after food". */
  after: z.number().int().min(0).max(120),
});
export type MealOffsets = z.infer<typeof mealOffsetsSchema>;

export const DEFAULT_DAILY_TIMES: DailyTimes = { wake: '07:30', breakfast: '08:00', lunch: '14:00', dinner: '21:00', bedtime: '23:00' };
export const DEFAULT_MEAL_OFFSETS: MealOffsets = { before: 30, after: 15 };

/**
 * The patient's saved times, else the defaults. Wake-up and bedtime fall back to what they told us at sign-up
 * (their own times) before the general defaults.
 */
export function dailyTimesOf(p: { medDailyTimes: unknown; wakeTime: string | null; bedtime: string | null } | null): DailyTimes {
  const saved = dailyTimesSchema.safeParse(p?.medDailyTimes);
  if (saved.success) return saved.data;
  const own = (v: string | null | undefined, d: string) => (v && HHMM.test(v) ? v : d);
  return { ...DEFAULT_DAILY_TIMES, wake: own(p?.wakeTime, DEFAULT_DAILY_TIMES.wake), bedtime: own(p?.bedtime, DEFAULT_DAILY_TIMES.bedtime) };
}

export function mealOffsetsOf(p: { medMealOffsets: unknown } | null): MealOffsets {
  const saved = mealOffsetsSchema.safeParse(p?.medMealOffsets);
  return saved.success ? saved.data : DEFAULT_MEAL_OFFSETS;
}

/**
 * True when some scheduled time has no dose text: neither on the medicine nor for that slot.
 * The patient must copy the dose from the prescription; it is never filled in.
 */
export const doseMissing = (doseText: string, phases: Phase[]) =>
  !doseText.trim() && phases.some((p) => p.asNeeded || (p.times.length === 0 && Object.values(p.slots).some((d) => !d?.trim())));
