/**
 * Weekly Progress (replaces the daily and weekly check-ins). Not a diagnosis: five questions about the past
 * 7 days, scored on the server only, a conditional safety follow-up, and a calm view of how things change
 * week to week. The disclaimer is on every result screen.
 */
import { useEffect, useRef, useState, type ReactNode } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, ApiError, type Schemas } from '../../api/client';
import { Button, Card, ErrorText, PageTitle, Spinner, cx } from '../../components/ui';
import { WeeklyProgressCard, wpKeys } from '../../weeklyProgress/shared';
import { useTapBurstGuard } from '../../lib/tapBurst';

type Questions = Schemas['WeeklyProgressQuestions'];
type Question = Schemas['WpQuestion'];
type Rec = Schemas['WeeklyProgressRecord'];
type Result = Schemas['WeeklyProgressResult'];
type Scores = Schemas['WpScores'];
type Item = keyof Scores;
type Band = Rec['band'];
type Option = { value: number | string; label: string; labelBn?: string | null };

const ITEMS: Item[] = ['wp_overall', 'wp_sleep', 'wp_interest', 'wp_energy', 'wp_mood'];

// Calm band colours — the hardest band uses the warm warning tone, never alarm red (§6.4).
const BAND_TEXT: Record<Band, string> = { low: 'text-sage-700 dark:text-sage-200', moderate: 'text-amber-800 dark:text-amber-200', high: 'text-orange-800 dark:text-orange-200' };
const BAND_BG: Record<Band, string> = { low: 'bg-sage-50 dark:bg-sage-900/50', moderate: 'bg-amber-50 dark:bg-amber-900/30', high: 'bg-orange-50 dark:bg-orange-900/30' };
const ZONE_FILL: Record<Band, string> = { low: 'fill-sage-100 dark:fill-sage-900/60', moderate: 'fill-amber-100/80 dark:fill-amber-900/40', high: 'fill-orange-100/80 dark:fill-orange-900/40' };

/** The server's `showWhen` rule: {item, min} | {item, equals} | {totalMin} | {anyOf: [...]}. */
export function ruleApplies(rule: unknown, answers: Partial<Scores>): boolean {
  if (!rule || typeof rule !== 'object') return false;
  const r = rule as { anyOf?: unknown[]; totalMin?: number; item?: Item; min?: number; equals?: number };
  if (Array.isArray(r.anyOf)) return r.anyOf.some((x) => ruleApplies(x, answers));
  if (typeof r.totalMin === 'number') return Object.values(answers).reduce((s, v) => s + (v ?? 0), 0) >= r.totalMin;
  const v = r.item ? answers[r.item] : undefined;
  if (v === undefined) return false;
  if (typeof r.min === 'number') return v >= r.min;
  if (typeof r.equals === 'number') return v === r.equals;
  return false;
}

/** Hardest area this week, and the one that improved most vs last week (same rule as the API). */
export function areasOf(s: Scores, prev?: Scores | null) {
  let hardest: Item | null = null;
  for (const k of ITEMS) if (s[k] > 0 && (hardest === null || s[k] > s[hardest])) hardest = k;
  let improved: Item | null = null;
  if (prev) for (const k of ITEMS) {
    const d = prev[k] - s[k];
    if (d > 0 && (improved === null || d > prev[improved] - s[improved])) improved = k;
  }
  return { hardest, improved };
}

const label = (o: Option, lang: string) => (lang === 'bn' && o.labelBn ? o.labelBn : o.label);
const qText = (q: Question, lang: string) => (lang === 'bn' && q.textBn ? q.textBn : q.text);

export function Disclaimer() {
  const { t } = useTranslation();
  return (
    <p className="rounded-2xl bg-sand-100 px-4 py-3 text-sm text-ink-700 dark:bg-ink-950 dark:text-sand-200">
      <span aria-hidden>ⓘ </span>{t('weeklyProgress.disclaimer')}{' '}
      <Link to="/app/support" className="font-medium text-sage-700 underline dark:text-sage-200">{t('weeklyProgress.supportLink')}</Link>
    </p>
  );
}

// ───────────── Progress tab ─────────────

