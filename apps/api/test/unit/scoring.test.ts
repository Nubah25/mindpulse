import { describe, expect, it } from 'vitest';
import {
  baselineEscalation,
  phq4Band,
  scoreBaseline,
  gad7Band,
  isLateNight,
  monthlyEscalation,
  monthlyVerdict,
  phq9Band,
  riskBand,
  routineScore,
  scoreGad7,
  scorePhq9,
  scoreWeekly,
  softLabel,
  weeklyBand,
  weeklyEscalation,
  weeklyTrend,
} from '../../src/scoring';

describe('daily routine score', () => {
  it('is 100 for a perfect day at usual sleep', () => {
    expect(
      routineScore({ sleepHours: 8, mood: 5, meals: 'yes', activity: 'yes', wentOutOrTalked: true }, 8).total,
    ).toBe(100);
  });
  it('is 0 for the lowest answers and a 4h+ sleep gap', () => {
    expect(
      routineScore({ sleepHours: 2, mood: 1, meals: 'no', activity: 'no', wentOutOrTalked: false }, 8).total,
    ).toBe(0);
  });
  it('weights components 25/30/15/15/15', () => {
    const r = routineScore({ sleepHours: 6, mood: 3, meals: 'some', activity: 'some', wentOutOrTalked: false }, 8);
    expect(r.components.sleep).toBeCloseTo(12.5); // 2h off of 4h tolerance
    expect(r.components.mood).toBeCloseTo(15);
    expect(r.components.meals).toBe(7.5);
    expect(r.components.activity).toBe(7.5);
    expect(r.components.contact).toBe(0);
    expect(r.total).toBe(42.5);
  });
  it('penalises oversleeping the same as undersleeping', () => {
    const a = routineScore({ sleepHours: 10, mood: 3, meals: 'yes', activity: 'yes', wentOutOrTalked: true }, 8);
    const b = routineScore({ sleepHours: 6, mood: 3, meals: 'yes', activity: 'yes', wentOutOrTalked: true }, 8);
    expect(a.total).toBe(b.total);
  });
});

describe('weekly check-in', () => {
  it('bands: Low 0–4, Moderate 5–9, High 10–15', () => {
    expect(weeklyBand(0)).toBe('low');
    expect(weeklyBand(4)).toBe('low');
    expect(weeklyBand(5)).toBe('moderate');
    expect(weeklyBand(9)).toBe('moderate');
    expect(weeklyBand(10)).toBe('high');
    expect(weeklyBand(15)).toBe('high');
  });
  it('rejects invalid answers', () => {
    expect(() => scoreWeekly([1, 2, 3])).toThrow();
    expect(() => scoreWeekly([1, 2, 3, 4, 0])).toThrow();
  });
  it('trend: drop ≥2 improving, rise ≥2 worsening, ±1 stable', () => {
    expect(weeklyTrend(6, 8)).toBe('improving');
    expect(weeklyTrend(8, 6)).toBe('worsening');
    expect(weeklyTrend(7, 6)).toBe('stable');
    expect(weeklyTrend(6, 7)).toBe('stable');
    expect(weeklyTrend(6, null)).toBeNull();
  });
  it('trend: band going up is worsening even with a 1-point rise', () => {
    expect(weeklyTrend(5, 4)).toBe('worsening'); // low → moderate
    expect(weeklyTrend(10, 9)).toBe('worsening'); // moderate → high
  });
  it('Q5 > 0 always triggers emergency', () => {
    const s = scoreWeekly([0, 0, 0, 0, 1]);
    expect(weeklyEscalation(s, 'improving')).toEqual({ level: 'emergency', trigger: 'weekly_q5' });
  });
  it('High band or Worsening → extra support', () => {
    expect(weeklyEscalation(scoreWeekly([3, 3, 2, 2, 0]), 'stable')?.level).toBe('extra_support');
    expect(weeklyEscalation(scoreWeekly([1, 1, 1, 1, 0]), 'worsening')?.level).toBe('extra_support');
    expect(weeklyEscalation(scoreWeekly([1, 1, 0, 0, 0]), 'stable')).toBeNull();
  });
});

