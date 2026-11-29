import { describe, expect, it } from 'vitest';
import { componentZ, computeRisk, gameStrain, journalStrain, MIN_BASELINE_DAYS, voiceStrain, WEIGHTS, type DayFeatures } from '../../src/risk/rules';

const steady = (n: number, f: DayFeatures): DayFeatures[] => Array.from({ length: n }, (_, i) => {
  // small day-to-day wobble so SD isn't zero
  const w = i % 2 ? 1 : -1;
  return Object.fromEntries(Object.entries(f).map(([k, v]) => [k, (v as number) + w * 0.05 * Math.abs(v as number || 1)]));
});

describe('risk rules v1', () => {
  it('weights add up to 100%', () => {
    expect(Object.values(WEIGHTS).reduce((s, w) => s + w, 0)).toBeCloseTo(1);
  });

  it('a typical day for this person scores low (~30)', () => {
    const base = { routine: 30, mood: 1, journal: 0, games: 0.3, sleep: 0.5 };
    const r = computeRisk(base, steady(14, base), { missedCheckin: false })!;
    expect(r.band).toBe('low');
    expect(r.score).toBeGreaterThanOrEqual(25);
    expect(r.score).toBeLessThanOrEqual(35);
    expect(r.components.routine!.basis).toBe('personal');
  });

  it('compares with the person’s own baseline, not an absolute standard', () => {
    // Someone whose normal routine strain is high (60) is "steady" at 60…
    const usualHigh = { routine: 60, mood: 2.5 };
    expect(computeRisk(usualHigh, steady(14, usualHigh), { missedCheckin: false })!.band).toBe('low');
    // …while someone whose normal is 20 is flagged at 60.
    const usualLow = { routine: 20, mood: 0.5 };
    expect(computeRisk(usualHigh, steady(14, usualLow), { missedCheckin: false })!.band).toBe('high');
  });

  it('a clearly worse day moves to moderate, then high', () => {
    const base = { routine: 30, mood: 1 };
    const hist = steady(14, base);
    const r1 = computeRisk({ routine: 45, mood: 2 }, hist, { missedCheckin: false })!;
    const r2 = computeRisk({ routine: 80, mood: 4 }, hist, { missedCheckin: false })!;
    expect(r1.band).toBe('moderate');
    expect(r2.band).toBe('high');
    expect(r2.score).toBeGreaterThan(r1.score);
  });

  it(`uses a fixed reference until there are ${MIN_BASELINE_DAYS} days of history`, () => {
    expect(componentZ('routine', 35, [10, 20]).basis).toBe('reference');
    expect(componentZ('routine', 35, [30, 30, 30, 30]).basis).toBe('personal');
    expect(componentZ('routine', 35, []).z).toBe(0);
  });

  it('caps extreme z-scores and floors tiny SDs', () => {
    const { z } = componentZ('mood', 4, [0, 0, 0, 0, 0]);
    expect(z).toBe(3);
  });

  it('a missed check-in nudges the score up slightly, never a big penalty', () => {
    const base = { journal: 0 };
    const hist = steady(14, base);
    const withCheckinMissing = computeRisk({ journal: 0 }, hist, { missedCheckin: true })!;
    const normal = computeRisk({ journal: 0 }, hist, { missedCheckin: false })!;
    expect(withCheckinMissing.score).toBeGreaterThan(normal.score);
    expect(withCheckinMissing.score - normal.score).toBeLessThan(10);
    expect(withCheckinMissing.band).toBe('low');
    expect(withCheckinMissing.components.missedCheckin).toBe(true);
  });

  it('only a missed check-in still yields a (low) score; no data at all yields null', () => {
    expect(computeRisk({}, [], { missedCheckin: true })!.band).toBe('low');
    expect(computeRisk({}, [], { missedCheckin: false })).toBeNull();
  });

  it('re-normalises weights over the components that have data and explains each one', () => {
    const r = computeRisk({ mood: 4 }, steady(14, { mood: 1 }), { missedCheckin: false })!;
    expect(Object.keys(r.components)).toEqual(['mood']);
    expect(r.components.mood).toMatchObject({ value: 4, weight: 0.2, basis: 'personal' });
    expect(r.band).toBe('high');
  });
});

describe('feature extraction', () => {
  it('journal strain rises with negative sentiment and absolutist words', () => {
    const calm = journalStrain({ sentimentScore: 0.6, absolutistCount: 0, firstPersonRatio: 0.08 })!;
    const heavy = journalStrain({ sentimentScore: -0.6, absolutistCount: 3, firstPersonRatio: 0.18 })!;
    expect(heavy).toBeGreaterThan(calm);
    expect(journalStrain({ sentimentScore: null, absolutistCount: 2, firstPersonRatio: 0.1 })).toBeUndefined();
  });

  it('voice strain rises with flat pitch, slow speech and long pauses', () => {
    const lively = voiceStrain({ pitchVariability: 45, speechRate: 4.2, pauseRatio: 0.15 })!;
    const flat = voiceStrain({ pitchVariability: 12, speechRate: 2.4, pauseRatio: 0.45 })!;
    expect(flat).toBeGreaterThan(lively);
    expect(voiceStrain({ pitchVariability: null, speechRate: null, pauseRatio: null })).toBeUndefined();
  });

  it('game strain uses game-specific metrics and stays within 0..1', () => {
    const kind = gameStrain('echo_dialogue', true, { selfBlameShare: 0.1 });
    const harsh = gameStrain('echo_dialogue', true, { selfBlameShare: 0.8 });
    expect(harsh).toBeGreaterThan(kind);
    expect(gameStrain('perspective_lens', true, { delta: -35 })).toBe(0); // big relief
    expect(gameStrain('soundscape_weaver', false, {})).toBe(1);
    for (const v of [kind, harsh]) expect(v).toBeGreaterThanOrEqual(0);
  });
});
