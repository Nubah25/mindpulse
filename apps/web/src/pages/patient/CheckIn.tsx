import { useEffect, useState, type ReactNode } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, type Question } from '../../api/client';
import { useAuth } from '../../auth/AuthContext';
import { Button, Card, ErrorText, Segmented, Spinner, cx } from '../../components/ui';

type Kind = 'daily' | 'weekly';
type Value = number | string | boolean;

const FACES = ['☹', '🙁', '😐', '🙂', '😀'];
/** The small label above each weekly question. */
const WEEKLY_TAG: Record<string, 'mood' | 'anxiety' | 'energy' | 'safety'> = {
  weekly_q1: 'mood', weekly_q2: 'mood', weekly_q3: 'anxiety', weekly_q4: 'energy', weekly_q5: 'safety',
};

/** Daily & Weekly check-ins on one screen, switched by the tabs at the top. */
export function CheckIn() {
  const { t } = useTranslation();
  const [params, setParams] = useSearchParams();
  const kind: Kind = params.get('kind') === 'weekly' ? 'weekly' : 'daily';
  return (
    <div className="mx-auto max-w-2xl space-y-5">
      <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{kind === 'weekly' ? t('checkin.weeklyTitle') : t('checkin.title')}</h1>
      <Segmented
        label={t('checkin.title')}
        value={kind}
        onChange={(k) => setParams(k === 'weekly' ? { kind: 'weekly' } : {}, { replace: true })}
        options={[{ value: 'daily', label: t('checkin.daily') }, { value: 'weekly', label: t('checkin.weekly') }]}
      />
      <CheckinForm key={kind} kind={kind} />
    </div>
  );
}

