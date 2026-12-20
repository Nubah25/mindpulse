import { describe, expect, it } from 'vitest';
import { parseForm, parseLine, type WrittenLine } from '../../src/lib/rxParser';
import { endDateOf, phaseEnd, phaseRanges, phasesFromTimes, phasesSchema, type Phase } from '../../src/lib/rxSchedule';

const line = (l: WrittenLine) => parseLine({ name: 'Tab. A', dose: '1', duration: '7 days', ...l });
const one = (l: WrittenLine) => {
  const r = line(l);
  expect(r.phases, JSON.stringify(r)).not.toBeNull();
  expect(r.phases).toHaveLength(1);
  return { ...r, phase: r.phases![0] };
};

describe('rx parser: morning + noon + night patterns (§2)', () => {
  it.each([
    ['1+0+1', { morning: '1', night: '1' }],
    ['১+০+১', { morning: '১', night: '১' }], // Bangla digits, kept as written
    ['1-0-1', { morning: '1', night: '1' }],
    ['1 + 0 + 1', { morning: '1', night: '1' }],
    ['1+1+1', { morning: '1', noon: '1', night: '1' }],
    ['০+০+১', { night: '১' }],
    ['0+0+1', { night: '1' }],
    ['½+0+½', { morning: '½', night: '½' }],
    ['1/2+0+1/2', { morning: '1/2', night: '1/2' }],
    ['1½+0+1', { morning: '1½', night: '1' }],
    ['১+১+১+১', { morning: '১', noon: '১', evening: '১', night: '১' }],
    ['1+1+1+1', { morning: '1', noon: '1', evening: '1', night: '1' }],
    ['2+0+2', { morning: '2', night: '2' }],
    ['1+1', { morning: '1', night: '1' }],
  ])('%s', (frequency, slots) => {
    const { phase, flags } = one({ frequency });
    expect(phase.slots).toEqual(slots);
    expect(phase.asNeeded).toBe(false);
    expect(phase.repeat).toBe('daily');
    expect(flags).not.toContain('frequency');
  });

  it('the dose is never changed: "½" stays "½", "১" stays "১", and the dose text is not touched', () => {
    const r = line({ frequency: '½+০+½', dose: 'আধা ট্যাবলেট' });
    expect(r.phases![0].slots).toEqual({ morning: '½', night: '½' });
  });

  it('all zeros is not a schedule: flagged, nothing invented', () => {
    const r = line({ frequency: '0+0+0' });
    expect(r.phases).toBeNull();
    expect(r.flags).toContain('frequency');
  });
});

describe('rx parser: times a day in words', () => {
  it.each([
    ['OD', ['morning']],
    ['once daily', ['morning']],
    ['BD', ['morning', 'night']],
    ['b.i.d.', ['morning', 'night']],
    ['TDS', ['morning', 'noon', 'night']],
    ['QDS', ['morning', 'noon', 'evening', 'night']],
    ['দিনে ২ বার', ['morning', 'night']],
    ['দিনে ৩ বার', ['morning', 'noon', 'night']],
    ['3 times a day', ['morning', 'noon', 'night']],
  ])('%s', (frequency, slots) => {
    const { phase, flags } = one({ frequency, dose: '1 tablet' });
    expect(Object.keys(phase.slots)).toEqual(slots);
    expect(Object.values(phase.slots).every((d) => d === '')).toBe(true); // the dose is the written "1 tablet"
    expect(flags).not.toContain('dose');
  });

  it('BD with no dose written: the dose is flagged (never filled in)', () => {
    const r = line({ frequency: 'BD', dose: '' });
    expect(r.flags).toContain('dose');
  });
});

describe('rx parser: meal (§2)', () => {
  it.each([
    ['খাবারের আগে', 'before'],
    ['খাওয়ার আগে', 'before'],
    ['a/c', 'before'],
    ['AC', 'before'],
    ['before food', 'before'],
    ['ভরা পেটে', 'after'],
    ['খাবারের পরে', 'after'],
    ['খাবারের পর', 'after'],
    ['p/c', 'after'],
    ['after meal', 'after'],
    ['with food', 'with'],
    ['খাবারের সাথে', 'with'],
    ['খালি পেটে', 'empty'],
    ['empty stomach', 'empty'],
  ])('%s → %s', (meal, kind) => {
    const { phase, flags } = one({ frequency: '1+0+1', meal });
    expect(phase.meal).toBe(kind);
    expect(flags).not.toContain('meal');
  });

  it('both spellings of য় are understood (precomposed and decomposed)', () => {
    expect(one({ frequency: '1+0+1', meal: 'খাও\u09DFার আগে' }).phase.meal).toBe('before');
    expect(one({ frequency: '1+0+1', meal: 'খাও\u09AF\u09BCার আগে' }).phase.meal).toBe('before');
  });

  it('not written → "not stated", not flagged', () => {
    const { phase, flags } = one({ frequency: '1+0+1', meal: '' });
    expect(phase.meal).toBe('none');
    expect(flags).not.toContain('meal');
  });

  it('written but not understood → flagged, left as not stated', () => {
    const { phase, flags } = one({ frequency: '1+0+1', meal: 'xyz' });
    expect(phase.meal).toBe('none');
    expect(flags).toContain('meal');
  });

  it('two different meal instructions → flagged', () => {
    expect(one({ frequency: '1+0+1', meal: 'খাবারের আগে / after food' }).flags).toContain('meal');
  });

  it('meal written next to the frequency is still read', () => {
    expect(one({ frequency: '1+0+1 খাবারের পরে', meal: '' }).phase.meal).toBe('after');
  });
});

