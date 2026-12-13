/**
 * Weekly Progress pieces used outside its own page (Dashboard, Settings, sign-up): the status hook,
 * the "Your week in 5 questions" card, the one-time intro dialog and the reminder settings.
 */
import { useEffect, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, type Schemas } from '../api/client';
import { Button, Card, ErrorText, cx } from '../components/ui';

export type WpStatus = Schemas['WeeklyProgressStatus'];
export type WpReminder = Schemas['WeeklyReminder'];

export const wpKeys = {
  status: ['weeklyProgress', 'status'] as const,
  questions: ['weeklyProgress', 'questions'] as const,
  history: ['weeklyProgress', 'history'] as const,
  reminder: ['weeklyProgress', 'reminder'] as const,
};

/** The browser knows its IANA time zone (e.g. "Asia/Dhaka"); reminders use it. */
export const browserTimeZone = () => {
  try {
    return Intl.DateTimeFormat().resolvedOptions().timeZone || undefined;
  } catch {
    return undefined;
  }
};

export function useWpStatus() {
  return useQuery({ queryKey: wpKeys.status, queryFn: () => call(api.GET('/weekly-progress/status')) });
}

export function useSaveReminder() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (body: { day?: number; time?: string; pushEnabled?: boolean; introSeen?: boolean }) =>
      call(api.PUT('/me/reminders/weekly', { body: { ...body, timezone: browserTimeZone() } })),
    onSuccess: (r) => {
      qc.setQueryData(wpKeys.reminder, r);
      void qc.invalidateQueries({ queryKey: wpKeys.status });
    },
  });
}

/** "Your week in 5 questions" — on the dashboard while it's due (never a scolding "missed" message). */
export function WeeklyProgressCard() {
  const { t } = useTranslation();
  const status = useWpStatus();
  if (!status.data?.due) return null;
  return (
    <Card className="flex flex-wrap items-center gap-3 !bg-sage-50 !p-5 dark:!bg-sage-900/60">
      <span aria-hidden className="grid h-11 w-11 shrink-0 place-items-center rounded-2xl bg-white text-xl dark:bg-ink-900">🗓️</span>
      <div className="min-w-0 flex-1">
        <h2 className="font-semibold">{t('weeklyProgress.card.title')}</h2>
        <p className="mt-0.5 text-sm text-ink-700 dark:text-sand-200">{t('weeklyProgress.card.body')}</p>
      </div>
      <Link to="/app/weekly-progress/start" className="inline-flex min-h-11 items-center rounded-full bg-sage-600 px-5 font-medium text-white hover:bg-sage-700 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300">
        {t('weeklyProgress.card.start')}
      </Link>
    </Card>
  );
}

const hhmm = (s: string) => /^\d\d:\d\d$/.test(s);

/** Day + time pickers for the weekly reminder. */
export function ReminderFields({ day, time, onDay, onTime, idPrefix = 'wp' }: { day: number; time: string; onDay(d: number): void; onTime(t: string): void; idPrefix?: string }) {
  const { t } = useTranslation();
  return (
    <div className="grid gap-3 sm:grid-cols-2">
      <div>
        <label className="block text-sm font-medium" htmlFor={`${idPrefix}-day`}>{t('weeklyProgress.reminder.day')}</label>
        <select id={`${idPrefix}-day`} value={day} onChange={(e) => onDay(Number(e.target.value))}
          className="mt-1.5 block min-h-12 w-full rounded-xl border border-sand-300 bg-white px-3 text-base dark:border-ink-700 dark:bg-ink-900">
          {Array.from({ length: 7 }, (_, i) => <option key={i} value={i}>{t(`weeklyProgress.days.${i}`)}</option>)}
        </select>
      </div>
      <div>
        <label className="block text-sm font-medium" htmlFor={`${idPrefix}-time`}>{t('weeklyProgress.reminder.time')}</label>
        <input id={`${idPrefix}-time`} type="time" value={time} onChange={(e) => hhmm(e.target.value) && onTime(e.target.value)}
          className="mt-1.5 block min-h-12 w-full rounded-xl border border-sand-300 bg-white px-3 text-base dark:border-ink-700 dark:bg-ink-900" />
      </div>
    </div>
  );
}

