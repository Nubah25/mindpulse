import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { api, call, type Schemas } from '../../api/client';
import { Button, Card, ErrorText, PageTitle, Spinner } from '../../components/ui';

type Report = Schemas['ModelReport'];
type Scores = { auc: number; brier: number; accuracy: number; precisionHigh: number; recallHigh: number };
type Training = {
  kind: 'training'; algorithm: string; label: string; people: number; testPeople: number; testRows: number; prevalence: number;
  logisticRegression: Scores; gradientBoosting: Scores; rulesAuc?: number; rulesV1Auc?: number; rules?: string; change?: string;
  topFeatures: { feature: string; weight: number }[];
};
type Evaluation = { kind: 'evaluation'; data: string; rows: number; people: number; prevalence: number | null; mlAuc: number | null; rulesAuc?: number | null; rulesV1Auc?: number | null; brier: number | null; note?: string };
/** Current names, and the names older reports were saved under (kept as history). */
const TRAINED = ['risk-ml', 'risk-ml-v2'];
const EVALUATED = ['risk-ml-eval', 'risk-ml-v2-eval'];

const FEATURE_LABEL: Record<string, string> = {
  lvl7_journal: '7-day journal tone', lvl7_games: '7-day game strain',
  lvl_journal: 'journal tone (level)', lvl_voice: 'voice (level)', lvl_games: 'game strain (level)', lvl_chat: 'chat marked concern (level)', lvl_late_night: 'late-night activity (level)',
  z_journal: 'journal vs own fortnight', z_voice: 'voice vs own fortnight', z_games: 'games vs own fortnight', z_chat: 'chat vs own fortnight', z_late_night: 'late night vs own fortnight',
  has_journal: 'wrote in the journal', has_voice: 'recorded a voice note', has_games: 'played a game', has_chat: 'chatted', has_late_night: 'any activity',
  // Older versions (history only)
  lvl7_routine: '7-day routine level', lvl7_mood: '7-day mood level', lvl_routine: 'routine (level)', lvl_mood: 'mood (level)', lvl_sleep: 'sleep & late-night (level)',
  z_routine: 'routine vs own fortnight', z_mood: 'mood vs own fortnight', z_sleep: 'sleep vs own fortnight', missed_checkin: 'unanswered days (retired)',
};
const f2 = (n: number | null | undefined) => (n == null ? '—' : n.toFixed(2));
const pc = (n: number | null | undefined) => (n == null ? '—' : `${Math.round(n * 100)}%`);

