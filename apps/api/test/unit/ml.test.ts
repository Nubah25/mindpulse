import { describe, expect, it } from 'vitest';
import fs from 'fs';
import path from 'path';
import { bundledModel, featurize, FEATURE_NAMES, loadModel, predict, scoreMl } from '../../src/risk/ml';

const fixtures = JSON.parse(fs.readFileSync(path.resolve(__dirname, '../fixtures/ml-fixtures.json'), 'utf8')) as {
  today: Record<string, number>; history: Record<string, number>[]; features: number[]; p: number;
}[];

describe('ML risk model v3 (no daily check-in data)', () => {
  it('the bundled model loads and cleared the quality bar', () => {
    expect(bundledModel).not.toBeNull();
    expect(bundledModel!.version).toMatch(/^ml-v3/);
    expect(bundledModel!.featureNames).toEqual(FEATURE_NAMES);
    expect(FEATURE_NAMES.join()).not.toMatch(/routine|mood|missed_checkin/);
    expect(bundledModel!.label).toMatch(/Weekly Progress/);
  });

  it('TypeScript features and predictions match the Python trainer exactly (parity fixtures)', () => {
    expect(fixtures.length).toBeGreaterThan(5);
    for (const f of fixtures) {
      const x = featurize(f.today, f.history)!;
      x.forEach((v, i) => expect(v).toBeCloseTo(f.features[i], 5));
      expect(predict(bundledModel!, x)).toBeCloseTo(f.p, 5);
    }
  });

  it('a hard fortnight scores high, a good one low', () => {
    const good = { journal: -0.6, games: 0.1, chat: 0, late_night: 0 };
    const hard = { journal: 1.2, games: 0.9, chat: 0.5, late_night: 2 };
    expect(scoreMl(hard, Array(14).fill(hard))!.band).toBe('high');
    expect(scoreMl(good, Array(14).fill(good))!.band).toBe('low');
  });

  it('falls back (null) when switched off, malformed, or below the AUC bar', () => {
    for (const off of ['rules', 'rules-v1']) {
      process.env.RISK_MODEL = off;
      expect(scoreMl({ journal: 0.5 }, [])).toBeNull();
    }
    delete process.env.RISK_MODEL;
    expect(loadModel({ ...bundledModel, coef: [1, 2] })).toBeNull();
    expect(loadModel({ ...bundledModel, metrics: { logisticRegression: { auc: 0.6 } } })).toBeNull();
    expect(scoreMl({}, [])).toBeNull();
  });
});