/** Existing users, once: "Check-ins are now Weekly Progress — just 5 questions once a week." */
export function WeeklyIntroDialog({ status }: { status: WpStatus }) {
  const { t } = useTranslation();
  const [open, setOpen] = useState(status.showIntro);
  const [day, setDay] = useState(status.reminder.day);
  const [time, setTime] = useState(status.reminder.time);
  const save = useSaveReminder();
  const ref = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    if (open && ref.current && !ref.current.open) ref.current.showModal?.();
  }, [open]);
  if (!open) return null;
  const close = (keep: boolean) => {
    save.mutate(keep ? { day, time, introSeen: true } : { introSeen: true });
    ref.current?.close?.();
    setOpen(false);
  };
  return (
    <dialog ref={ref} aria-labelledby="wp-intro-title" onCancel={() => close(false)}
      className="w-[min(32rem,calc(100%-2rem))] rounded-3xl bg-white p-6 text-ink-900 shadow-xl backdrop:bg-ink-950/50 dark:bg-ink-900 dark:text-sand-100">
      <p aria-hidden className="text-center text-4xl">🗓️</p>
      <h2 id="wp-intro-title" className="mt-2 text-center text-xl font-semibold">{t('weeklyProgress.intro_sheet.title')}</h2>
      <p className="mt-1 text-center text-ink-700 dark:text-sand-200">{t('weeklyProgress.intro_sheet.body')}</p>
      <div className="mt-4"><ReminderFields day={day} time={time} onDay={setDay} onTime={setTime} idPrefix="wp-intro" /></div>
      <div className="mt-5 flex flex-wrap justify-end gap-2">
        <Button variant="ghost" onClick={() => close(false)}>{t('weeklyProgress.intro_sheet.later')}</Button>
        <Button onClick={() => close(true)}>{t('weeklyProgress.intro_sheet.save')}</Button>
      </div>
    </dialog>
  );
}

/** Settings → Weekly Progress reminder: day, time, push on/off. */
export function WeeklyReminderSettings() {
  const { t } = useTranslation();
  const r = useQuery({ queryKey: wpKeys.reminder, queryFn: () => call(api.GET('/me/reminders/weekly')) });
  const save = useSaveReminder();
  const v = r.data;
  return (
    <Card className="space-y-3">
      <h2 className="font-semibold">{t('weeklyProgress.reminder.title')}</h2>
      {r.error ? (
        <div className="flex items-center gap-3"><ErrorText error={r.error} /><Button variant="ghost" onClick={() => void r.refetch()}>{t('weeklyProgress.retry')}</Button></div>
      ) : !v ? (
        <p className="text-sm text-ink-500">{t('common.loading')}</p>
      ) : (
        <>
          <ReminderFields day={v.day} time={v.time} onDay={(day) => save.mutate({ day })} onTime={(time) => save.mutate({ time })} idPrefix="wp-settings" />
          <label className="flex min-h-12 cursor-pointer items-center gap-3">
            <input type="checkbox" role="switch" checked={v.pushEnabled} onChange={(e) => save.mutate({ pushEnabled: e.target.checked })} className="h-5 w-5 accent-sage-600" />
            <span>{t('weeklyProgress.reminder.push')}</span>
          </label>
          {!v.pushEnabled && <p className="text-sm text-ink-500 dark:text-sand-200">{t('weeklyProgress.reminder.pushOff')}</p>}
          <p role="status" className={cx('text-sm text-sage-800 dark:text-sage-100', !save.isSuccess && 'sr-only')}>{save.isSuccess ? t('weeklyProgress.reminder.saved') : ''}</p>
          <ErrorText error={save.error} />
        </>
      )}
    </Card>
  );
}
