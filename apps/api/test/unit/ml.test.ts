import { describe, expect, it } from 'vitest';
import fs from 'fs';
import path from 'path';
import { bundledModel, featurize, FEATURE_NAMES, loadModel, predict, scoreMl } from '../../src/risk/ml';

const fixtures = JSON.parse(fs.readFileSync(path.resolve(__dirname, '../fixtures/ml-v2-fixtures.json'), 'utf8')) as {
  today: Record<string, number>; history: Record<string, number>[]; missedCheckin: boolean; features: number[]; p: number;
}[];

describe('ML risk model v2', () => {
  it('the bundled model loads and cleared the quality bar', () => {
    expect(bundledModel).not.toBeNull();
    expect(bundledModel!.featureNames).toEqual(FEATURE_NAMES);
  });

  it('TypeScript features and predictions match the Python trainer exactly (parity fixtures)', () => {
    expect(fixtures.length).toBeGreaterThan(5);
    for (const f of fixtures) {
      const x = featurize(f.today, f.history, f.missedCheckin)!;
      x.forEach((v, i) => expect(v).toBeCloseTo(f.features[i], 5));
      expect(predict(bundledModel!, x)).toBeCloseTo(f.p, 5);
    }
  });

  it('a hard fortnight scores high, a good one low', () => {
    const good = { routine: 15, mood: 0, sleep: 0.5 };
    const hard = { routine: 75, mood: 3, sleep: 3, journal: 1.2 };
    expect(scoreMl(hard, Array(14).fill(hard), false)!.band).toBe('high');
    expect(scoreMl(good, Array(14).fill(good), false)!.band).toBe('low');
  });

  it('falls back (null) when switched off, malformed, or below the AUC bar', () => {
    process.env.RISK_MODEL = 'rules-v1';
    expect(scoreMl({ routine: 50 }, [], false)).toBeNull();
    delete process.env.RISK_MODEL;
    expect(loadModel({ ...bundledModel, coef: [1, 2] })).toBeNull();
    expect(loadModel({ ...bundledModel, metrics: { logisticRegression: { auc: 0.6 } } })).toBeNull();
    expect(scoreMl({}, [], false)).toBeNull();
  });
});
