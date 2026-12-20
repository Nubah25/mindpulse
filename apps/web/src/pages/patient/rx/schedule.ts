/**
 * Schedules on the web: the same timing rules as the server (apps/api/src/lib/rxReminders.ts), used only to show
 * the patient a preview in plain words before they save. The server makes the real reminders.
 * Timing only: doses are text as written and are never computed here.
 */
import type { Schemas } from '../../../api/client';

export type Phase = Schemas['RxPhase'];
export type Slot = 'morning' | 'noon' | 'evening' | 'night' | 'bedtime';
export type Meal = Schemas['RxMeal'];
export type DailyTimes = Schemas['MedicineDailyTimes'];
export type MealOffsets = Schemas['MedicineMealOffsets'];
export type Form = Schemas['RxForm'];
export type Field = Schemas['RxField'];

export const SLOTS: Slot[] = ['morning', 'noon', 'evening', 'night', 'bedtime'];
export const MEALS: Meal[] = ['none', 'before', 'after', 'with', 'empty'];
export const FORMS: Form[] = ['tablet', 'capsule', 'syrup', 'drops', 'injection', 'cream', 'other'];
export const DEFAULT_DAILY: DailyTimes = { wake: '07:30', breakfast: '08:00', lunch: '14:00', dinner: '21:00', bedtime: '23:00' };
export const DEFAULT_OFFSETS: MealOffsets = { before: 30, after: 15 };

/** A complete phase with every field present (the API fills the same defaults). */
export const fullPhase = (p: Partial<Phase> = {}): Required<Phase> => ({
  slots: p.slots ?? {},
  slotTimes: p.slotTimes ?? {},
  times: p.times ?? [],
  meal: p.meal ?? 'none',
  repeat: p.repeat ?? 'daily',
  weekday: p.weekday ?? null,
  duration: p.duration ?? null,
  asNeeded: p.asNeeded ?? false,
});

const mins = (t: string) => Number(t.slice(0, 2)) * 60 + Number(t.slice(3, 5));
const hhmm = (m: number) => {
  const c = Math.min(Math.max(Math.round(m), 0), 23 * 60 + 59);
  return `${String(Math.floor(c / 60)).padStart(2, '0')}:${String(c % 60).padStart(2, '0')}`;
};

/** The clock time of a part of the day from the patient's daily times (same rule as the server). */
export function slotTime(slot: Slot, meal: Meal, daily: DailyTimes, offsets: MealOffsets): string {
  if (slot === 'bedtime') return daily.bedtime;
  if (slot === 'evening') return hhmm(Math.round((mins(daily.lunch) + mins(daily.dinner)) / 2 / 5) * 5);
  const at = mins(slot === 'morning' ? daily.breakfast : slot === 'noon' ? daily.lunch : daily.dinner);
  if (meal === 'before') return hhmm(at - offsets.before);
  if (meal === 'after') return hhmm(at + offsets.after);
  if (meal === 'empty') return slot === 'morning' ? daily.wake : hhmm(at - offsets.before);
  return hhmm(at);
}

/** The clock times of one phase on a day it applies (sorted, unique). */
export function phaseTimes(p: Phase, daily: DailyTimes, offsets: MealOffsets): string[] {
  const f = fullPhase(p);
  if (f.asNeeded) return [];
  if (f.times.length) return [...new Set(f.times)].sort();
  const out = SLOTS.filter((s) => s in f.slots).map((s) => f.slotTimes[s] ?? slotTime(s, f.meal, daily, offsets));
  return [...new Set(out)].sort();
}

const DAY = 86_400_000;
export const addDays = (ymd: string, n: number) => new Date(Date.parse(`${ymd}T00:00:00Z`) + n * DAY).toISOString().slice(0, 10);
export const daysBetween = (a: string, b: string) => Math.round((Date.parse(`${b}T00:00:00Z`) - Date.parse(`${a}T00:00:00Z`)) / DAY);

