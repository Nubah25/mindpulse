import { useMemo, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { api, call, type Schemas } from '../../api/client';
import { Button, Card, ErrorText, Input, PageTitle, Spinner, cx } from '../../components/ui';

type QSet = Schemas['AdminQuestionSet'];
type Opt = { value: number | string | boolean; label: string; labelBn?: string };
const TYPE_LABEL: Record<string, string> = {
  weekly_progress: 'Weekly Progress', baseline: 'Sign-up screening', monthly_phq9: 'Monthly PHQ-9', monthly_gad7: 'Monthly GAD-7', monthly_extra: 'Monthly extra',
  daily: 'Retired: routine questions (before Weekly Progress)', weekly: 'Retired: weekly questions (before Weekly Progress)',
};
/** Weekly Progress first, the legacy check-in sets last. */
const ORDER = ['weekly_progress', 'baseline', 'monthly_phq9', 'monthly_gad7', 'monthly_extra', 'weekly', 'daily'];

/**
 * Versioned question-set editor (spec §8). Saving creates a new version and makes it active; past
 * answers keep the version they were given with. Only wording can change — keys, answer types,
 * option values and safety items are fixed because scoring and crisis rules depend on them.
 */
export function QuestionSets() {
  const q = useQuery({ queryKey: ['admin', 'question-sets'], queryFn: () => call(api.GET('/admin/question-sets')) });
  const types = useMemo(() => [...new Set(q.data?.map((s) => s.type) ?? [])].sort((a, b) => ORDER.indexOf(a) - ORDER.indexOf(b)), [q.data]);
  const [type, setType] = useState<string>('weekly_progress');
  const [saved, setSaved] = useState<number | null>(null); // lives here: the editor remounts on the new version
  if (q.isPending) return <Spinner />;
  if (!q.data) return <ErrorText error={q.error} />;
  const versions = q.data.filter((s) => s.type === type);
  const active = versions.find((s) => s.isActive);
  return (
    <div className="space-y-6">
      <PageTitle subtitle="Edit the wording patients see, in English and Bangla. Saving makes a new version; answers already given stay linked to the version they saw.">Question sets</PageTitle>
      <div role="tablist" aria-label="Question set" className="flex flex-wrap gap-2">
        {types.map((t) => (
          <button key={t} role="tab" aria-selected={type === t} onClick={() => { setType(t); setSaved(null); }}
            className={cx('min-h-10 rounded-full px-4 text-sm font-medium', type === t ? 'bg-sage-600 text-white' : 'bg-white ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700')}>
            {TYPE_LABEL[t] ?? t}
          </button>
        ))}
      </div>
      <div className="grid gap-6 xl:grid-cols-[1fr_18rem]">
        <div className="space-y-4">
          {saved != null && <p role="status" className="rounded-2xl bg-sage-50 px-4 py-3 text-sm text-sage-800 dark:bg-sage-900 dark:text-sage-50">Saved as version {saved} and now live.</p>}
          {active?.scoringKey && (
            <p className="rounded-2xl bg-sand-100 px-4 py-3 text-sm dark:bg-ink-950">
              Scoring <strong>{active.scoringKey}</strong> is locked: wording and translations can change, but question keys, order and option
              scores can’t. Every wording version shares this scoring, so weeks stay comparable.
            </p>
          )}
          {active ? <Editor key={active.id} set={active} onSaved={setSaved} />
            : versions.some((v) => v.legacy) ? <p className="text-ink-700 dark:text-sand-200">Replaced by Weekly Progress. Kept read-only so past answers stay readable in reports and exports.</p>
              : <p>No active version.</p>}
        </div>
        <Card className="h-fit space-y-2">
          <h2 className="font-semibold">Versions</h2>
          <ul className="space-y-1 text-sm">
            {versions.map((v) => (
              <li key={v.id} className="flex items-center justify-between gap-2">
                <span>v{v.version}{v.isActive && <span className="ml-2 rounded-full bg-sage-100 px-2 py-0.5 text-xs font-semibold text-sage-900">active</span>}</span>
                <span className="text-ink-500">{v.uses} {v.uses === 1 ? 'use' : 'uses'} · {new Date(v.createdAt).toLocaleDateString()}</span>
              </li>
            ))}
          </ul>
        </Card>
      </div>
    </div>
  );
}

function Editor({ set, onSaved }: { set: QSet; onSaved(version: number): void }) {
  const qc = useQueryClient();
  const initial = () => set.questions.map((q) => ({ key: q.key, text: q.text, textBn: q.textBn ?? '', options: Array.isArray(q.options) ? (q.options as Opt[]).map((o) => ({ ...o })) : null }));
  const [draft, setDraft] = useState(initial);
  const dirty = JSON.stringify(draft) !== JSON.stringify(initial());
  const save = useMutation({
    mutationFn: () => call(api.POST('/admin/question-sets/{id}/versions', {
      params: { path: { id: set.id } },
      body: { questions: draft.map((d) => ({ key: d.key, text: d.text, textBn: d.textBn.trim() || null, ...(d.options && { options: d.options }) })) },
    })),
    onSuccess: (r) => {
      onSaved(r.version);
      void qc.invalidateQueries({ queryKey: ['admin', 'question-sets'] });
    },
  });
  const update = (i: number, patch: Partial<(typeof draft)[number]>) => setDraft((d) => d.map((x, j) => (j === i ? { ...x, ...patch } : x)));
  const setOpt = (i: number, k: number, patch: Partial<Opt>) => update(i, { options: draft[i].options!.map((o, j) => (j === k ? { ...o, ...patch } : o)) });

  return (
    <div className="space-y-4">
      {set.questions.map((q, i) => (
        <Card key={q.id} className="space-y-3">
          <div className="flex flex-wrap items-center gap-2 text-xs text-ink-500">
            <span className="font-mono">{q.order}. {q.key}</span>
            <span className="rounded-full bg-sand-100 px-2 py-0.5 dark:bg-ink-950">{q.answerType.replace(/_/g, ' ')}</span>
            {q.isSafetyItem && <span className="rounded-full bg-rose-50 px-2 py-0.5 font-semibold text-rose-700">safety item — any answer above 0 opens Emergency Support</span>}
          </div>
          <label className="block text-sm font-medium">English
            <textarea rows={2} className="mt-1 w-full rounded-xl border border-sand-300 bg-white p-3 font-normal dark:border-ink-700 dark:bg-ink-950" value={draft[i].text} onChange={(e) => update(i, { text: e.target.value })} />
          </label>
          <label className="block text-sm font-medium">Bangla
            <textarea rows={2} lang="bn" className="mt-1 w-full rounded-xl border border-sand-300 bg-white p-3 font-normal dark:border-ink-700 dark:bg-ink-950" value={draft[i].textBn} onChange={(e) => update(i, { textBn: e.target.value })} />
          </label>
          {draft[i].options && (
            <details className="text-sm">
              <summary className="cursor-pointer font-medium text-sage-700 dark:text-sage-200">Answer labels ({draft[i].options!.length})</summary>
              <div className="mt-2 space-y-2">
                {draft[i].options!.map((o, k) => (
                  <div key={k} className="grid grid-cols-[3rem_1fr_1fr] items-center gap-2">
                    <span className="font-mono text-xs text-ink-500" title="Value used for scoring — fixed">{String(o.value)}</span>
                    <Input aria-label={`Label ${k + 1}`} value={o.label} onChange={(e) => setOpt(i, k, { label: e.target.value })} />
                    <Input aria-label={`Bangla label ${k + 1}`} lang="bn" value={o.labelBn ?? ''} onChange={(e) => setOpt(i, k, { labelBn: e.target.value || undefined })} />
                  </div>
                ))}
              </div>
            </details>
          )}
        </Card>
      ))}
      <ErrorText error={save.error} />
      <div className="sticky bottom-4 flex justify-end gap-2 rounded-2xl bg-white/95 p-2 shadow-md ring-1 ring-sand-200 backdrop-blur dark:bg-ink-900/95 dark:ring-ink-700">
        <Button variant="ghost" disabled={!dirty || save.isPending} onClick={() => setDraft(initial())}>Undo changes</Button>
        <Button disabled={!dirty || save.isPending} onClick={() => { if (window.confirm(`Save as version ${set.version + 1}? Patients will see the new wording from now on.`)) save.mutate(); }}>
          {save.isPending ? 'Saving…' : `Save as v${set.version + 1}`}
        </Button>
      </div>
    </div>
  );
}
