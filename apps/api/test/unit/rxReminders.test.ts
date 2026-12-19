import { describe, expect, it } from 'vitest';
import { parseLine } from '../../src/lib/rxParser';
import { DEFAULT_DAILY_TIMES, DEFAULT_MEAL_OFFSETS, endDateOf, phasesFromTimes, phasesSchema, type Phase } from '../../src/lib/rxSchedule';
import { doseAt, dosesOn, promptsBetween, promptTime, slotTime, type RxForSchedule, type TimingPrefs } from '../../src/lib/rxReminders';
import { addDays, dateOnly, ymd } from '../../src/lib/time';

const prefs: TimingPrefs = { daily: DEFAULT_DAILY_TIMES, offsets: DEFAULT_MEAL_OFFSETS };
const START = '2026-12-20'; // a Sunday

/** A medicine as stored after confirming, with its end date derived from the phases. */
const rx = (phases: Partial<Phase>[], doseText = '', start = START): RxForSchedule => {
  const ps = phasesSchema.parse(phases);
  const end = endDateOf(ps, start);
  return { phases: ps, schedule: { times: [] }, doseText, startDate: dateOnly(start), endDate: end ? dateOnly(end) : null, createdAt: new Date(`${start}T03:00:00Z`) };
};
const day = (n: number) => ymd(addDays(dateOnly(START), n));
const times = (r: RxForSchedule, date: string, p = prefs) => dosesOn(r, date, START, p).map((d) => d.time);
/** Every dose from the start for `days` days, as "date time dose". */
const all = (r: RxForSchedule, days: number) =>
  Array.from({ length: days }, (_, i) => day(i)).flatMap((d) => dosesOn(r, d, START, prefs).map((x) => `${d} ${x.time} ${x.doseText}`));

describe('slot times from the patient’s daily times (timing only)', () => {
  it('before food = meal − 30, after food = meal + 15, with food / not said = the meal', () => {
    expect(slotTime('morning', 'before', prefs)).toBe('07:30');
    expect(slotTime('morning', 'after', prefs)).toBe('08:15');
    expect(slotTime('morning', 'with', prefs)).toBe('08:00');
    expect(slotTime('morning', 'none', prefs)).toBe('08:00');
    expect(slotTime('noon', 'before', prefs)).toBe('13:30');
    expect(slotTime('night', 'after', prefs)).toBe('21:15');
  });

  it('empty stomach = wake-up in the morning; bedtime = bedtime whatever the meal; evening = halfway lunch → dinner', () => {
    expect(slotTime('morning', 'empty', prefs)).toBe('07:30');
    expect(slotTime('night', 'empty', prefs)).toBe('20:30');
    expect(slotTime('bedtime', 'after', prefs)).toBe('23:00');
    expect(slotTime('evening', 'none', prefs)).toBe('17:30');
  });

  it('follows the patient’s own times and offsets, and never leaves the day', () => {
    const mine: TimingPrefs = { daily: { ...DEFAULT_DAILY_TIMES, breakfast: '00:10', dinner: '23:50' }, offsets: { before: 45, after: 20 } };
    expect(slotTime('morning', 'before', mine)).toBe('00:00');
    expect(slotTime('night', 'after', mine)).toBe('23:59');
    expect(slotTime('noon', 'before', mine)).toBe('13:15');
  });
});

