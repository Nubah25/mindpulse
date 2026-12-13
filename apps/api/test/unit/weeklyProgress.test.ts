import { describe, expect, it } from 'vitest';
import {
  areasOf, bandOf, dueSince, flagsOf, nextReminderAt, nextStepOf, reminderAction, safetyFollowUpNeeded, score, trendOf,
  type Scores, type WeekRecord,
} from '../../src/lib/weeklyProgress';

const S = (overall: number, sleep: number, interest: number, energy: number, mood: number): Scores =>
  ({ wp_overall: overall, wp_sleep: sleep, wp_interest: interest, wp_energy: energy, wp_mood: mood });
const NOW = new Date('2026-12-13T14:00:00Z');
const daysAgo = (n: number) => new Date(NOW.getTime() - n * 86_400_000);
const week = (n: number, s: Scores, over: Partial<WeekRecord> = {}): WeekRecord => {
  const { total, band } = score(s);
  return { submittedAt: daysAgo(n), scoringKey: 'wp-v1', total, band, scores: s, trend: null, flags: [], ...over };
};

describe('scoring', () => {
  it('adds the five items (0–15); Q1 "Good" scores 0 and "Poor" scores 3; core mood = interest + mood', () => {
    expect(score(S(0, 0, 0, 0, 0))).toEqual({ total: 0, band: 'low', coreMoodScore: 0 });
    expect(score(S(3, 3, 3, 3, 3))).toEqual({ total: 15, band: 'high', coreMoodScore: 6 });
    expect(score(S(3, 0, 1, 0, 2)).total).toBe(6);
    expect(score(S(0, 2, 1, 0, 2)).coreMoodScore).toBe(3);
  });

  it('band edges: 4 Low / 5 Moderate, 9 Moderate / 10 High', () => {
    expect([0, 4, 5, 9, 10, 15].map(bandOf)).toEqual(['low', 'low', 'moderate', 'moderate', 'high', 'high']);
  });
});

describe('safety follow-up (§4)', () => {
  it('is asked when mood ≥ 2, overall = Poor, or total ≥ 10 — and not otherwise', () => {
    expect(safetyFollowUpNeeded(S(0, 0, 0, 0, 2))).toBe(true);
    expect(safetyFollowUpNeeded(S(3, 0, 0, 0, 0))).toBe(true);
    expect(safetyFollowUpNeeded(S(2, 2, 2, 2, 1))).toBe(false); // total 9
    expect(safetyFollowUpNeeded(S(2, 3, 2, 2, 1))).toBe(true); // total 10
    expect(safetyFollowUpNeeded(S(2, 1, 1, 1, 1))).toBe(false);
  });
});

describe('trend', () => {
  it('compares with last week: −2 improving, +2 or a band step worsening, else stable', () => {
    const last = [week(7, S(1, 1, 1, 1, 2))]; // total 6, moderate
    expect(trendOf(4, 'low', NOW, last)).toBe('improving');
    expect(trendOf(8, 'moderate', NOW, last)).toBe('worsening');
    expect(trendOf(7, 'moderate', NOW, last)).toBe('stable');
    expect(trendOf(5, 'moderate', NOW, last)).toBe('stable');
    // Band goes up by a 1-point rise (9 → 10): still worsening.
    expect(trendOf(10, 'high', NOW, [week(7, S(2, 2, 2, 2, 1))])).toBe('worsening');
  });

  it('a missed week compares with the latest week within 3 weeks; otherwise welcome back / first week', () => {
    expect(trendOf(3, 'low', NOW, [week(14, S(1, 1, 1, 1, 2))])).toBe('improving');
    expect(trendOf(3, 'low', NOW, [week(30, S(1, 1, 1, 1, 2))])).toBe('welcome_back');
    expect(trendOf(3, 'low', NOW, [])).toBe('first_week');
  });

  it('never compares across scoring versions', () => {
    expect(trendOf(3, 'low', NOW, [week(7, S(3, 3, 3, 3, 3), { scoringKey: 'wp-v0' })])).toBe('first_week');
  });
});

describe('pattern flags (§6.2)', () => {
  const cur = (s: Scores, trend: ReturnType<typeof trendOf> = 'stable') => {
    const { band, coreMoodScore } = score(s);
    return { submittedAt: NOW, scores: s, band, coreMoodScore, trend };
  };

  it('core_mood_signs at interest + mood ≥ 3; persistent_low_mood when last week had it too', () => {
    expect(flagsOf(cur(S(0, 0, 1, 0, 2)), [])).toEqual(['core_mood_signs']);
    expect(flagsOf(cur(S(0, 0, 1, 0, 2)), [week(7, S(0, 0, 2, 0, 1))])).toEqual(['core_mood_signs', 'persistent_low_mood']);
    // Not consecutive (a month ago) → not persistent.
    expect(flagsOf(cur(S(0, 0, 1, 0, 2)), [week(30, S(0, 0, 2, 0, 1))])).toEqual(['core_mood_signs']);
  });

  it('sleep and energy patterns: ≥ 2 in 2+ of the last 3 weeks', () => {
    expect(flagsOf(cur(S(0, 2, 0, 2, 0)), [week(7, S(0, 0, 0, 0, 0)), week(14, S(0, 3, 0, 2, 0))])).toEqual(['sleep_change_pattern', 'energy_function_pattern']);
    expect(flagsOf(cur(S(0, 2, 0, 0, 0)), [week(7, S(0, 1, 0, 0, 0)), week(14, S(0, 1, 0, 0, 0))])).toEqual([]);
    // A heavy week more than 3 weeks back doesn't count.
    expect(flagsOf(cur(S(0, 2, 0, 0, 0)), [week(25, S(0, 3, 0, 0, 0))])).toEqual([]);
  });

  it('sustained_high: High two weeks in a row; worsening_streak: worsening two weeks in a row', () => {
    expect(flagsOf(cur(S(2, 2, 2, 2, 2)), [week(7, S(2, 2, 2, 2, 2))])).toContain('sustained_high');
    expect(flagsOf(cur(S(1, 1, 1, 1, 1), 'worsening'), [week(7, S(1, 1, 1, 0, 0), { trend: 'worsening' })])).toContain('worsening_streak');
    expect(flagsOf(cur(S(1, 1, 1, 1, 1), 'worsening'), [week(7, S(1, 1, 1, 0, 0), { trend: 'stable' })])).not.toContain('worsening_streak');
  });

  it('flags ignore weeks from another scoring version', () => {
    expect(flagsOf(cur(S(2, 2, 2, 2, 2)), [week(7, S(2, 2, 2, 2, 2), { scoringKey: 'wp-v0' })])).toEqual(['core_mood_signs']);
  });
});