describe('rx parser: course length (§2)', () => {
  it.each([
    ['৭ দিন', { n: 7, unit: 'day' }],
    ['7 days', { n: 7, unit: 'day' }],
    ['x 7d', { n: 7, unit: 'day' }],
    ['× 10 days', { n: 10, unit: 'day' }],
    ['for 5 days', { n: 5, unit: 'day' }],
    ['২ সপ্তাহ', { n: 2, unit: 'week' }],
    ['2 weeks', { n: 2, unit: 'week' }],
    ['১ মাস', { n: 1, unit: 'month' }],
    ['3 months', { n: 3, unit: 'month' }],
  ])('%s', (duration, value) => {
    const { phase, flags } = one({ frequency: '1+0+1', duration });
    expect(phase.duration).toEqual(value);
    expect(flags).not.toContain('duration');
  });

  it.each(['চলবে', 'cont.', 'Continue', 'continue'])('%s → no end date', (duration) => {
    const { phase, flags } = one({ frequency: '0+0+1', duration });
    expect(phase.duration).toBeNull();
    expect(flags).not.toContain('duration');
  });

  it('not written → flagged (not assumed to continue)', () => {
    const { phase, flags } = one({ frequency: '1+0+1', duration: '' });
    expect(phase.duration).toBeNull();
    expect(flags).toContain('duration');
  });

  it('unreadable → flagged', () => {
    expect(one({ frequency: '1+0+1', duration: 'kichudin' }).flags).toContain('duration');
  });

  it('a length written next to the pattern is read', () => {
    const { phase, flags } = one({ frequency: '1+0+1 x 7d', duration: '' });
    expect(phase.duration).toEqual({ n: 7, unit: 'day' });
    expect(flags).not.toContain('duration');
  });

  it('two different lengths written → flagged', () => {
    expect(one({ frequency: '1+0+1 x 5d', duration: '7 days' }).flags).toContain('duration');
  });
});

describe('rx parser: as needed, weekly, alternate day, bedtime (§2)', () => {
  it.each(['প্রয়োজনে', 'SOS', 'PRN', 'if needed', 'ব্যথা হলে'])('%s → as needed, no scheduled reminders', (frequency) => {
    const { phase, flags } = one({ frequency, duration: '' });
    expect(phase.asNeeded).toBe(true);
    expect(phase.slots).toEqual({});
    expect(flags).not.toContain('frequency');
  });

  it.each([
    ['সপ্তাহে ১ বার শুক্রবার', 5],
    ['weekly (Sunday)', 0],
    ['1+0+0 weekly mon', 1],
  ])('%s → weekly on that day', (frequency, weekday) => {
    const { phase, flags } = one({ frequency, duration: '4 weeks' });
    expect(phase.repeat).toBe('weekly');
    expect(phase.weekday).toBe(weekday);
    expect(flags).not.toContain('weekday');
    expect(phase.duration).toEqual({ n: 4, unit: 'week' });
  });

  it('weekly with no day written → the day is flagged', () => {
    const { phase, flags } = one({ frequency: 'সপ্তাহে ১ বার', duration: '1 month' });
    expect(phase.repeat).toBe('weekly');
    expect(phase.weekday).toBeNull();
    expect(flags).toContain('weekday');
  });

  it.each(['alternate day', 'একদিন পর পর', '1+0+0 every other day'])('%s → every other day', (frequency) => {
    expect(one({ frequency }).phase.repeat).toBe('alternate');
  });

  it.each(['শোবার আগে', 'HS', 'at bedtime'])('%s → bedtime', (frequency) => {
    expect(one({ frequency, dose: '1' }).phase.slots).toEqual({ bedtime: '' });
  });

  it('0+0+1 with "শোবার আগে" in the instructions → bedtime', () => {
    expect(one({ frequency: '0+0+1', instructions: 'শোবার আগে' }).phase.slots).toEqual({ bedtime: '1' });
  });

  it('1+0+1 with a bedtime note keeps morning and night (no guessing which dose)', () => {
    expect(one({ frequency: '1+0+1', instructions: 'HS' }).phase.slots).toEqual({ morning: '1', night: '1' });
  });
});