function CheckinForm({ kind }: { kind: Kind }) {
  const { t, i18n } = useTranslation();
  const nav = useNavigate();
  const qc = useQueryClient();
  const bn = i18n.language === 'bn';
  const { me } = useAuth();
  const usualSleep = me?.profile?.usualSleepHours ?? 7;
  const [answers, setAnswers] = useState<Record<string, Value>>({});
  const [saved, setSaved] = useState(false);
  const [showMissing, setShowMissing] = useState(false);

  const next = useQuery({ queryKey: ['checkin', 'next', kind], queryFn: () => call(api.GET('/checkins/next', { params: { query: { kind } } })) });
  const qs = next.data?.set.questions ?? [];

  // The sleep slider always has a value, so start it at the person's usual sleep.
  useEffect(() => {
    const sleep = qs.find((q) => q.answerType === 'slider');
    if (sleep && answers[sleep.id] === undefined) setAnswers((a) => ({ ...a, [sleep.id]: usualSleep }));
  }, [qs, answers, usualSleep]);

  const submit = useMutation({
    mutationFn: () =>
      call(api.POST('/checkins', { body: { kind, setId: next.data!.set.id, source: 'web', answers: qs.map((q) => ({ questionId: q.id, value: answers[q.id] })) } })),
    onSuccess: async (res) => {
      await qc.invalidateQueries({ queryKey: ['checkin'] });
      void qc.invalidateQueries({ queryKey: ['checkins'] });
      void qc.invalidateQueries({ queryKey: ['risk'] });
      // Weekly Q5 > 0 (or any emergency) opens Emergency Support straight away.
      if (res.supportEvent?.level === 'emergency') return nav(`/app/support?event=${res.supportEvent.id}`, { replace: true });
      if (res.supportEvent) void qc.invalidateQueries({ queryKey: ['support'] });
      setSaved(true);
      setAnswers({});
      window.scrollTo({ top: 0 });
    },
  });

  if (next.isPending) return <Spinner />;
  if (next.error) return <ErrorText error={next.error} />;

  const set = (q: Question, v: Value) => {
    setSaved(false);
    setAnswers((a) => ({ ...a, [q.id]: v }));
  };
  const complete = qs.every((q) => answers[q.id] !== undefined);
  const text = (q: Question) => (bn && q.textBn) || q.text;

  return (
    <form
      className="space-y-4"
      onSubmit={(e) => {
        e.preventDefault();
        if (!complete) return setShowMissing(true);
        submit.mutate();
      }}
    >
      {saved && (
        <p role="status" className="rounded-2xl bg-sage-50 px-4 py-3 text-sage-900 ring-1 ring-sage-100 dark:bg-sage-900 dark:text-sage-50 dark:ring-sage-800">
          {kind === 'daily' ? t('checkin.savedDaily') : t('checkin.savedWeekly')}
        </p>
      )}
      {!saved && !next.data.due && (
        <p className="text-sm text-ink-500 dark:text-sand-200">
          {kind === 'daily'
            ? t('checkin.doneToday')
            : t('checkin.weeklyNotDue', { when: next.data.lastSubmittedAt ? new Date(next.data.lastSubmittedAt).toLocaleDateString(i18n.language, { weekday: 'long', day: 'numeric', month: 'short' }) : '' })}
        </p>
      )}

      {kind === 'weekly' && (
        <div className="space-y-1">
          <p className="text-ink-700 dark:text-sand-200">{t('checkin.weeklyIntro')}</p>
          <p className="text-sm text-ink-500">{t('checkin.weeklyScale')}</p>
        </div>
      )}

      {qs.map((q) => {
        const v = answers[q.id];
        const missing = showMissing && v === undefined;
        if (kind === 'weekly') return <WeeklyItem key={q.id} q={q} text={text(q)} value={v as number | undefined} onChange={(x) => set(q, x)} missing={missing} />;
        return (
          <QuestionCard key={q.id} title={text(q)} missing={missing} id={q.id}>
            <DailyInput q={q} value={v} onChange={(x) => set(q, x)} />
          </QuestionCard>
        );
      })}

      {showMissing && !complete && <p role="alert" className="text-sm text-rose-600">{t('checkin.answerAll')}</p>}
      <ErrorText error={submit.error} />
      <Button type="submit" block disabled={submit.isPending}>
        {submit.isPending ? t('common.saving') : kind === 'daily' ? t('checkin.submitDaily') : t('checkin.submitWeekly')}
      </Button>
    </form>
  );
}

function QuestionCard({ title, children, missing, id, className, tag }: { title: string; children: ReactNode; missing?: boolean; id: string; className?: string; tag?: ReactNode }) {
  return (
    <Card className={cx('space-y-3 !p-5', missing && '!ring-2 !ring-rose-200', className)}>
      <fieldset aria-labelledby={`q-${id}`}>
        <legend id={`q-${id}`} className="mb-3 font-medium">{tag}{title}</legend>
        {children}
      </fieldset>
    </Card>
  );
}

