import { describe, expect, it } from 'vitest';
import vectors from '../fixtures/games-day-vectors.json';
import { componentZ, computeRisk, gamesDayValue, journalStrain, MIN_BASELINE_DAYS, MODEL_VERSION, voiceStrain, WEIGHTS, type DayFeatures } from '../../src/risk/rules';

const steady = (n: number, f: DayFeatures): DayFeatures[] => Array.from({ length: n }, (_, i) => {
  // small day-to-day wobble so SD isn't zero
  const w = i % 2 ? 1 : -1;
  return Object.fromEntries(Object.entries(f).map(([k, v]) => [k, (v as number) + w * 0.05 * Math.abs(v as number || 1)]));
});

describe('risk rules v2 (no daily check-in data)', () => {
  it('weights add up to 100%, over the signals that remain after the daily check-in was removed', () => {
    expect(Object.values(WEIGHTS).reduce((s, w) => s + w, 0)).toBeCloseTo(1);
    expect(Object.keys(WEIGHTS).sort()).toEqual(['chat', 'games', 'journal', 'late_night', 'voice']);
    expect(MODEL_VERSION).toBe('rules-v2');
  });

  it('a typical day for this person scores low (~30)', () => {
    const base = { journal: 0.2, games: 0.3, chat: 0.05, late_night: 0 };
    const r = computeRisk(base, steady(14, base))!;
    expect(r.band).toBe('low');
    expect(r.score).toBeGreaterThanOrEqual(25);
    expect(r.score).toBeLessThanOrEqual(35);
    expect(r.components.journal!.basis).toBe('personal');
  });

  it('compares with the person’s own baseline, not an absolute standard', () => {
    // Someone whose journal tone is usually heavy (0.9) is "steady" at 0.9…
    const usualHeavy = { journal: 0.9, games: 0.6 };
    expect(computeRisk(usualHeavy, steady(14, usualHeavy))!.band).toBe('low');
    // …while someone whose normal is light (-0.4) is flagged at 0.9.
    const usualLight = { journal: -0.4, games: 0.2 };
    expect(computeRisk(usualHeavy, steady(14, usualLight))!.band).toBe('high');
  });

  it('a clearly worse day moves to moderate, then high', () => {
    const base = { journal: 0, games: 0.3 };
    const hist = steady(14, base);
    const r1 = computeRisk({ journal: 0.4, games: 0.45 }, hist)!;
    const r2 = computeRisk({ journal: 1.4, games: 0.9 }, hist)!;
    expect(r1.band).toBe('moderate');
    expect(r2.band).toBe('high');
    expect(r2.score).toBeGreaterThan(r1.score);
  });

  it('chat flagged by the safety classifier and late-night activity raise the index', () => {
    const base = { journal: 0, chat: 0, late_night: 0 };
    const hist = steady(14, base);
    const calm = computeRisk(base, hist)!;
    const hard = computeRisk({ journal: 0, chat: 0.6, late_night: 2 }, hist)!;
    expect(hard.score).toBeGreaterThan(calm.score);
    expect(hard.band).not.toBe('low');
  });

  it(`uses a fixed reference until there are ${MIN_BASELINE_DAYS} days of history`, () => {
    expect(componentZ('journal', 0.6, [0.1, 0.2]).basis).toBe('reference');
    expect(componentZ('journal', 0.6, [0.1, 0.1, 0.1, 0.1]).basis).toBe('personal');
    expect(componentZ('journal', 0, []).z).toBe(0);
  });

  it('caps extreme z-scores and floors tiny SDs', () => {
    const { z } = componentZ('chat', 1, [0, 0, 0, 0, 0]);
    expect(z).toBe(3);
  });

  it('no data at all yields null (a day without activity is never a penalty)', () => {
    expect(computeRisk({}, [])).toBeNull();
  });

  it('re-normalises weights over the components that have data and explains each one', () => {
    const r = computeRisk({ games: 1 }, steady(14, { games: 0.3 }))!;
    expect(Object.keys(r.components)).toEqual(['games']);
    expect(r.components.games).toMatchObject({ value: 1, weight: 0.25, basis: 'personal' });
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

  it('a day with only voice notes (no voice analysis) leaves voice out instead of counting it as zero', () => {
    const r = computeRisk({ journal: 0.2, games: 0.3 }, []);
    expect(r).not.toBeNull();
    expect(r!.components).not.toHaveProperty('voice');
    expect(voiceStrain({ pitchVariability: null, speechRate: null, pauseRatio: null })).toBeUndefined();
  });

  it('voice strain rises with flat pitch, slow speech and long pauses', () => {
    const lively = voiceStrain({ pitchVariability: 45, speechRate: 4.2, pauseRatio: 0.15 })!;
    const flat = voiceStrain({ pitchVariability: 12, speechRate: 2.4, pauseRatio: 0.45 })!;
    expect(flat).toBeGreaterThan(lively);
    expect(voiceStrain({ pitchVariability: null, speechRate: null, pauseRatio: null })).toBeUndefined();
  });

  // Shared with apps/ai/tests (games_day_value): both implementations must give these exact answers.
  it('games: Echoes of Joy as before plus the drop below the person\'s own play habit (shared vectors)', () => {
    for (const v of vectors) expect(gamesDayValue(v.echoes, v.playsToday, v.previous) ?? null, v.case).toBe(v.expected);
  });

});