describe('rx parser: forms and measures (§2)', () => {
  it.each([
    ['Tab. Sertra 50', 'tablet'],
    ['Cap. Omep 20', 'capsule'],
    ['Syp. Ace', 'syrup'],
    ['Inj. Ceftri', 'injection'],
    ['Drop Optimox', 'drops'],
    ['ট্যাব নাপা', 'tablet'],
    ['Oint. Fusid', 'cream'],
  ])('%s → %s', (name, form) => {
    expect(parseForm('', name)).toBe(form);
  });

  it('the reader\'s form wins over the name', () => {
    expect(parseForm('capsule', 'Tab. X')).toBe('capsule');
  });

  it('unknown form → flagged', () => {
    const r = parseLine({ name: 'Sertra 50', frequency: '0+0+1', dose: '1', duration: 'চলবে' });
    expect(r.form).toBeNull();
    expect(r.flags).toContain('form');
  });

  it('tsf / চামচ doses stay exactly as written', () => {
    const r = parseLine({ name: 'Syp. Ace', dose: '2 চামচ', frequency: 'দিনে ৩ বার', duration: '5 days' });
    expect(r.form).toBe('syrup');
    expect(r.phases![0].slots).toEqual({ morning: '', noon: '', night: '' });
    expect(r.flags).toEqual([]);
  });
});

describe('rx parser: tapers (multi-phase)', () => {
  it('1+0+1 × 5 days, then 0+0+1 × 5 days', () => {
    const r = line({ frequency: '1+0+1 × 5 days, then 0+0+1 × 5 days', duration: '' });
    expect(r.flags).toEqual([]);
    expect(r.phases!.map((p) => [p.slots, p.duration])).toEqual([
      [{ morning: '1', night: '1' }, { n: 5, unit: 'day' }],
      [{ night: '1' }, { n: 5, unit: 'day' }],
    ]);
  });

  it('Bangla: ১+০+১ ৭ দিন তারপর ০+০+১ চলবে', () => {
    const r = line({ frequency: '১+০+১ ৭ দিন তারপর ০+০+১ চলবে', duration: '' });
    expect(r.flags).toEqual([]);
    expect(r.phases!.map((p) => [p.slots, p.duration])).toEqual([
      [{ morning: '১', night: '১' }, { n: 7, unit: 'day' }],
      [{ night: '১' }, null],
    ]);
  });

  it('the last step can take its length from the duration field', () => {
    const r = line({ frequency: '1+1+1 x 3d then 1+0+1', duration: '4 days' });
    expect(r.phases!.map((p) => p.duration)).toEqual([{ n: 3, unit: 'day' }, { n: 4, unit: 'day' }]);
  });

  it('a middle step without a length → flagged', () => {
    expect(line({ frequency: '1+0+1 then 0+0+1 x 5d', duration: '' }).flags).toContain('duration');
  });

  // Seen with the real reader: the taper split over the fields. Never drop the later step; join it and ask.
  it.each([
    ['the next step in the instructions', { frequency: '1+0+1', duration: '5 days', instructions: 'then 0+0+1 × 5 days' }],
    ['the next step in the duration', { frequency: '1+0+1', duration: '5 days, then 0+0+1 × 5 days', instructions: '' }],
    ['the first length inline, the next step in the instructions', { frequency: '1+0+1 × 5 days', duration: '', instructions: 'then 0+0+1 × 5 days' }],
  ])('a taper split across fields (%s) is joined and flagged for checking', (_, l) => {
    const r = line(l);
    expect(r.phases!.map((p) => [p.slots, p.duration])).toEqual([
      [{ morning: '1', night: '1' }, { n: 5, unit: 'day' }],
      [{ night: '1' }, { n: 5, unit: 'day' }],
    ]);
    expect(r.flags).toContain('frequency');
  });

  it('Bangla: তারপর in the instructions', () => {
    const r = line({ frequency: '১+০+১', duration: '৭ দিন', instructions: 'তারপর ০+০+১ চলবে' });
    expect(r.phases!.map((p) => [p.slots, p.duration])).toEqual([
      [{ morning: '১', night: '১' }, { n: 7, unit: 'day' }],
      [{ night: '১' }, null],
    ]);
    expect(r.flags).toContain('frequency');
  });

  it('"then" with no dose pattern after it is just an instruction', () => {
    const r = line({ frequency: '1+0+1', duration: '7 days', instructions: 'then see the doctor' });
    expect(r.phases).toHaveLength(1);
    expect(r.flags).toEqual([]);
  });
});

