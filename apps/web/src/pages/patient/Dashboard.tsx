import { lazy, Suspense, useState } from 'react';
import { Link, Navigate } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, type Schemas } from '../../api/client';
import { useAuth } from '../../auth/AuthContext';
import { Card, cx } from '../../components/ui';
import { SCAN_AFTER_SIGNUP } from './rx/ScanPage';
import { WeeklyIntroDialog, WeeklyProgressCard, useWpStatus } from '../../weeklyProgress/shared';

// The chart library is large; load it only when there is a trend to draw.
const RiskTrend = lazy(() => import('../../components/RiskTrend').then((m) => ({ default: m.RiskTrend })));

const QUICK = [
  { to: '/app/journal', key: 'journal', icon: '🎙️', tint: 'bg-sage-50 dark:bg-sage-900' },
  { to: '/app/games', key: 'games', icon: '🌿', tint: 'bg-sage-100 dark:bg-sage-800' },
  { to: '/app/safebox', key: 'safebox', icon: '🔒', tint: 'bg-rose-50 dark:bg-rose-700/20' },
  { to: '/app/medicine', key: 'medicine', icon: '💊', tint: 'bg-sand-100 dark:bg-ink-950' },
] as const;

export function Dashboard() {
  const { t } = useTranslation();
  const { me } = useAuth();
  const support = useQuery({ queryKey: ['support', 'emergency'], queryFn: () => call(api.GET('/support/emergency', { params: { query: {} } })) });
  const today = useQuery({ queryKey: ['risk', 'today'], queryFn: () => call(api.GET('/risk/today')) });
  const trend = useQuery({ queryKey: ['risk', 'daily'], queryFn: () => call(api.GET('/risk/daily', { params: { query: {} } })) });
  const wp = useWpStatus();
  const monthly = useQuery({ queryKey: ['assessments', 'due'], queryFn: () => call(api.GET('/assessments/due')) });
  const pending = support.data?.pendingEvents ?? [];
  // Chosen at sign-up: open the scan once, after setup (read and cleared on the first visit).
  const [scanNext] = useState(() => {
    const asked = localStorage.getItem(SCAN_AFTER_SIGNUP) === '1';
    if (asked) localStorage.removeItem(SCAN_AFTER_SIGNUP);
    return asked;
  });
  // Safety net (§7.8): an emergency event that was never shown — e.g. weekly Q5 > 0 answered on the
  // phone — opens Emergency Support straight away. Once seen, it stays as a banner until acknowledged.
  const unseen = pending.find((e) => e.level === 'emergency' && !e.shownAt);
  if (unseen) return <Navigate to={`/app/support?event=${unseen.id}`} replace />;
  // Only once the safety check above has loaded: an emergency from the screening always comes first.
  if (scanNext && support.isFetched) return <Navigate to="/app/medicine/scan" replace />;
  const band = today.data?.band as 'low' | 'moderate' | 'high' | null | undefined;
  const hour = new Date().getHours();
  const greeting = hour < 12 ? t('dashboard.morning') : hour < 17 ? t('dashboard.afternoon') : t('dashboard.evening');

  return (
    <div className="space-y-6">
      <header className="flex items-start justify-between gap-3">
        <div>
          <p className="font-medium text-ink-500 dark:text-sand-200">{greeting}</p>
          <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{me?.profile?.displayName ?? ''}</h1>
        </div>
        <Link
          to={pending[0] ? `/app/support?event=${pending[0].id}` : '/app/support'}
          aria-label={`${t('dashboard.notifications')}${pending.length ? ` (${pending.length})` : ''}`}
          className="relative grid h-11 w-11 place-items-center rounded-full bg-white text-ink-500 ring-1 ring-sand-200 hover:bg-sand-50 dark:bg-ink-900 dark:ring-ink-700"
        >
          <svg aria-hidden width="18" height="18" viewBox="0 0 24 24" fill="none"><path d="M12 3a6 6 0 00-6 6v4l-2 3h16l-2-3V9a6 6 0 00-6-6z" stroke="currentColor" strokeWidth="1.6" /><circle cx="12" cy="20" r="1.6" fill="currentColor" /></svg>
          {pending.length > 0 && <span aria-hidden className="absolute right-2 top-2 h-2.5 w-2.5 rounded-full bg-rose-500 ring-2 ring-white dark:ring-ink-900" />}
        </Link>
      </header>

      {pending.length > 0 && (
        <div role="status" className="flex flex-wrap items-center justify-between gap-3 rounded-3xl bg-rose-50 p-5 ring-1 ring-rose-100 dark:bg-rose-700/20 dark:ring-rose-700/40">
          <p className="text-rose-700 dark:text-rose-100">{t('emergency.banner')}</p>
          <Link to={`/app/support?event=${pending[0].id}`} className="inline-flex min-h-12 items-center rounded-2xl bg-rose-600 px-5 font-medium text-white hover:bg-rose-700">
            {t('emergency.open')}
          </Link>
        </div>
      )}

      {/* "Your week in 5 questions" — at the top while it's due; existing users see the one-time intro. */}
      <WeeklyProgressCard />
      {wp.data?.showIntro && <WeeklyIntroDialog status={wp.data} />}

      <div className="grid gap-4 md:grid-cols-2">
        <div className="space-y-4">
          <Card className="flex items-center gap-3 !p-5">
            <span aria-hidden className="grid h-11 w-11 shrink-0 place-items-center rounded-2xl bg-sage-50 text-xl dark:bg-sage-900">🎵</span>
            <div className="flex-1">
              <h2 className="font-semibold">{t('music.dashboard.title')}</h2>
              <p className="mt-0.5 text-sm text-ink-500 dark:text-sand-200">{t('music.dashboard.body')}</p>
            </div>
            <Link to="/app/music" className="inline-flex min-h-11 items-center rounded-full bg-sage-100 px-5 font-medium text-sage-900 hover:bg-sage-200 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300 dark:bg-sage-900 dark:text-sage-100">
              {t('music.dashboard.cta')}
            </Link>
          </Card>
          {monthly.data?.due && (
            <Card className="flex items-center gap-3 !p-5 ring-2 !ring-sage-300">
              <div className="flex-1">
                <h2 className="font-semibold">{t('monthly.homeTitle')}</h2>
                <p className="mt-0.5 text-sm text-ink-500 dark:text-sand-200">{t('monthly.homeBody')}</p>
              </div>
              <Link to="/app/monthly" className="inline-flex min-h-11 items-center rounded-full bg-sage-600 px-5 font-medium text-white hover:bg-sage-700">{t('dashboard.start')}</Link>
            </Card>
          )}
          {band && (
            <Card className="bg-sage-50 !p-5 dark:bg-sage-900/60">
              <p className="text-sm text-ink-500 dark:text-sand-200">{t('risk.today')}</p>
              <p className="mt-1 text-xl font-semibold text-sage-800 dark:text-sage-50">{t(`risk.labels.${band}`)}</p>
              <p className="mt-1 text-ink-700 dark:text-sand-100">{t(`risk.nextSteps.${band}`)}</p>
            </Card>
          )}
        </div>
      </div>

      <section aria-labelledby="quick">
        <h2 id="quick" className="mb-3 font-semibold">{t('dashboard.quick')}</h2>
        <div className="grid grid-cols-2 gap-3 md:grid-cols-4">
          {QUICK.map((q) => (
            <Link key={q.key} to={q.to} className="flex flex-col gap-3 rounded-3xl bg-white p-5 ring-1 ring-sand-200 transition hover:ring-sage-300 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:bg-ink-900 dark:ring-ink-700">
              <span aria-hidden className={cx('grid h-10 w-10 place-items-center rounded-xl text-lg', q.tint)}>{q.icon}</span>
              <span className="font-semibold">{t(`dashboard.quickItems.${q.key}`)}</span>
            </Link>
          ))}
        </div>
      </section>

      <div className="grid gap-4 md:grid-cols-2">
        <Card className="md:col-span-2">
          <h2 className="mb-3 font-semibold">{t('risk.title')}</h2>
          {trend.data && trend.data.length >= 3 ? <Suspense fallback={<div className="h-56" />}><RiskTrend days={trend.data} /></Suspense> : <p className="text-ink-500">{t('risk.noData')}</p>}
        </Card>
      </div>
    </div>
  );
}