/** The last day of a phase that starts on `start` (calendar arithmetic, months clamped; same as the server). */
export function phaseEnd(start: string, d: NonNullable<Phase['duration']>): string {
  if (d.unit === 'day') return addDays(start, d.n - 1);
  if (d.unit === 'week') return addDays(start, d.n * 7 - 1);
  const s = new Date(`${start}T00:00:00Z`);
  const y = s.getUTCFullYear(), m = s.getUTCMonth() + d.n, day = s.getUTCDate();
  const last = new Date(Date.UTC(y, m + 1, 0)).getUTCDate();
  return addDays(new Date(Date.UTC(y, m, Math.min(day, last))).toISOString().slice(0, 10), -1);
}

/** Each phase with its first and last day (null = continues). */
export function phaseRanges(phases: Phase[], start: string) {
  const out: { phase: Phase; start: string; end: string | null }[] = [];
  let from = start;
  for (const phase of phases) {
    const end = phase.duration ? phaseEnd(from, phase.duration) : null;
    out.push({ phase, start: from, end });
    if (!end) break;
    from = addDays(end, 1);
  }
  return out;
}

/** How many reminders a schedule sets, or null when it continues. */
export function reminderCount(phases: Phase[], start: string, daily: DailyTimes, offsets: MealOffsets): number | null {
  const ranges = phaseRanges(phases, start);
  if (ranges.some((r) => r.end === null)) return null;
  let n = 0;
  for (const r of ranges) {
    const per = phaseTimes(r.phase, daily, offsets).length;
    const days = daysBetween(r.start, r.end!) + 1;
    const f = fullPhase(r.phase);
    if (f.repeat === 'daily') n += per * days;
    else if (f.repeat === 'alternate') n += per * Math.ceil(days / 2);
    else for (let i = 0; i < days; i++) if (new Date(`${addDays(r.start, i)}T00:00:00Z`).getUTCDay() === f.weekday) n += per;
  }
  return n;
}

/** The last day of the whole schedule, or null when it continues. */
export function endOf(phases: Phase[], start: string): string | null {
  const r = phaseRanges(phases, start);
  return r.length === phases.length ? r[r.length - 1].end : null;
}

/** Does every scheduled time have a dose (on the slot or on the medicine)? The dose is copied, never filled in. */
export const doseMissing = (doseText: string, phases: Phase[]) =>
  !doseText.trim() && phases.some((p) => { const f = fullPhase(p); return f.asNeeded || (f.times.length === 0 && Object.values(f.slots).some((d) => !d?.trim())); });

/** Is a phase complete enough to save? */
export const phaseReady = (p: Phase) => {
  const f = fullPhase(p);
  if (f.asNeeded) return true;
  if (f.times.length === 0 && Object.keys(f.slots).length === 0) return false;
  return f.repeat !== 'weekly' || f.weekday !== null;
};
export const phasesReady = (ps: Phase[] | null): ps is Phase[] =>
  !!ps && ps.length > 0 && ps.every(phaseReady) && ps.slice(0, -1).every((p) => !!p.duration);

/** 12-hour clock with AM/PM by default, in the patient's language. */
export const clock12 = (t: string, lang: string) => {
  const [h, m] = t.split(':').map(Number);
  return new Date(2000, 0, 1, h, m).toLocaleTimeString(lang, { hour: 'numeric', minute: '2-digit', hour12: true });
};
export const dayLabel = (ymd: string, lang: string, withWeekday = true) =>
  new Date(`${ymd}T12:00:00`).toLocaleDateString(lang, { ...(withWeekday && { weekday: 'short' }), day: 'numeric', month: 'short' });

/** The local date today (YYYY-MM-DD) in the browser's zone. */
export const todayYmd = () => {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
};

/** The day an unchecked scan's photo is deleted, when that is 3 days away or less (null otherwise). */
export const photoExpiresSoon = (photoExpiresAt: string | null | undefined, now = Date.now()) =>
  photoExpiresAt && Date.parse(photoExpiresAt) - now <= 3 * 86_400_000 ? photoExpiresAt : null;
