import { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, type Schemas } from '../../api/client';
import { Button, Card, Choice, ErrorText, Spinner } from '../../components/ui';

type Verdict = 'improving' | 'stable' | 'worsening' | null;

/**
 * Monthly PHQ-9 + GAD-7 (spec §7.7), one question at a time. The patient sees only a soft verdict;
 * a self-harm answer opens Emergency Support straight away (server-side).
 */
export function MonthlyCheck() {
  const { t, i18n } = useTranslation();
  const nav = useNavigate();
  const qc = useQueryClient();
  const bn = i18n.language === 'bn';
  const due = useQuery({ queryKey: ['assessments', 'due'], queryFn: () => call(api.GET('/assessments/due')) });
  const [started, setStarted] = useState(false);
  const [i, setI] = useState(0);
  const [answers, setAnswers] = useState<Record<string, number>>({});
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<unknown>(null);
  const [verdict, setVerdict] = useState<Verdict | undefined>(undefined);

  if (due.isPending) return <Spinner />;
  if (due.error) return <ErrorText error={due.error} />;
  const d = due.data;
  const questions: Schemas['Question'][] = [...d.phq9.questions, ...d.gad7.questions];
  const q = questions[i];
  const last = i === questions.length - 1;
  const pct = Math.round(((i + 1) / questions.length) * 100);
  const options = (q?.options ?? []) as { value: number; label: string; labelBn?: string }[];

  const header = (
    <header>
      <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('monthly.title')}</h1>
      <p className="mt-1 text-ink-500 dark:text-sand-200">{t('monthly.subtitle')}</p>
    </header>
  );

  if (verdict !== undefined) {
    return (
      <div className="mx-auto max-w-2xl space-y-6">
        {header}
        <Card className="space-y-4">
          <h2 className="text-xl font-semibold">{t('monthly.result.title')}</h2>
          <p className="text-lg">{t(`monthly.result.${verdict ?? 'null'}`)}</p>
          <div className="flex flex-wrap gap-2">
            {verdict === 'worsening' && <Link to="/app/support" className="inline-flex min-h-12 items-center rounded-2xl bg-rose-50 px-5 font-medium text-rose-700 ring-1 ring-rose-100 hover:bg-rose-100">{t('monthly.openSupport')}</Link>}
            <Link to="/app" className="inline-flex min-h-12 items-center rounded-2xl bg-sage-600 px-5 font-medium text-white hover:bg-sage-700">{t('monthly.backHome')}</Link>
          </div>
        </Card>
      </div>
    );
  }

  if (!d.due) {
    return (
      <div className="mx-auto max-w-2xl space-y-6">
        {header}
        <Card><p>{t('monthly.notDue', { date: new Date(d.nextDueAt).toLocaleDateString(i18n.language, { day: 'numeric', month: 'long' }) })}</p></Card>
      </div>
    );
  }

  if (!started) {
    return (
      <div className="mx-auto max-w-2xl space-y-6">
        {header}
        <Button onClick={() => setStarted(true)}>{t('monthly.start')}</Button>
      </div>
    );
  }

  const finish = async () => {
    setSaving(true);
    setError(null);
    try {
      const pick = (set: Schemas['QuestionSet']) => ({ setId: set.id, answers: set.questions.map((x) => ({ questionId: x.id, value: answers[x.id] })) });
      const res = await call(api.POST('/assessments', { body: { source: 'web', phq9: pick(d.phq9), gad7: pick(d.gad7) } }));
      void qc.invalidateQueries({ queryKey: ['assessments'] });
      if (res.supportEvent) void qc.invalidateQueries({ queryKey: ['support'] });
      if (res.supportEvent?.level === 'emergency') return nav(`/app/support?event=${res.supportEvent.id}`, { replace: true });
      setVerdict((res.assessment.verdict ?? null) as Verdict);
    } catch (e) {
      setError(e);
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="mx-auto max-w-2xl space-y-6">
      {header}
      <div>
        <div className="flex items-center justify-between text-sm">
          <span className="font-semibold text-sage-700 dark:text-sage-200" aria-live="polite">{t('monthly.progress', { n: i + 1, total: questions.length })}</span>
          <span className="text-ink-500">{pct}%</span>
        </div>
        <div className="mt-2 h-1.5 rounded-full bg-sand-200 dark:bg-ink-700"><div className="h-full rounded-full bg-sage-600 transition-all" style={{ width: `${pct}%` }} /></div>
      </div>
      <Card className="space-y-5">
        <fieldset>
          <p className="mb-1 text-sm text-ink-500 dark:text-sand-200">{t('monthly.prompt')}</p>
          <legend className="sr-only">{(bn && q.textBn) || q.text}</legend>
          <p aria-hidden className="mb-5 text-2xl font-semibold leading-snug">{(bn && q.textBn) || q.text}</p>
          <div role="radiogroup" className="grid gap-3">
            {options.map((o) => (
              <Choice key={o.value} name={q.key} selected={answers[q.id] === o.value} onClick={() => {
                setAnswers((a) => ({ ...a, [q.id]: o.value }));
                const at = i;
                if (at < questions.length - 1) setTimeout(() => setI((x) => (x === at ? x + 1 : x)), 180);
              }}>{(bn && o.labelBn) || o.label}</Choice>
            ))}
          </div>
        </fieldset>
        <ErrorText error={error} />
        <div className="flex gap-3 border-t border-sand-200 pt-5 dark:border-ink-700">
          <Button variant="secondary" className="flex-1" disabled={i === 0 || saving} onClick={() => setI((x) => x - 1)}>{t('common.back')}</Button>
          {last ? (
            <Button className="flex-[2]" disabled={answers[q.id] === undefined || saving} onClick={() => void finish()}>{saving ? t('common.saving') : t('monthly.finish')}</Button>
          ) : (
            <Button className="flex-[2]" disabled={answers[q.id] === undefined} onClick={() => setI((x) => x + 1)}>{t('common.next')}</Button>
          )}
        </div>
      </Card>
    </div>
  );
}