export function WeeklyProgress() {
  const { t } = useTranslation();
  const history = useQuery({ queryKey: wpKeys.history, queryFn: () => call(api.GET('/weekly-progress/history', { params: { query: { weeks: 12 } } })) });
  const weeks = history.data?.weeks ?? [];
  const done = weeks.filter((w) => w.record);
  const latest = done.at(-1)?.record ?? null;
  const prev = done.at(-2)?.record ?? null;
  return (
    <div className="mx-auto max-w-3xl space-y-5">
      <PageTitle subtitle={t('weeklyProgress.subtitle')}>{t('weeklyProgress.title')}</PageTitle>
      <WeeklyProgressCard />
      {history.isPending ? <Spinner /> : history.error ? <ErrorText error={history.error} /> : !latest ? (
        <Card><p>{t('weeklyProgress.empty')}</p></Card>
      ) : (
        <>
          <WeekView record={latest} previous={prev?.scores ?? null} hadEarlierWeek={!!prev} nextStep={latest.nextStep ?? 'encourage'} />
          <Chart weeks={weeks} />
        </>
      )}
      <Disclaimer />
    </div>
  );
}

function WeekView({ record, previous, hadEarlierWeek, nextStep, phq9Early }: { record: Rec; previous: Scores | null; hadEarlierWeek: boolean; nextStep: string; phq9Early?: boolean }) {
  const { t } = useTranslation();
  const trend = record.trend ?? (hadEarlierWeek ? 'welcome_back' : 'first_week');
  const { hardest, improved } = areasOf(record.scores, previous);
  const notes = record.flags.filter((f) => f !== 'core_mood_signs' || record.flags.length === 1);
  return (
    <div className="space-y-4">
      <Card className={cx('space-y-1', BAND_BG[record.band])}>
        <p className="text-sm text-ink-700 dark:text-sand-200">{t('weeklyProgress.thisWeek')}</p>
        <p className={cx('text-3xl font-semibold', BAND_TEXT[record.band])}>{t(`weeklyProgress.bands.${record.band}`)}</p>
        <p>{t(`weeklyProgress.trend.${trend}`)}</p>
        {improved && <p>{t('weeklyProgress.improved', { area: t(`weeklyProgress.areas.${improved}`) })}</p>}
        {hardest && <p>{t('weeklyProgress.hardest', { area: t(`weeklyProgress.areas.${hardest}`) })}</p>}
      </Card>
      <FiveAreas scores={record.scores} previous={previous} />
      {notes.length > 0 && (
        <Card className="space-y-2">
          <h2 className="font-semibold">{t('weeklyProgress.notesTitle')}</h2>
          {notes.map((f) => (
            <div key={f}>
              <p>{t(`weeklyProgress.notes.${f}`)}</p>
              {f === 'sleep_change_pattern' && record.sleepChip && (
                <p className="text-sm text-ink-500 dark:text-sand-200">{t('weeklyProgress.sleepNote', { chip: t(`weeklyProgress.sleepChips.${record.sleepChip}`) })}</p>
              )}
            </div>
          ))}
        </Card>
      )}
      <NextStep nextStep={nextStep} flags={record.flags} phq9Early={!!phq9Early} />
    </div>
  );
}

function FiveAreas({ scores, previous }: { scores: Scores; previous: Scores | null }) {
  const { t } = useTranslation();
  return (
    <Card className="space-y-3">
      <div>
        <h2 className="font-semibold">{t('weeklyProgress.fiveAreas')}</h2>
        <p className="text-sm text-ink-500 dark:text-sand-200">{t('weeklyProgress.thisVsLast')}</p>
      </div>
      <ul className="space-y-2.5">
        {ITEMS.map((k) => (
          <li key={k} className="grid grid-cols-[6.5rem_1fr] items-center gap-3">
            <span>{t(`weeklyProgress.areas.${k}`)}</span>
            <span className="space-y-1">
              <span role="img" aria-label={`${t('weeklyProgress.thisWeek')}: ${scores[k]} / 3`} className="block h-2.5 overflow-hidden rounded bg-sand-200 dark:bg-ink-700">
                <span className="block h-full rounded bg-sage-600" style={{ width: `${(scores[k] / 3) * 100}%` }} />
              </span>
              {previous && (
                <span role="img" aria-label={`${t('weeklyProgress.lastWeek')}: ${previous[k]} / 3`} className="block h-1.5 overflow-hidden rounded bg-sand-200 dark:bg-ink-700">
                  <span className="block h-full rounded bg-sage-300 dark:bg-sage-700" style={{ width: `${(previous[k] / 3) * 100}%` }} />
                </span>
              )}
            </span>
          </li>
        ))}
      </ul>
      {!previous && <p className="text-sm text-ink-500 dark:text-sand-200">{t('weeklyProgress.noLastWeek')}</p>}
    </Card>
  );
}

