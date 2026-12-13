/**
 * Daily risk index, ML part: a logistic-regression model trained with scikit-learn on a synthetic
 * cohort (apps/ai/app/train.py) and exported as plain coefficients in risk-model.json, so it runs
 * in-process on any host. The feature vector MUST match apps/ai/app/features.py; a parity test
 * (test/unit/ml.test.ts) checks this against fixtures the Python trainer writes.
 *
 * v3 has no daily check-in inputs. It predicts the chance that the person's next Weekly Progress comes
 * back moderate or higher. It adds what the rules can't see — absolute levels and a 7-day drift — and
 * the engine uses it only to RAISE a day's band, never to lower what the transparent rules gave.
 */
import { componentZ, REFERENCE, WEIGHTS, type Component, type DayFeatures } from './rules';
import { riskBand, type RiskBand } from '../scoring';
import modelJson from './risk-model.json';

export interface MlModel {
  name: string;
  version: string;
  algorithm: string;
  trainedAt: string;
  label: string;
  /** What changed in this version, and why (shown in model reports). */
  change?: string;
  featureNames: string[];
  mean: number[];
  scale: number[];
  coef: number[];
  intercept: number;
  metrics: Record<string, unknown> & { logisticRegression?: { auc: number } };
}

const COMPONENTS = Object.keys(WEIGHTS) as Component[];
const DRIFT_COMPONENTS: Component[] = ['journal', 'games'];
const DRIFT_DAYS = 7;
const Z_CAP = 3;
const MIN_AUC = 0.7; // never switch on a model that didn't clear this on held-out people

export const FEATURE_NAMES = [
  ...COMPONENTS.map((c) => `z_${c}`),
  ...COMPONENTS.map((c) => `lvl_${c}`),
  ...COMPONENTS.map((c) => `has_${c}`),
  ...DRIFT_COMPONENTS.map((c) => `lvl7_${c}`),
];

const clamp = (x: number, lo: number, hi: number) => Math.min(hi, Math.max(lo, x));
const r6 = (x: number) => Math.round(x * 1e6) / 1e6;
const level = (c: Component, v: number) => clamp((v - REFERENCE[c].neutral) / REFERENCE[c].scale, -Z_CAP, Z_CAP);
const has = (d: DayFeatures, c: Component) => d[c] !== undefined && d[c] !== null && Number.isFinite(d[c]);

/** history: previous days, oldest first (up to 14). Null when there's nothing to score. */
export function featurize(today: DayFeatures, history: DayFeatures[]): number[] | null {
  if (!COMPONENTS.some((c) => has(today, c))) return null;
  const z: number[] = [];
  const lvl: number[] = [];
  const present: number[] = [];
  for (const c of COMPONENTS) {
    if (!has(today, c)) {
      z.push(0), lvl.push(0), present.push(0);
      continue;
    }
    const v = today[c]!;
    const hist = history.filter((h) => has(h, c)).map((h) => h[c]!);
    z.push(componentZ(c, v, hist).z);
    lvl.push(level(c, v));
    present.push(1);
  }
  const window = [...history.slice(-(DRIFT_DAYS - 1)), today];
  const drift = DRIFT_COMPONENTS.map((c) => {
    const vals = window.filter((d) => has(d, c)).map((d) => level(c, d[c]!));
    return vals.length ? vals.reduce((s, x) => s + x, 0) / vals.length : 0;
  });
  return [...z, ...lvl, ...present, ...drift].map(r6);
}

export function predict(model: MlModel, x: number[]) {
  let s = model.intercept;
  for (let i = 0; i < x.length; i++) s += model.coef[i] * ((x[i] - model.mean[i]) / model.scale[i]);
  return 1 / (1 + Math.exp(-s));
}

/** The bundled model, or null if it's missing, malformed, or below the quality bar. */
export function loadModel(m: unknown = modelJson): MlModel | null {
  const model = m as MlModel;
  const ok =
    model?.version &&
    Array.isArray(model.coef) &&
    model.coef.length === FEATURE_NAMES.length &&
    model.mean?.length === FEATURE_NAMES.length &&
    model.scale?.length === FEATURE_NAMES.length &&
    model.featureNames?.join() === FEATURE_NAMES.join() &&
    (model.metrics?.logisticRegression?.auc ?? 0) >= MIN_AUC;
  return ok ? model : null;
}

export const bundledModel = loadModel();

/**
 * Probability → the shared 0–100 scale. A low band means a harder week is less likely than not
 * (p < 0.5); high means it is very likely (p ≥ 0.8). Piecewise-linear between those points.
 */
export const P_MODERATE = 0.5;
export const P_HIGH = 0.8;
export function probabilityToScore(p: number) {
  const s = p < P_MODERATE ? (p / P_MODERATE) * 40 : p < P_HIGH ? 40 + ((p - P_MODERATE) / (P_HIGH - P_MODERATE)) * 30 : 70 + ((p - P_HIGH) / (1 - P_HIGH)) * 30;
  return Math.min(100, Math.max(0, Math.floor(s)));
}

export interface MlResult {
  version: string;
  p: number;
  score: number;
  band: RiskBand;
}

/** The ML score for one day; null if switched off (RISK_MODEL=rules, or the old rules-v1), unavailable, or no data. */
export function scoreMl(today: DayFeatures, history: DayFeatures[], model = bundledModel): MlResult | null {
  if (!model || process.env.RISK_MODEL === 'rules' || process.env.RISK_MODEL === 'rules-v1') return null;
  const x = featurize(today, history);
  if (!x) return null;
  const p = predict(model, x);
  const score = probabilityToScore(p);
  return { version: model.version, p: r6(p), score, band: riskBand(score) };
}
