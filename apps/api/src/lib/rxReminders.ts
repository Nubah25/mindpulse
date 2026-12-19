/**
 * Turns a medicine's schedule into dose times on given days, and the two gentle prompts
 * ("Last day of … tomorrow", "Still taking …?"). Pure functions: no database, no clock.
 *
 * Timing only. The dose on each reminder is the text copied from the prescription (the slot's own
 * dose, else the medicine's doseText); it is never computed, converted, rounded or filled in.
 */
import type { Prisma } from '@prisma/client';
import { addDays, dateOnly, localParts, weekdayOf, ymd } from './time';
import {
  dailyTimesOf, mealOffsetsOf, phaseRanges, phasesFromTimes, phasesSchema, SLOTS,
  type DailyTimes, type Meal, type MealOffsets, type Phase, type Slot,
} from './rxSchedule';

export interface TimingPrefs {
  daily: DailyTimes;
  offsets: MealOffsets;
}

export const prefsOf = (p: { medDailyTimes: unknown; medMealOffsets: unknown; wakeTime: string | null; bedtime: string | null } | null): TimingPrefs => ({
  daily: dailyTimesOf(p),
  offsets: mealOffsetsOf(p),
});

/** What a schedule needs from a user_prescriptions row. */
export interface RxForSchedule {
  phases: Prisma.JsonValue | null;
  schedule: Prisma.JsonValue;
  doseText: string;
  startDate: Date | null;
  endDate: Date | null;
  createdAt: Date;
}

export interface ScheduledDose {
  /** Local HH:mm. */
  time: string;
  /** As written: the slot's dose, else the medicine's. Two slots at the same minute are joined with " + ". */
  doseText: string;
  meal: Meal;
  slots: Slot[];
}

const mins = (t: string) => Number(t.slice(0, 2)) * 60 + Number(t.slice(3, 5));
const hhmm = (m: number) => {
  const c = Math.min(Math.max(Math.round(m), 0), 23 * 60 + 59); // stays on the same day
  return `${String(Math.floor(c / 60)).padStart(2, '0')}:${String(c % 60).padStart(2, '0')}`;
};

/**
 * The clock time of a part of the day, from the patient's own daily times:
 * before food = meal − offset, after food = meal + offset, with food / not said = the meal,
 * empty stomach = wake-up for the morning (else before that meal), bedtime = bedtime.
 * Evening has no meal of its own: halfway between lunch and dinner, to the nearest 5 minutes.
 */
export function slotTime(slot: Slot, meal: Meal, { daily, offsets }: TimingPrefs): string {
  if (slot === 'bedtime') return daily.bedtime;
  if (slot === 'evening') return hhmm(Math.round((mins(daily.lunch) + mins(daily.dinner)) / 2 / 5) * 5);
  const at = mins(slot === 'morning' ? daily.breakfast : slot === 'noon' ? daily.lunch : daily.dinner);
  if (meal === 'before') return hhmm(at - offsets.before);
  if (meal === 'after') return hhmm(at + offsets.after);
  if (meal === 'empty') return slot === 'morning' ? daily.wake : hhmm(at - offsets.before);
  return hhmm(at);
}

/** The stored phases, or (for a row from before phases existed) one daily phase at its reminder times. */
export function phasesOf(rx: Pick<RxForSchedule, 'phases' | 'schedule'>): Phase[] {
  const parsed = phasesSchema.safeParse(rx.phases);
  if (parsed.success) return parsed.data;
  return phasesFromTimes(((rx.schedule ?? {}) as { times?: string[] }).times ?? []);
}

/** The medicine's first day (local): its start date, else the day it was added. */
export const startOf = (rx: Pick<RxForSchedule, 'startDate' | 'createdAt'>, tz: string) => (rx.startDate ? ymd(rx.startDate) : localParts(tz, rx.createdAt).date);

const daysBetween = (a: string, b: string) => Math.round((dateOnly(b).getTime() - dateOnly(a).getTime()) / 86_400_000);

/** The doses of one medicine on one local date, in time order. Status (paused, stopped) is the caller's business. */
export function dosesOn(rx: RxForSchedule, date: string, start: string, prefs: TimingPrefs): ScheduledDose[] {
  if (date < start || (rx.endDate && date > ymd(rx.endDate))) return [];
  const range = phaseRanges(phasesOf(rx), start).find((r) => r.start <= date && (r.end === null || date <= r.end));
  if (!range) return [];
  const p = range.phase;
  if (p.asNeeded) return [];
  if (p.repeat === 'alternate' && daysBetween(range.start, date) % 2 !== 0) return [];
  if (p.repeat === 'weekly' && weekdayOf(date) !== p.weekday) return [];

  const byTime = new Map<string, ScheduledDose>();
  const add = (time: string, doseText: string, slot: Slot | null) => {
    const had = byTime.get(time);
    if (!had) return void byTime.set(time, { time, doseText, meal: p.meal, slots: slot ? [slot] : [] });
    if (doseText && had.doseText !== doseText) had.doseText = had.doseText ? `${had.doseText} + ${doseText}` : doseText;
    if (slot) had.slots.push(slot);
  };
  if (p.times.length) for (const t of p.times) add(t, rx.doseText, null);
  else
    for (const slot of SLOTS) {
      if (!(slot in p.slots)) continue;
      add(p.slotTimes[slot] ?? slotTime(slot, p.meal, prefs), p.slots[slot]?.trim() || rx.doseText, slot);
    }
  return [...byTime.values()].sort((a, b) => a.time.localeCompare(b.time));
}

/** The dose a reminder at this local date and time stands for (falls back to the medicine's own dose text). */
export function doseAt(rx: RxForSchedule, date: string, time: string, start: string, prefs: TimingPrefs): { doseText: string; meal: Meal | null } {
  const d = dosesOn(rx, date, start, prefs).find((x) => x.time === time);
  return d ? { doseText: d.doseText, meal: d.meal } : { doseText: rx.doseText, meal: null };
}

export type PromptKind = 'last_day_tomorrow' | 'still_taking';
export const STILL_TAKING_EVERY_DAYS = 30;

/**
 * The prompts due between two local dates (inclusive): the day before a course ends, and every 30 days
 * from the start for a medicine that continues. Nothing for a one-day course.
 */
export function promptsBetween(rx: Pick<RxForSchedule, 'endDate'>, start: string, from: string, to: string): { kind: PromptKind; date: string }[] {
  const out: { kind: PromptKind; date: string }[] = [];
  if (rx.endDate) {
    const d = ymd(addDays(rx.endDate, -1));
    if (d >= start && d >= from && d <= to) out.push({ kind: 'last_day_tomorrow', date: d });
    return out;
  }
  const first = Math.max(1, Math.ceil(daysBetween(start, from) / STILL_TAKING_EVERY_DAYS));
  for (let k = first; ; k++) {
    const d = ymd(addDays(dateOnly(start), k * STILL_TAKING_EVERY_DAYS));
    if (d > to) break;
    if (d >= from) out.push({ kind: 'still_taking', date: d });
  }
  return out;
}

/** When a prompt shows: 10:00 local, or the patient's wake-up time if that is later. */
export const promptTime = ({ daily }: TimingPrefs) => (mins(daily.wake) > 10 * 60 ? daily.wake : '10:00');
