import { Link, Navigate } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call } from '../../api/client';
import { useAuth } from '../../auth/AuthContext';
import { Card } from '../../components/ui';

export function Dashboard() {
  const { t } = useTranslation();
  const { me } = useAuth();
  const support = useQuery({ queryKey: ['support', 'emergency'], queryFn: () => call(api.GET('/support/emergency', { params: { query: {} } })) });
  const pending = support.data?.pendingEvents ?? [];
  // Safety net (§7.8): an emergency event that was never shown — e.g. weekly Q5 > 0 answered on the
  // phone — opens Emergency Support straight away. Once seen, it stays as a banner until acknowledged.
  const unseen = pending.find((e) => e.level === 'emergency' && !e.shownAt);
  if (unseen) return <Navigate to={`/app/support?event=${unseen.id}`} replace />;

  return (
    <div className="space-y-6">
      <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('dashboard.greeting', { name: me?.profile?.displayName ?? '' })}</h1>

      {pending.length > 0 && (
        <div role="status" className="flex flex-wrap items-center justify-between gap-3 rounded-3xl bg-rose-50 p-5 ring-1 ring-rose-100 dark:bg-rose-700/20 dark:ring-rose-700/40">
          <p className="text-rose-700 dark:text-rose-100">{t('emergency.banner')}</p>
          <Link to={`/app/support?event=${pending[0].id}`} className="inline-flex min-h-12 items-center rounded-2xl bg-rose-600 px-5 font-medium text-white hover:bg-rose-700">
            {t('emergency.open')}
          </Link>
        </div>
      )}

      <div className="grid gap-4 md:grid-cols-2">
        <Card>
          <h2 className="font-semibold">{t('dashboard.todayCheckin')}</h2>
          <p className="mt-2 text-ink-500">{t('dashboard.comingSoon')}</p>
        </Card>
        <Card>
          <h2 className="font-semibold">{t('dashboard.goals')}</h2>
          <ul className="mt-3 flex flex-wrap gap-2">
            {(me?.profile as { helpGoals?: string[] } | null)?.helpGoals?.map((g) => (
              <li key={g} className="rounded-full bg-sage-100 px-3 py-1 text-sm text-sage-900 dark:bg-sage-900 dark:text-sage-50">{t(`onboarding.goalOptions.${g}`)}</li>
            ))}
          </ul>
        </Card>
        <Card className="md:col-span-2">
          <h2 className="font-semibold">{t('dashboard.trend')}</h2>
          <p className="mt-2 text-ink-500">{t('dashboard.comingSoon')}</p>
        </Card>
      </div>
    </div>
  );
}