describe('doses from phases', () => {
  it('1+0+1 for 7 days: morning and night, exactly 7 days, then nothing', () => {
    const r = rx(parseLine({ name: 'Tab. A', dose: '1', frequency: '1+0+1', duration: '7 days' }).phases!);
    expect(ymd(r.endDate!)).toBe(day(6));
    const doses = all(r, 10);
    expect(doses).toHaveLength(14);
    expect(doses[0]).toBe(`${START} 08:00 1`);
    expect(doses[1]).toBe(`${START} 21:00 1`);
    expect(doses.at(-1)).toBe(`${day(6)} 21:00 1`);
    expect(times(r, day(7))).toEqual([]);
    expect(times(r, day(-1))).toEqual([]); // nothing before the start
  });

  it('0+0+1 continue: every night with no end', () => {
    const r = rx(parseLine({ name: 'Tab. B', dose: '1', frequency: '0+0+1', duration: 'continue' }).phases!);
    expect(r.endDate).toBeNull();
    expect(times(r, START)).toEqual(['21:00']);
    expect(times(r, day(400))).toEqual(['21:00']);
  });

  it('0+0+1 শোবার আগে: at bedtime', () => {
    const r = rx(parseLine({ name: 'Tab. C', dose: '১', frequency: '০+০+১', instructions: 'শোবার আগে', duration: '১ মাস' }).phases!);
    expect(dosesOn(r, START, START, prefs)).toEqual([{ time: '23:00', doseText: '১', meal: 'none', slots: ['bedtime'] }]);
  });

  it('before food moves each dose 30 minutes before its meal', () => {
    const r = rx(parseLine({ name: 'Cap. D', dose: '1', frequency: '1+1+1', meal: 'খাবার আগে', duration: '5 days' }).phases!);
    expect(times(r, START)).toEqual(['07:30', '13:30', '20:30']);
  });

  it('every other day: day 1, 3, 5 … counted from the start', () => {
    const r = rx([{ slots: { morning: '1' }, repeat: 'alternate', duration: { n: 10, unit: 'day' } }]);
    expect(Array.from({ length: 12 }, (_, i) => times(r, day(i)).length)).toEqual([1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 0, 0]);
  });

  it('weekly: only on its weekday', () => {
    const r = rx([{ slots: { morning: '1' }, repeat: 'weekly', weekday: 5, duration: { n: 4, unit: 'week' } }]); // Fridays
    const days = Array.from({ length: 28 }, (_, i) => day(i)).filter((d) => times(r, d).length);
    expect(days).toEqual(['2026-12-25', '2027-01-01', '2027-01-08', '2027-01-15']);
  });

  it('a taper: 1+0+1 for 7 days, then 0+0+1 for 7 days, then nothing', () => {
    const r = rx(parseLine({ name: 'Tab. E', dose: '1', frequency: '1+0+1 x 7 days then 0+0+1 x 7 days' }).phases!);
    expect(times(r, day(0))).toEqual(['08:00', '21:00']);
    expect(times(r, day(6))).toEqual(['08:00', '21:00']);
    expect(times(r, day(7))).toEqual(['21:00']);
    expect(times(r, day(13))).toEqual(['21:00']);
    expect(times(r, day(14))).toEqual([]);
  });

  it('the dose is the text as written, per slot; an empty slot uses the medicine’s dose text; nothing is added', () => {
    const r = rx([{ slots: { morning: '½', night: '' }, duration: { n: 3, unit: 'day' } }], '1 tablet');
    expect(dosesOn(r, START, START, prefs).map((d) => d.doseText)).toEqual(['½', '1 tablet']);
  });

  it('only when needed: no reminders at all', () => {
    expect(times(rx([{ asNeeded: true }], '1'), START)).toEqual([]);
  });

  it('a time set for this medicine wins over the daily times', () => {
    const r = rx([{ slots: { morning: '1', night: '1' }, slotTimes: { night: '22:30' }, duration: null }]);
    expect(times(r, START)).toEqual(['08:00', '22:30']);
  });

  it('two slots at the same minute become one dose, both doses kept as written', () => {
    const r = rx([{ slots: { night: '1', bedtime: '2' }, slotTimes: { night: '23:00' } }]);
    expect(dosesOn(r, START, START, prefs)).toEqual([{ time: '23:00', doseText: '1 + 2', meal: 'none', slots: ['night', 'bedtime'] }]);
  });

  it('a medicine typed in with clock times: those times every day, with its own dose', () => {
    const r = rx(phasesFromTimes(['20:00', '08:00']), '50 mg');
    expect(dosesOn(r, day(100), START, prefs).map((d) => `${d.time} ${d.doseText}`)).toEqual(['08:00 50 mg', '20:00 50 mg']);
  });

  it('a row from before phases existed uses its stored reminder times', () => {
    const legacy: RxForSchedule = { phases: null, schedule: { times: ['09:00'] }, doseText: '1', startDate: null, endDate: null, createdAt: new Date() };
    expect(dosesOn(legacy, START, START, prefs).map((d) => d.time)).toEqual(['09:00']);
  });

  it('new daily times move the doses; the dose text does not change', () => {
    const r = rx([{ slots: { morning: '1' }, meal: 'after' }], '');
    const late: TimingPrefs = { ...prefs, daily: { ...prefs.daily, breakfast: '10:00' } };
    expect(dosesOn(r, START, START, late)).toEqual([{ time: '10:15', doseText: '1', meal: 'after', slots: ['morning'] }]);
  });

  it('doseAt finds the dose behind a reminder, or falls back to the medicine’s dose text', () => {
    const r = rx([{ slots: { morning: '½', night: '1' } }], '10 mg');
    expect(doseAt(r, START, '21:00', START, prefs)).toEqual({ doseText: '1', meal: 'none' });
    expect(doseAt(r, START, '12:34', START, prefs)).toEqual({ doseText: '10 mg', meal: null });
  });
});

describe('prompts', () => {
  it('the day before a course ends: “Last day of … tomorrow”, once', () => {
    const r = rx([{ slots: { morning: '1' }, duration: { n: 7, unit: 'day' } }]);
    expect(promptsBetween(r, START, START, day(30))).toEqual([{ kind: 'last_day_tomorrow', date: day(5) }]);
    expect(promptsBetween(r, START, day(6), day(30))).toEqual([]);
  });

  it('a one-day course gets no “last day” prompt', () => {
    const r = rx([{ slots: { morning: '1' }, duration: { n: 1, unit: 'day' } }]);
    expect(promptsBetween(r, START, day(-5), day(5))).toEqual([]);
  });

  it('a medicine that continues: “Still taking …?” every 30 days from the start, never on day 0', () => {
    const r = rx([{ slots: { night: '1' } }]);
    expect(promptsBetween(r, START, START, day(29))).toEqual([]);
    expect(promptsBetween(r, START, START, day(95)).map((p) => p.date)).toEqual([day(30), day(60), day(90)]);
    expect(promptsBetween(r, START, day(61), day(120)).map((p) => p.date)).toEqual([day(90), day(120)]);
  });

  it('prompts show at 10:00, or at wake-up when that is later', () => {
    expect(promptTime(prefs)).toBe('10:00');
    expect(promptTime({ ...prefs, daily: { ...prefs.daily, wake: '11:15' } })).toBe('11:15');
  });
});