/** Model and score reports (spec §7.7, §8): how the risk model was trained and how it holds up on real data. */
export function ModelReports() {
  const qc = useQueryClient();
  const q = useQuery({ queryKey: ['admin', 'models'], queryFn: () => call(api.GET('/admin/model-reports')) });
  const evaluate = useMutation({ mutationFn: () => call(api.POST('/admin/model-reports/evaluate')), onSuccess: () => void qc.invalidateQueries({ queryKey: ['admin', 'models'] }) });
  if (q.isPending) return <Spinner />;
  if (!q.data) return <ErrorText error={q.error} />;
  const reports = q.data.reports;
  const training = reports.find((r) => TRAINED.includes(r.modelName) && r.version === q.data.active) ?? reports.find((r) => TRAINED.includes(r.modelName));
  const evals = reports.filter((r) => EVALUATED.includes(r.modelName));
  const rulesName = (q.data as { rules?: string }).rules ?? 'rules';
  const t = training?.metrics as Training | undefined;

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <PageTitle subtitle="The daily risk index combines transparent rules with a machine-learning model. The model can only raise a day’s band, never lower it. It uses journal tone, voice, games, chat (the safety classifier’s verdict, never the text) and late-night activity. Weekly Progress answers are only the outcome the model is trained and checked against, never an input. Patients only ever see a soft label.">Model reports</PageTitle>
        <Button onClick={() => evaluate.mutate()} disabled={evaluate.isPending}>{evaluate.isPending ? 'Evaluating…' : 'Re-evaluate on live data'}</Button>
      </div>
      <ErrorText error={evaluate.error} />

      <div className="grid gap-4 md:grid-cols-3">
        <Card><p className="text-sm text-ink-500">Active model</p><p className="mt-1 text-2xl font-semibold">{q.data.active}</p><p className="mt-1 text-xs text-ink-500">Rules: {rulesName}. Set RISK_MODEL=rules to switch the model off.</p></Card>
        <Card>
          <p className="text-sm text-ink-500">Days scored, last 30 days</p>
          <ul className="mt-1 space-y-1">{q.data.usage.map((u) => <li key={u.modelVersion} className="flex justify-between"><span>{u.modelVersion}</span><span className="font-semibold tabular-nums">{u.days}</span></li>)}</ul>
        </Card>
        <Card><p className="text-sm text-ink-500">Trained</p><p className="mt-1 text-2xl font-semibold">{training ? new Date(training.trainedAt).toLocaleDateString() : '—'}</p><p className="mt-1 text-xs text-ink-500">{t ? `${t.algorithm.replace('_', ' ')} · ${t.people} synthetic people` : ''}</p></Card>
      </div>

      {t && (
        <Card className="space-y-4">
          {t.change && (
            <div className="rounded-2xl bg-sage-50 px-4 py-3 text-sm dark:bg-sage-900/60">
              <p className="font-semibold">What changed in {training!.version}</p>
              <p className="mt-0.5">{t.change}</p>
            </div>
          )}
          <div>
            <h2 className="font-semibold">Training report — held-out people ({t.testPeople} people, {t.testRows.toLocaleString()} days)</h2>
            <p className="text-sm text-ink-500">Predicts: {t.label}. {pc(t.prevalence)} of days were followed by such a week.</p>
          </div>
          <table className="w-full text-left text-sm">
            <thead className="text-ink-500"><tr><th className="py-2 font-medium">Model</th><th className="py-2 text-right font-medium">AUC</th><th className="py-2 text-right font-medium">Brier</th><th className="py-2 text-right font-medium">Accuracy</th><th className="py-2 text-right font-medium">“High” precision</th><th className="py-2 text-right font-medium">“High” recall</th></tr></thead>
            <tbody>
              <Row name="Logistic regression (exported)" s={t.logisticRegression} strong />
              <Row name="Gradient boosting (compared)" s={t.gradientBoosting} />
              <tr className="border-t border-sand-200 dark:border-ink-700"><td className="py-2">{t.rules ?? 'Rules v1'} (for reference)</td><td className="py-2 text-right tabular-nums">{f2(t.rulesAuc ?? t.rulesV1Auc)}</td><td colSpan={4} className="py-2 text-right text-ink-500">compares each day with the person’s own last 14 days only</td></tr>
            </tbody>
          </table>
          <div>
            <h3 className="text-sm font-semibold">Strongest signals</h3>
            <ul className="mt-2 grid gap-1 text-sm sm:grid-cols-2">
              {t.topFeatures.map((f) => (
                <li key={f.feature} className="flex justify-between gap-3 rounded-xl bg-sand-100 px-3 py-1.5 dark:bg-ink-950">
                  <span>{FEATURE_LABEL[f.feature] ?? f.feature}</span>
                  <span className="tabular-nums text-ink-500">{f.weight > 0 ? 'raises' : 'lowers'} · {Math.abs(f.weight).toFixed(2)}</span>
                </li>
              ))}
            </ul>
          </div>
        </Card>
      )}

      <Card className="space-y-3">
        <h2 className="font-semibold">Validation against real Weekly Progress answers</h2>
        <p className="text-sm text-ink-500">Each scored day is paired with the person’s next Weekly Progress (total 5 or more = “some signs to watch” or harder). Runs every Monday on a long-running server, or with the button above. Older rows were checked against the retired weekly questions.</p>
        {evals.length === 0 ? <p className="text-ink-500">No evaluations yet.</p> : (
          <table className="w-full text-left text-sm">
            <thead className="text-ink-500"><tr><th className="py-2 font-medium">When</th><th className="py-2 text-right font-medium">Days</th><th className="py-2 text-right font-medium">People</th><th className="py-2 text-right font-medium">ML AUC</th><th className="py-2 text-right font-medium">Rules AUC</th><th className="py-2 text-right font-medium">Brier</th></tr></thead>
            <tbody>
              {evals.map((r: Report) => {
                const m = r.metrics as Evaluation;
                return (
                  <tr key={r.id} className="border-t border-sand-200 dark:border-ink-700">
                    <td className="py-2">{new Date(r.createdAt).toLocaleString()}{m.note && <span className="block text-xs text-amber-800 dark:text-amber-200">{m.note}</span>}</td>
                    <td className="py-2 text-right tabular-nums">{m.rows}</td><td className="py-2 text-right tabular-nums">{m.people}</td>
                    <td className="py-2 text-right font-semibold tabular-nums">{f2(m.mlAuc)}</td><td className="py-2 text-right tabular-nums">{f2(m.rulesAuc ?? m.rulesV1Auc)}</td><td className="py-2 text-right tabular-nums">{f2(m.brier)}</td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        )}
        <p className="text-xs text-ink-500">AUC: 0.5 is chance, 1.0 is perfect. Brier: lower is better. These are demo data — not clinical validation.</p>
      </Card>
    </div>
  );
}

function Row({ name, s, strong }: { name: string; s: Scores; strong?: boolean }) {
  return (
    <tr className="border-t border-sand-200 dark:border-ink-700">
      <td className={strong ? 'py-2 font-semibold' : 'py-2'}>{name}</td>
      <td className="py-2 text-right tabular-nums">{f2(s.auc)}</td><td className="py-2 text-right tabular-nums">{f2(s.brier)}</td>
      <td className="py-2 text-right tabular-nums">{pc(s.accuracy)}</td><td className="py-2 text-right tabular-nums">{pc(s.precisionHigh)}</td><td className="py-2 text-right tabular-nums">{pc(s.recallHigh)}</td>
    </tr>
  );
}