function NextStep({ nextStep, flags, phq9Early }: { nextStep: string; flags: string[]; phq9Early: boolean }) {
  const { t } = useTranslation();
  const sleep = flags.includes('sleep_change_pattern');
  const actions: [string, string][] =
    nextStep === 'encourage' ? [['game', '/app/games'], ['music', '/app/music']]
      : nextStep === 'extra_support' ? [['safebox', '/app/safebox'], sleep ? ['music', '/app/music?mood=tired'] : ['game', '/app/games'], ['chat', '/app/chat']]
        : [['support', '/app/support'], ['report', '/app/reports'], ...(phq9Early ? [['monthly', '/app/monthly'] as [string, string]] : []), ['chat', '/app/chat']];
  return (
    <Card className="space-y-3">
      <h2 className="font-semibold">{t('weeklyProgress.nextTitle')}</h2>
      <p>{t(`weeklyProgress.next.${nextStep}`)}</p>
      {phq9Early && <p>{t('weeklyProgress.phq9Early')}</p>}
      <div className="flex flex-wrap gap-2">
        {actions.map(([key, to]) => (
          <Link key={key} to={to} className="inline-flex min-h-11 items-center rounded-full px-4 font-medium text-sage-800 ring-1 ring-sage-300 hover:bg-sage-50 dark:text-sage-100 dark:ring-sage-700 dark:hover:bg-ink-900">
            {t(`weeklyProgress.actions.${key}`)}
          </Link>
        ))}
      </div>
    </Card>
  );
}

