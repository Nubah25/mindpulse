/**
 * model_reports (spec §7.7, §10): one row for the trained model (its held-out metrics from the
 * Python trainer, including what changed) and one row per re-evaluation against this database's own
 * Weekly Progress answers. Older rows (risk-ml-v2, scored against weekly check-ins) stay as history.
 */
import { prisma } from './prisma';
import { addDays, ymd } from './time';
import { bundledModel } from '../risk/ml';
import { MODEL_VERSION as RULES_VERSION } from '../risk/rules';

export const TRAINED_NAME = 'risk-ml';
export const EVAL_NAME = 'risk-ml-eval';
const LABEL_THRESHOLD = 5; // Weekly Progress total ≥ 5 = moderate band or higher (same label as training)

/** Record the bundled model's training report once per version. */
export async function ensureBundledModelReport() {
  const m = bundledModel;
  if (!m) return null;
  const existing = await prisma.modelReport.findFirst({ where: { modelName: TRAINED_NAME, version: m.version } });
  if (existing) return existing;
  return prisma.modelReport.create({
    data: {
      modelName: TRAINED_NAME,
      version: m.version,
      trainedAt: new Date(m.trainedAt),
      metrics: {
        kind: 'training', algorithm: m.algorithm, label: m.label, features: m.featureNames.length, featureNames: m.featureNames,
        rules: RULES_VERSION, ...(m.change && { change: m.change }), ...m.metrics,
      },
    },
  });
}

/**
 * Area under the ROC curve (Mann–Whitney U, ties count half). Null when one class is missing.
 */
export function auc(scores: number[], labels: number[]) {
  const pairs = scores.map((s, i) => ({ s, y: labels[i] })).sort((a, b) => a.s - b.s);
  const pos = pairs.filter((p) => p.y === 1).length;
  const neg = pairs.length - pos;
  if (!pos || !neg) return null;
  let rankSum = 0;
  for (let i = 0; i < pairs.length; ) {
    let j = i;
    while (j < pairs.length && pairs[j].s === pairs[i].s) j++;
    const avgRank = (i + 1 + j) / 2;
    for (let k = i; k < j; k++) if (pairs[k].y === 1) rankSum += avgRank;
    i = j;
  }
  return Math.round(((rankSum - (pos * (pos + 1)) / 2) / (pos * neg)) * 10_000) / 10_000;
}

/**
 * Validate against real Weekly Progress totals (spec §7.7): every stored day that has an ML probability
 * from the current model family is paired with the person's next Weekly Progress within 7 days.
 * Aggregates only.
 */
export async function evaluateModel(days = 90) {
  const since = addDays(new Date(), -days);
  const rows = await prisma.dailyRiskIndex.findMany({
    where: { date: { gte: since }, modelVersion: { startsWith: (bundledModel?.version ?? 'ml-v3').split('.')[0] } },
    select: { userId: true, date: true, components: true },
  });
  const weekly = await prisma.checkin.findMany({
    where: { kind: 'weekly_progress', legacy: false, submittedAt: { gte: since } },
    select: { userId: true, submittedAt: true, totalScore: true },
    orderBy: { submittedAt: 'asc' },
  });
  const byUser = new Map<string, { day: string; total: number }[]>();
  for (const w of weekly) {
    const list = byUser.get(w.userId) ?? [];
    list.push({ day: ymd(w.submittedAt), total: w.totalScore });
    byUser.set(w.userId, list);
  }

  const ml: number[] = [];
  const v1: number[] = [];
  const y: number[] = [];
  const users = new Set<string>();
  for (const r of rows) {
    const c = r.components as { ml?: { p?: number }; rules?: { score?: number }; rulesV1?: { score?: number } };
    const rulesScore = c.rules?.score ?? c.rulesV1?.score;
    if (typeof c.ml?.p !== 'number' || typeof rulesScore !== 'number') continue;
    const d = ymd(r.date);
    const end = ymd(addDays(r.date, 7));
    const next = byUser.get(r.userId)?.find((w) => w.day > d && w.day <= end);
    if (!next) continue;
    ml.push(c.ml.p);
    v1.push(rulesScore);
    y.push(next.total >= LABEL_THRESHOLD ? 1 : 0);
    users.add(r.userId);
  }
  const positives = y.filter(Boolean).length;
  const brier = y.length ? Math.round((ml.reduce((s, p, i) => s + (p - y[i]) ** 2, 0) / y.length) * 10_000) / 10_000 : null;
  const metrics = {
    kind: 'evaluation',
    data: `this database, last ${days} days, against each person's next Weekly Progress`,
    rows: y.length,
    people: users.size,
    prevalence: y.length ? Math.round((positives / y.length) * 10_000) / 10_000 : null,
    mlAuc: auc(ml, y),
    rulesAuc: auc(v1, y),
    rules: RULES_VERSION,
    brier,
    ...(y.length < 30 && { note: 'Fewer than 30 labelled days, so these numbers are not reliable yet.' }),
  };
  return prisma.modelReport.create({
    data: { modelName: EVAL_NAME, version: bundledModel?.version ?? 'none', trainedAt: bundledModel ? new Date(bundledModel.trainedAt) : new Date(), metrics },
  });
}