function DailyInput({ q, value, onChange }: { q: Question; value: Value | undefined; onChange(v: Value): void }) {
  const { t } = useTranslation();
  const opts = (q.options ?? {}) as { min?: number; max?: number; step?: number; labels?: string[] };

  if (q.answerType === 'slider') {
    const min = opts.min ?? 0;
    const max = opts.max ?? 12;
    const n = typeof value === 'number' ? value : 0;
    return (
      <div>
        <div className="flex items-center gap-3">
          <input
            type="range" min={min} max={max} step={opts.step ?? 0.5} value={n}
            onChange={(e) => onChange(Number(e.target.value))}
            aria-labelledby={`q-${q.id}`} aria-valuetext={t('checkin.hours', { n })}
            className="h-2 flex-1 accent-sage-600"
          />
          <span className="min-w-14 rounded-xl bg-sage-50 px-2 py-1 text-center font-semibold text-sage-800 dark:bg-sage-900 dark:text-sage-50">{t('checkin.hours', { n })}</span>
        </div>
        <div className="mt-1 flex justify-between text-xs text-ink-500"><span>{t('checkin.hours', { n: min })}</span><span>{t('checkin.hours', { n: max })}</span></div>
      </div>
    );
  }

  if (q.answerType === 'faces') {
    const labels = opts.labels ?? [];
    return (
      <div role="radiogroup" className="flex justify-between gap-1">
        {FACES.map((f, i) => {
          const sel = value === i + 1;
          return (
            <button
              key={f} type="button" role="radio" aria-checked={sel} aria-label={labels[i] ?? String(i + 1)} onClick={() => onChange(i + 1)}
              className={cx(
                'grid h-14 w-14 place-items-center rounded-full text-3xl transition focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200',
                sel ? 'scale-110 bg-sage-100 ring-2 ring-sage-600 dark:bg-sage-900' : 'opacity-50 hover:opacity-90',
              )}
            >
              <span aria-hidden>{f}</span>
            </button>
          );
        })}
      </div>
    );
  }

  const choices: { v: Value; label: string }[] =
    q.answerType === 'yes_no'
      ? [{ v: true, label: t('checkin.yes') }, { v: false, label: t('checkin.no') }]
      : [{ v: 'yes', label: t('checkin.yes') }, { v: 'some', label: t('checkin.some') }, { v: 'no', label: t('checkin.no') }];
  return (
    <div role="radiogroup" className="flex gap-2">
      {choices.map((c) => <Pill key={String(c.v)} selected={value === c.v} onClick={() => onChange(c.v)}>{c.label}</Pill>)}
    </div>
  );
}

function Pill({ selected, onClick, children, danger }: { selected: boolean; onClick(): void; children: ReactNode; danger?: boolean }) {
  return (
    <button
      type="button" role="radio" aria-checked={selected} onClick={onClick}
      className={cx(
        'min-h-11 flex-1 rounded-full border-2 px-3 text-base font-medium transition focus:outline-none focus-visible:ring-4',
        danger
          ? selected ? 'border-rose-600 bg-white text-rose-700 focus-visible:ring-rose-100 dark:bg-ink-900 dark:text-rose-100' : 'border-rose-100 bg-white text-rose-600 hover:border-rose-500 focus-visible:ring-rose-100 dark:border-rose-700/40 dark:bg-ink-900'
          : selected ? 'border-sage-600 bg-sage-50 text-sage-900 focus-visible:ring-sage-200 dark:bg-sage-900 dark:text-sage-50' : 'border-sand-200 bg-white hover:border-sage-300 focus-visible:ring-sage-200 dark:border-ink-700 dark:bg-ink-900',
      )}
    >
      {children}
    </button>
  );
}

function WeeklyItem({ q, text, value, onChange, missing }: { q: Question; text: string; value: number | undefined; onChange(v: number): void; missing: boolean }) {
  const { t } = useTranslation();
  const tag = WEEKLY_TAG[q.key] ?? 'mood';
  const safety = q.isSafetyItem || tag === 'safety';
  return (
    <QuestionCard
      id={q.id}
      title={text}
      missing={missing}
      className={safety ? '!bg-rose-50 !ring-rose-100 dark:!bg-rose-700/20 dark:!ring-rose-700/40' : undefined}
      tag={<span className={cx('mb-1 block text-xs font-semibold uppercase tracking-wide', safety ? 'text-rose-600 dark:text-rose-100' : 'text-sage-600 dark:text-sage-300')}>{t(`checkin.tags.${tag}`)}</span>}
    >
      {safety && <p className="-mt-1 mb-3 text-sm text-ink-500 dark:text-sand-200">{t('checkin.safetyNote')}</p>}
      <div role="radiogroup" className="flex gap-2">
        {[0, 1, 2, 3].map((n) => (
          <Pill key={n} danger={safety} selected={value === n} onClick={() => onChange(n)}>{n}</Pill>
        ))}
      </div>
    </QuestionCard>
  );
}
