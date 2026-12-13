import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call } from '../../api/client';
import { Button, Card, Choice, ErrorText, Spinner } from '../../components/ui';
import { useTapBurstGuard } from '../../lib/tapBurst';

/**
 * Step 2 of sign-up: the short screening (PHQ-4 + the PHQ-9 self-harm item), one question at a
 * time. A self-harm answer or a severe score opens Emergency Support before home (server-side).
 */
export function Onboarding() {
  const { t, i18n } = useTranslation();
  const nav = useNavigate();
  const qc = useQueryClient();
  const [answers, setAnswers] = useState<Record<string, number>>({});
  const [qIndex, setQIndex] = useState(0);
  const [saving, setSaving] = useState(false);
  const [submitError, setSubmitError] = useState<unknown>(null);
  const accept = useTapBurstGuard();

  const baseline = useQuery({ queryKey: ['qs', 'baseline'], queryFn: () => call(api.GET('/question-sets/{type}/active', { params: { path: { type: 'baseline' } } })) });

  if (baseline.isPending) return <Spinner />;
  if (baseline.error) return <ErrorText error={baseline.error} />;
  const questions = baseline.data.questions;
  const q = questions[Math.min(qIndex, questions.length - 1)];
  const bn = i18n.language === 'bn';
  const last = qIndex === questions.length - 1;
  const answered = q && answers[q.id] !== undefined;
  const pct = Math.round(((qIndex + 1) / questions.length) * 100);
  const options = (q?.options ?? []) as { value: number; label: string; labelBn?: string }[];

  const finish = async () => {
    if (!questions.every((x) => answers[x.id] !== undefined)) return;
    setSaving(true);
    setSubmitError(null);
    try {
      const res = await call(api.POST('/me/onboarding', {
        body: { source: 'web', baseline: { setId: baseline.data.id, answers: questions.map((x) => ({ questionId: x.id, value: answers[x.id] })) } },
      }));
      // Safety rule §7.1: open Emergency Support before home. Update the cached profile and navigate in
      // the same tick, or the onboarding route guard would redirect to /app first.
      const target = res.supportEvent?.level === 'emergency' ? `/app/support?event=${res.supportEvent.id}` : '/app';
      qc.setQueryData(['me'], res.me);
      nav(target, { replace: true });
    } catch (e) {
      setSubmitError(e);
      setSaving(false);
    }
  };

  return (
    <div className="mx-auto max-w-2xl space-y-6 p-4 py-8">
      <header>
        <p className="text-sm font-semibold uppercase tracking-wide text-sage-600 dark:text-sage-300">{t('screening.step')}</p>
        <h1 className="mt-1 text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('screening.title')}</h1>
        <p className="mt-1 text-ink-500 dark:text-sand-200">{t('screening.subtitle')}</p>
        <div className="mt-5 flex items-center justify-between text-sm">
          <span className="font-semibold text-sage-700 dark:text-sage-200" aria-live="polite">{t('onboarding.baselineProgress', { n: qIndex + 1, total: questions.length })}</span>
          <span className="text-ink-500">{pct}%</span>
        </div>
        <div className="mt-2 h-1.5 rounded-full bg-sand-200 dark:bg-ink-700"><div className="h-full rounded-full bg-sage-600 transition-all" style={{ width: `${pct}%` }} /></div>
      </header>

      <Card className="space-y-5">
        {q && (
          <fieldset>
            <p className="mb-1 text-sm text-ink-500 dark:text-sand-200">{t('onboarding.baselinePrompt')}</p>
            <legend className="sr-only">{(bn && q.textBn) || q.text}</legend>
            <p aria-hidden className="mb-5 text-2xl font-semibold leading-snug">{(bn && q.textBn) || q.text}</p>
            <div role="radiogroup" className="grid gap-3">
              {options.map((o) => (
                <Choice key={o.value} name={q.key} selected={answers[q.id] === o.value} onClick={() => {
                  // The tail of a double tap must not answer the question that just appeared under the finger.
                  if (!accept(qIndex)) return;
                  setAnswers((a) => ({ ...a, [q.id]: o.value }));
                  // Advance only if still on the question just answered — double taps must not skip or overshoot.
                  const at = qIndex;
                  if (at < questions.length - 1) setTimeout(() => setQIndex((i) => (i === at ? i + 1 : i)), 180);
                }}>{(bn && o.labelBn) || o.label}</Choice>
              ))}
            </div>
          </fieldset>
        )}
        <ErrorText error={submitError} />
        <div className="flex gap-3 border-t border-sand-200 pt-5 dark:border-ink-700">
          <Button type="button" variant="secondary" className="flex-1" disabled={qIndex === 0 || saving} onClick={() => setQIndex((i) => i - 1)}>{t('common.back')}</Button>
          {last ? (
            <Button type="button" className="flex-[2]" disabled={!answered || saving} onClick={() => void finish()}>{saving ? t('common.saving') : t('onboarding.finish')}</Button>
          ) : (
            <Button type="button" className="flex-[2]" disabled={!answered} onClick={() => setQIndex((i) => i + 1)}>{t('common.next')}</Button>
          )}
        </div>
      </Card>
    </div>
  );
}