/** The weekly total for the last 12 weeks, band zones softly shaded; missed weeks are gaps. */
function Chart({ weeks }: { weeks: Schemas['WeeklyProgressHistory']['weeks'] }) {
  const { t, i18n } = useTranslation();
  const W = 600, H = 200, padL = 28, padR = 8, padT = 8, padB = 24;
  const x = (i: number) => padL + (weeks.length === 1 ? (W - padL - padR) / 2 : (i * (W - padL - padR)) / (weeks.length - 1));
  const y = (v: number) => padT + (H - padT - padB) * (1 - v / 15);
  const date = (s: string) => new Date(s).toLocaleDateString(i18n.language, { day: 'numeric', month: 'short' });
  // Lines connect consecutive answered weeks only: a missed week breaks the line (a neutral gap).
  const segments: [number, number][][] = [];
  let cur: [number, number][] = [];
  weeks.forEach((w, i) => {
    if (w.record) cur.push([x(i), y(w.record.total)]);
    else if (cur.length) (segments.push(cur), (cur = []));
  });
  if (cur.length) segments.push(cur);
  return (
    <Card className="space-y-3">
      <div>
        <h2 className="font-semibold">{t('weeklyProgress.chart')}</h2>
        <p className="text-sm text-ink-500 dark:text-sand-200">{t('weeklyProgress.chartHint')}</p>
      </div>
      <svg viewBox={`0 0 ${W} ${H}`} className="w-full" role="img" aria-label={t('weeklyProgress.chart')}>
        {([['low', 0, 4.5], ['moderate', 4.5, 9.5], ['high', 9.5, 15]] as const).map(([b, lo, hi]) => (
          <rect key={b} x={padL} width={W - padL - padR} y={y(hi)} height={y(lo) - y(hi)} className={ZONE_FILL[b]} />
        ))}
        {[0, 5, 10, 15].map((v) => <text key={v} x={padL - 6} y={y(v) + 4} textAnchor="end" className="fill-ink-500 text-[11px] dark:fill-sand-200">{v}</text>)}
        {weeks.map((w, i) => (i % 2 === 0 || i === weeks.length - 1) && (
          <text key={w.weekStart} x={x(i)} y={H - 6} textAnchor="middle" className="fill-ink-500 text-[11px] dark:fill-sand-200">{date(w.weekEnd)}</text>
        ))}
        {segments.map((s, i) => <polyline key={i} points={s.map((p) => p.join(',')).join(' ')} fill="none" strokeWidth={2} className="stroke-sage-700 dark:stroke-sage-300" />)}
        {weeks.map((w, i) => w.record && (
          <g key={w.weekStart}>
            <circle cx={x(i)} cy={y(w.record.total)} r={5} strokeWidth={2} className="fill-sage-700 stroke-white dark:fill-sage-300 dark:stroke-ink-900" />
            {/* Hover / focus label */}
            <circle cx={x(i)} cy={y(w.record.total)} r={14} fill="transparent"><title>{`${t('weeklyProgress.week', { date: date(w.weekStart) })}: ${w.record.total} — ${t(`weeklyProgress.bands.${w.record.band}`)}`}</title></circle>
          </g>
        ))}
      </svg>
      <ul className="flex flex-wrap gap-4 text-sm" aria-hidden>
        {(['low', 'moderate', 'high'] as const).map((b) => (
          <li key={b} className="flex items-center gap-1.5"><span className={cx('inline-block h-3 w-3 rounded-sm ring-1 ring-inset ring-black/10', BAND_BG[b])} />{t(`weeklyProgress.bands.${b}`)}</li>
        ))}
      </ul>
      {/* The same data as a table: colour is never the only signal. */}
      <details>
        <summary className="cursor-pointer text-sm text-sage-700 underline dark:text-sage-200">{t('weeklyProgress.chartTable')}</summary>
        <table className="mt-2 w-full text-left text-sm">
          <tbody>
            {weeks.map((w) => (
              <tr key={w.weekStart} className="border-t border-sand-200 dark:border-ink-700">
                <th scope="row" className="py-1.5 font-normal">{t('weeklyProgress.week', { date: date(w.weekStart) })}</th>
                <td className="py-1.5 text-right">{w.record ? `${w.record.total} — ${t(`weeklyProgress.bands.${w.record.band}`)}` : t('weeklyProgress.missed')}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </details>
    </Card>
  );
}

// ───────────── The questions ─────────────

export function WeeklyProgressFlow() {
  const { t, i18n } = useTranslation();
  const lang = i18n.language;
  const qc = useQueryClient();
  const navigate = useNavigate();
  const q = useQuery({ queryKey: wpKeys.questions, queryFn: () => call(api.GET('/weekly-progress/questions')) });
  const [step, setStep] = useState(0); // 0 intro, 1..5 questions, 6 safety follow-up
  const [answers, setAnswers] = useState<Partial<Scores>>({});
  const [sleepDetail, setSleepDetail] = useState<string | null>(null);
  const [gentle, setGentle] = useState<string | null | false>(false);
  const heading = useRef<HTMLHeadingElement>(null);
  useEffect(() => heading.current?.focus(), [step]); // screen readers start at each new question
  // A quick second tap must never count twice or skip a question: moves only happen from the step they
  // were made on, and the answers are sent once.
  const stepRef = useRef(step);
  stepRef.current = step;
  const sentRef = useRef(false);
  const accept = useTapBurstGuard();

  const submit = useMutation({
    mutationFn: (safety: string | null) =>
      call(api.POST('/weekly-progress', { body: { setId: q.data!.setId, answers: answers as Scores, source: 'web', sleepDetail: sleepDetail as never, ...(safety ? { safety: safety as never } : {}) } })),
    onSuccess: (r, safety) => {
      void qc.invalidateQueries({ queryKey: ['weeklyProgress'] });
      void qc.invalidateQueries({ queryKey: ['support'] });
      // §4: "Yes" opens Emergency Support at once; "I'd rather not say" offers gentle support.
      if (r.supportEvent?.level === 'emergency') navigate(`/app/support?event=${r.supportEvent.id}`);
      else if (safety === 'declined') setGentle(r.supportEvent?.id ?? null);
    },
  });

  if (q.isPending) return <Spinner />;
  if (q.error) return <ErrorText error={q.error} />;
  const qs = q.data;
  const result = submit.data as Result | undefined;

  const send = (safety: string | null) => {
    if (sentRef.current) return;
    sentRef.current = true;
    submit.mutate(safety, { onError: () => { sentRef.current = false; } });
  };
  const advanceFrom = (from: number, next: Partial<Scores>) => {
    if (stepRef.current !== from) return; // already moved on (a double tap)
    if (from < qs.questions.length) return setStep(from + 1);
    if (ruleApplies(qs.safety.showWhen, next)) return setStep(6);
    send(null);
  };
  const pick = (item: Item, value: number) => {
    if (!accept(step)) return; // the tail of a double tap on the previous question
    const next = { ...answers, [item]: value };
    const from = step;
    setAnswers(next);
    if (item === 'wp_sleep') {
      if (qs.sleepDetail && ruleApplies(qs.sleepDetail.showWhen, next)) return; // the optional detail, then Next
      setSleepDetail(null);
    }
    window.setTimeout(() => advanceFrom(from, next), 150);
  };

  const shell = (children: ReactNode) => (
    <div className="mx-auto max-w-2xl space-y-5">
      <div className="flex items-center justify-between">
        <p className="font-semibold text-sage-800 dark:text-sage-100">{t('weeklyProgress.title')}</p>
        <Link to="/app/weekly-progress" className="min-h-11 rounded-xl px-3 py-2 text-ink-500 hover:bg-sand-100 dark:hover:bg-ink-900">{t('common.close')}</Link>
      </div>
      {children}
    </div>
  );

  if (submit.error) {
    const e = submit.error;
    if (e instanceof ApiError && e.status === 409) return shell(<Card><p role="status">{t('weeklyProgress.already')}</p></Card>);
  }

  if (result) {
    const r = result;
    return shell(
      <>
        <WeekView record={r.record} previous={r.previous?.scores ?? null} hadEarlierWeek={r.record.trend !== 'first_week'} nextStep={r.nextStep} phq9Early={r.phq9Early} />
        <Disclaimer />
        <Link to="/app/weekly-progress" className="inline-flex min-h-12 items-center rounded-2xl bg-sage-600 px-5 font-medium text-white hover:bg-sage-700">{t('common.close')}</Link>
        {gentle !== false && <GentleSupport eventId={gentle} onClose={() => setGentle(false)} />}
      </>,
    );
  }

  if (step === 0) {
    return shell(
      <Card className="space-y-5 text-center">
        <p aria-hidden className="text-5xl">🗓️</p>
        <h1 ref={heading} tabIndex={-1} className="text-xl font-semibold outline-none">{qs.intro[lang as 'en' | 'bn'] ?? qs.intro.en}</h1>
        <Button onClick={() => setStep(1)}>{t('weeklyProgress.start')}</Button>
      </Card>,
    );
  }

  if (step === 6) {
    return shell(
      <Card className="space-y-4">
        <p className="text-ink-700 dark:text-sand-200">{t('weeklyProgress.safetyLead')}</p>
        <h1 id="wp-question" ref={heading} tabIndex={-1} className="text-xl font-semibold outline-none">{qText(qs.safety, lang)}</h1>
        <Options options={qs.safety.options as Option[]} lang={lang} value={null} name="wp_safety" onPick={(v) => accept(6) && send(String(v))} disabled={submit.isPending} />
        <Button variant="ghost" onClick={() => setStep(5)} disabled={submit.isPending}>← {t('weeklyProgress.back')}</Button>
        <ErrorText error={submit.error} />
      </Card>,
    );
  }

  const index = step - 1;
  const question = qs.questions[index];
  const item = question.key as Item;
  const showDetail = item === 'wp_sleep' && qs.sleepDetail && answers.wp_sleep !== undefined && ruleApplies(qs.sleepDetail.showWhen, answers);
  return shell(
    <Card className="space-y-4">
      <div className="flex items-center gap-2" role="img" aria-label={t('weeklyProgress.progress', { n: index + 1, total: qs.questions.length })}>
        {qs.questions.map((_, i) => <span key={i} className={cx('h-2.5 rounded-full', i === index ? 'w-6' : 'w-2.5', i <= index ? 'bg-sage-600' : 'bg-sage-100 dark:bg-sage-900')} />)}
        <span aria-hidden className="ml-2 text-sm text-ink-500">{t('weeklyProgress.progressShort', { n: index + 1, total: qs.questions.length })}</span>
      </div>
      <h1 id="wp-question" ref={heading} tabIndex={-1} className="text-xl font-semibold outline-none">{qText(question, lang)}</h1>
      <Options options={question.options as Option[]} lang={lang} value={answers[item] ?? null} name={item} onPick={(v) => pick(item, Number(v))} disabled={submit.isPending} />
      {showDetail && (
        <fieldset className="space-y-2">
          <legend className="font-medium">{qText(qs.sleepDetail!, lang)}</legend>
          <p className="text-sm text-ink-500 dark:text-sand-200">{t('weeklyProgress.sleepDetailHint')}</p>
          <div className="flex flex-wrap gap-2">
            {(qs.sleepDetail!.options as Option[]).map((o) => (
              <button key={String(o.value)} type="button" aria-pressed={sleepDetail === o.value} onClick={() => setSleepDetail(sleepDetail === o.value ? null : String(o.value))}
                className={cx('min-h-11 rounded-full px-4 ring-1', sleepDetail === o.value ? 'bg-sage-600 text-white ring-sage-600' : 'ring-sand-300 hover:bg-sage-50 dark:ring-ink-700 dark:hover:bg-ink-900')}>
                {label(o, lang)}
              </button>
            ))}
          </div>
          <Button onClick={() => advanceFrom(step, answers)}>{t('weeklyProgress.nextQuestion')}</Button>
        </fieldset>
      )}
      {index > 0 && <Button variant="ghost" onClick={() => setStep(step - 1)}>← {t('weeklyProgress.back')}</Button>}
      {submit.isPending && <p role="status">{t('weeklyProgress.saving')}</p>}
      <ErrorText error={submit.error} />
    </Card>,
  );
}

/** One question's options: big radio buttons, one tap each. */
function Options({ options, lang, value, onPick, disabled }: { options: Option[]; lang: string; value: number | string | null; name: string; onPick(v: number | string): void; disabled?: boolean }) {
  return (
    <div role="radiogroup" aria-labelledby="wp-question" className="grid gap-2">
      {options.map((o) => (
        <button key={String(o.value)} type="button" role="radio" aria-checked={value === o.value} disabled={disabled} onClick={() => onPick(o.value)}
          className={cx('min-h-14 rounded-2xl border-2 px-4 py-3 text-left text-lg transition focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 disabled:opacity-60',
            value === o.value ? 'border-sage-600 bg-sage-50 dark:bg-sage-900' : 'border-sand-200 bg-white hover:border-sage-300 dark:border-ink-700 dark:bg-ink-900')}>
          {label(o, lang)}
        </button>
      ))}
    </div>
  );
}

/** "I'd rather not say": helplines and the Safe Box, offered gently — nothing forced, always closable. */
function GentleSupport({ eventId, onClose }: { eventId: string | null; onClose(): void }) {
  const { t } = useTranslation();
  const ref = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    if (ref.current && !ref.current.open) ref.current.showModal?.();
  }, []);
  return (
    <dialog ref={ref} aria-labelledby="wp-gentle" onCancel={onClose} onClose={onClose}
      className="w-[min(30rem,calc(100%-2rem))] rounded-3xl bg-white p-6 text-ink-900 shadow-xl backdrop:bg-ink-950/50 dark:bg-ink-900 dark:text-sand-100">
      <h2 id="wp-gentle" className="text-xl font-semibold">{t('weeklyProgress.gentle.title')}</h2>
      <p className="mt-1">{t('weeklyProgress.gentle.body')}</p>
      <div className="mt-4 grid gap-2">
        <Link to={eventId ? `/app/support?event=${eventId}` : '/app/support'} className="inline-flex min-h-12 items-center justify-center rounded-2xl bg-sage-600 px-5 font-medium text-white hover:bg-sage-700">{t('weeklyProgress.gentle.helplines')}</Link>
        <Link to="/app/safebox" className="inline-flex min-h-12 items-center justify-center rounded-2xl px-5 font-medium text-sage-800 ring-1 ring-sage-300 hover:bg-sage-50 dark:text-sage-100 dark:ring-sage-700">{t('weeklyProgress.gentle.safebox')}</Link>
        <Button variant="ghost" onClick={() => ref.current?.close?.()}>{t('weeklyProgress.gentle.close')}</Button>
      </div>
    </dialog>
  );
}