describe('PHQ-9 / GAD-7', () => {
  it('PHQ-9 bands 0–4, 5–9, 10–14, 15–19, 20–27', () => {
    expect([0, 4, 5, 9, 10, 14, 15, 19, 20, 27].map(phq9Band)).toEqual([
      'minimal', 'minimal', 'mild', 'mild', 'moderate', 'moderate',
      'moderately_severe', 'moderately_severe', 'severe', 'severe',
    ]);
  });
  it('GAD-7 bands 0–4, 5–9, 10–14, 15–21', () => {
    expect([0, 4, 5, 9, 10, 14, 15, 21].map(gad7Band)).toEqual([
      'minimal', 'minimal', 'mild', 'mild', 'moderate', 'moderate', 'severe', 'severe',
    ]);
  });
  it('scores totals and item 9', () => {
    const p = scorePhq9([1, 1, 1, 1, 1, 1, 1, 1, 2]);
    expect(p).toEqual({ total: 10, band: 'moderate', item9: 2 });
    expect(scoreGad7([3, 3, 3, 3, 3, 3, 3])).toEqual({ total: 21, band: 'severe' });
    expect(() => scorePhq9([1, 2])).toThrow();
  });
});

describe('monthly verdict', () => {
  it('no previous → null verdict', () => {
    expect(monthlyVerdict({ phq9: 5, gad7: 5 }, null).verdict).toBeNull();
  });
  it('falls by ≥5 → improving', () => {
    expect(monthlyVerdict({ phq9: 8, gad7: 6 }, { phq9: 13, gad7: 7 }).verdict).toBe('improving');
  });
  it('changes by <5 within the same band → stable', () => {
    expect(monthlyVerdict({ phq9: 12, gad7: 7 }, { phq9: 10, gad7: 8 }).verdict).toBe('stable');
  });
  it('rises by ≥5 → worsening', () => {
    expect(monthlyVerdict({ phq9: 10, gad7: 5 }, { phq9: 5, gad7: 5 }).verdict).toBe('worsening');
  });
  it('band up with a small rise → worsening', () => {
    expect(monthlyVerdict({ phq9: 10, gad7: 3 }, { phq9: 9, gad7: 3 }).verdict).toBe('worsening');
    expect(monthlyVerdict({ phq9: 3, gad7: 15 }, { phq9: 3, gad7: 13 }).verdict).toBe('worsening');
  });
  it('worsening on either instrument wins over improving on the other', () => {
    expect(monthlyVerdict({ phq9: 4, gad7: 14 }, { phq9: 12, gad7: 8 }).verdict).toBe('worsening');
  });
});

describe('safety triggers', () => {
  it('baseline: PHQ-9 ≥ 20 → emergency', () => {
    expect(baselineEscalation(9, 0)).toEqual({ level: 'emergency', trigger: 'severe_baseline' });
    expect(baselineEscalation(8, 0)).toBeNull();
  });
  it('sign-up screening: PHQ-4 bands, PHQ-2/GAD-2 positive at 3+, item 9 kept separate', () => {
    expect([0, 2, 3, 5, 6, 8, 9, 12].map(phq4Band)).toEqual(['normal', 'normal', 'mild', 'mild', 'moderate', 'moderate', 'severe', 'severe']);
    expect(scoreBaseline({ phq1: 2, phq2: 1, gad1: 1, gad2: 1, item9: 0 })).toMatchObject({ phq2: 3, gad2: 2, total: 5, band: 'mild', depressionPositive: true, anxietyPositive: false });
    expect(scoreBaseline({ phq1: 0, phq2: 0, gad1: 0, gad2: 0, item9: 3 })).toMatchObject({ total: 0, item9: 3 });
    expect(() => scoreBaseline({ phq1: 4, phq2: 0, gad1: 0, gad2: 0, item9: 0 })).toThrow();
  });
  it('baseline/monthly: item 9 > 0 → emergency', () => {
    expect(baselineEscalation(3, 1)?.level).toBe('emergency');
    expect(monthlyEscalation(1, 'improving')).toEqual({ level: 'emergency', trigger: 'phq9_item9' });
    expect(monthlyEscalation(0, 'worsening')?.level).toBe('extra_support');
    expect(monthlyEscalation(0, 'stable')).toBeNull();
  });
});

describe('risk index presentation', () => {
  it('bands: low < 40, moderate 40–69, high ≥ 70', () => {
    expect(riskBand(39.9)).toBe('low');
    expect(riskBand(40)).toBe('moderate');
    expect(riskBand(69.9)).toBe('moderate');
    expect(riskBand(70)).toBe('high');
  });
  it('soft labels never expose a number', () => {
    expect(softLabel('high')).toBe('a tougher day');
    expect(softLabel('moderate')).toBe('steady');
    expect(softLabel('low')).toBe('a good stretch');
  });
  it('late night is 1–4 AM', () => {
    expect([0, 1, 3, 4].map(isLateNight)).toEqual([false, true, true, false]);
  });
});