describe('rx parser: unreadable input is left empty and flagged, never guessed', () => {
  it.each(['', 'as directed', '???', 'ডাক্তারের পরামর্শ মতো'])('frequency "%s"', (frequency) => {
    const r = parseLine({ name: 'Tab. A', dose: '', frequency, duration: '' });
    expect(r.phases).toBeNull();
    expect(r.flags).toEqual(expect.arrayContaining(['frequency', 'duration', 'dose']));
  });

  it('the definition-of-done lines', () => {
    const a = parseLine({ name: 'Tab. A', dose: '1', frequency: '1+0+1', meal: 'খাবারের পরে', duration: '৭ দিন' });
    expect(a).toEqual({ form: 'tablet', flags: [], phases: [expect.objectContaining({ slots: { morning: '1', night: '1' }, meal: 'after', duration: { n: 7, unit: 'day' }, repeat: 'daily', asNeeded: false })] });
    const b = parseLine({ name: 'Tab. B', dose: '1', frequency: '0+0+1', meal: '', duration: 'চলবে' });
    expect(b).toEqual({ form: 'tablet', flags: [], phases: [expect.objectContaining({ slots: { night: '1' }, meal: 'none', duration: null })] });
  });

  it('every phase it proposes is a valid schedule', () => {
    for (const l of [
      { frequency: '1+0+1', duration: '7 days' },
      { frequency: 'SOS', duration: '' },
      { frequency: '1+0+1 x 5d then 0+0+1', duration: 'চলবে' },
      { frequency: 'সপ্তাহে ১ বার শুক্রবার', duration: '1 month' },
    ]) {
      const r = parseLine({ name: 'Tab. A', dose: '1', ...l });
      expect(phasesSchema.safeParse(r.phases).success, JSON.stringify(l)).toBe(true);
    }
  });
});

describe('schedule model', () => {
  const p = (duration: Phase['duration']): Phase => ({ slots: { morning: '1' }, slotTimes: {}, times: [], meal: 'none', repeat: 'daily', weekday: null, duration, asNeeded: false });

  it('a 7-day course that starts on the 20th ends on the 26th', () => {
    expect(phaseEnd('2026-12-20', { n: 7, unit: 'day' })).toBe('2026-12-26');
    expect(phaseEnd('2026-12-20', { n: 2, unit: 'week' })).toBe('2027-01-02');
  });

  it('months follow the calendar (and clamp at month ends)', () => {
    expect(phaseEnd('2026-12-20', { n: 1, unit: 'month' })).toBe('2027-01-19');
    expect(phaseEnd('2027-01-31', { n: 1, unit: 'month' })).toBe('2027-02-27');
  });

  it('a taper: the second phase starts the day after the first ends', () => {
    expect(phaseRanges([p({ n: 5, unit: 'day' }), p({ n: 5, unit: 'day' })], '2026-12-20')).toEqual([
      expect.objectContaining({ start: '2026-12-20', end: '2026-12-24' }),
      expect.objectContaining({ start: '2026-12-25', end: '2026-12-29' }),
    ]);
    expect(endDateOf([p({ n: 5, unit: 'day' }), p({ n: 5, unit: 'day' })], '2026-12-20')).toBe('2026-12-29');
    expect(endDateOf([p({ n: 5, unit: 'day' }), p(null)], '2026-12-20')).toBeNull();
  });

  it('only the last phase may continue; something must say when', () => {
    expect(phasesSchema.safeParse([p(null), p({ n: 5, unit: 'day' })]).success).toBe(false);
    expect(phasesSchema.safeParse([{ ...p(null), slots: {} }]).success).toBe(false);
    expect(phasesSchema.safeParse([{ ...p(null), repeat: 'weekly' }]).success).toBe(false);
    expect(phasesSchema.safeParse([{ ...p(null), repeat: 'weekly', weekday: 5 }]).success).toBe(true);
  });

  it('a medicine typed with times is one daily phase with no end (as older medicines were migrated)', () => {
    expect(phasesFromTimes(['20:00', '08:00', '08:00'])).toEqual([
      { slots: {}, slotTimes: {}, times: ['08:00', '20:00'], meal: 'none', repeat: 'daily', weekday: null, duration: null, asNeeded: false },
    ]);
    expect(phasesSchema.safeParse(phasesFromTimes(['08:00'])).success).toBe(true);
  });
});