describe('next step (§6.3) and areas', () => {
  it('low → encourage; moderate or a flag → extra support; high or a persistent pattern → professional', () => {
    expect(nextStepOf('low', [])).toBe('encourage');
    expect(nextStepOf('moderate', [])).toBe('extra_support');
    expect(nextStepOf('low', ['sleep_change_pattern'])).toBe('extra_support');
    expect(nextStepOf('high', [])).toBe('professional');
    for (const f of ['sustained_high', 'persistent_low_mood', 'worsening_streak']) expect(nextStepOf('low', [f])).toBe('professional');
  });

  it('names the hardest area and the one that improved most', () => {
    expect(areasOf(S(1, 3, 0, 1, 0), S(1, 3, 2, 1, 0))).toEqual({ hardest: 'wp_sleep', improved: 'wp_interest' });
    expect(areasOf(S(0, 0, 0, 0, 0), null)).toEqual({ hardest: null, improved: null });
  });
});

describe('due and reminders (§5)', () => {
  const tz = 'Asia/Dhaka'; // UTC+6, no DST
  it('due 7 days after the last completed week, or after onboarding', () => {
    expect(dueSince(null, new Date('2026-12-01T10:00:00Z')).toISOString()).toBe('2026-12-08T10:00:00.000Z');
    expect(dueSince(new Date('2026-12-05T10:00:00Z'), new Date('2026-01-01T00:00:00Z')).toISOString()).toBe('2026-12-12T10:00:00.000Z');
  });

  it('the reminder goes at the chosen day and local time, at or after the due moment', () => {
    // Due Tue 8 Dec 10:00 UTC → next Sunday (13 Dec) 20:00 Dhaka = 14:00 UTC.
    expect(nextReminderAt(new Date('2026-12-08T10:00:00Z'), tz, 0, '20:00').toISOString()).toBe('2026-12-13T14:00:00.000Z');
    // Due on Sunday morning → that same Sunday evening.
    expect(nextReminderAt(new Date('2026-12-13T03:00:00Z'), tz, 0, '20:00').toISOString()).toBe('2026-12-13T14:00:00.000Z');
    // Due on Sunday after 20:00 → the next Sunday.
    expect(nextReminderAt(new Date('2026-12-13T15:00:00Z'), tz, 0, '20:00').toISOString()).toBe('2026-12-20T14:00:00.000Z');
    // A time zone with daylight saving: Sunday 20:00 in London in summer = 19:00 UTC.
    expect(nextReminderAt(new Date('2026-07-01T00:00:00Z'), 'Europe/London', 0, '20:00').toISOString()).toBe('2026-07-05T19:00:00.000Z');
  });

  it('one reminder, then at most one nudge 24 h later outside quiet hours — never more in a cycle', () => {
    const base = { due: new Date('2026-12-08T10:00:00Z'), tz, day: 0, time: '20:00', lastReminderSentAt: null, nudgeSentAt: null };
    expect(reminderAction({ ...base, now: new Date('2026-12-07T10:00:00Z') })).toBeNull(); // not due yet
    expect(reminderAction({ ...base, now: new Date('2026-12-13T13:59:00Z') })).toBeNull(); // before Sunday 20:00
    expect(reminderAction({ ...base, now: new Date('2026-12-13T14:05:00Z') })).toBe('reminder');
    const sent = { ...base, lastReminderSentAt: new Date('2026-12-13T14:05:00Z') };
    expect(reminderAction({ ...sent, now: new Date('2026-12-13T20:00:00Z') })).toBeNull(); // < 24 h
    expect(reminderAction({ ...sent, now: new Date('2026-12-14T14:10:00Z') })).toBe('nudge'); // 24 h later, 20:10 Dhaka
    expect(reminderAction({ ...sent, nudgeSentAt: new Date('2026-12-14T14:10:00Z'), now: new Date('2026-12-16T03:00:00Z') })).toBeNull(); // only one
    // Reminder sent late (22:10 Dhaka): 24 h later is quiet hours (22:00–08:00), so the nudge waits for the morning.
    const late = { ...base, lastReminderSentAt: new Date('2026-12-13T16:10:00Z') };
    expect(reminderAction({ ...late, now: new Date('2026-12-14T16:30:00Z') })).toBeNull();
    expect(reminderAction({ ...late, now: new Date('2026-12-15T01:00:00Z') })).toBeNull(); // 07:00 Dhaka
    expect(reminderAction({ ...late, now: new Date('2026-12-15T02:05:00Z') })).toBe('nudge'); // 08:05 Dhaka
  });
});
