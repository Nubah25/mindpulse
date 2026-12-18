import { useEffect } from 'react';
import { NavLink, Outlet, Link } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { useRealtime } from '../api/realtime';
import { prefetchPatientPages } from '../routes';
import { useAuth } from '../auth/AuthContext';
import { cx } from './ui';
import logo from '../assets/brand/mindpulse-icon.svg';
import { MiniPlayer, PlayerProvider } from '../music/player';
import { usePendingVoice, useVoiceUploads } from '../journal/PendingNotes';

const navItem = ({ isActive }: { isActive: boolean }) =>
  cx(
    'flex min-h-11 items-center rounded-xl px-3 text-base transition',
    isActive ? 'bg-sage-100 font-medium text-sage-900 dark:bg-sage-900 dark:text-sage-50' : 'text-ink-700 hover:bg-sand-100 dark:text-sand-200 dark:hover:bg-ink-900',
  );

function Brand({ to }: { to: string }) {
  const { t } = useTranslation();
  return (
    <Link to={to} className="flex items-center gap-2 text-xl font-semibold text-sage-700 dark:text-sage-200">
      <img src={logo} alt="" width={36} height={36} className="h-9 w-9" />
      {t('app.name')}
    </Link>
  );
}

export function PatientLayout() {
  const { t } = useTranslation();
  const { signOut, me } = useAuth();
  useRealtime(me?.id);
  // Voice notes saved while offline upload on their own; signing out warns if any are still waiting.
  useVoiceUploads(me?.id);
  const waiting = usePendingVoice(me?.id).length;
  const leave = () => {
    if (waiting && !window.confirm(t('journal.pending.signOutWarning', { count: waiting }))) return;
    void signOut();
  };
  // After the first screen is up, fetch the other patient pages in the background.
  useEffect(() => {
    const idle = window.requestIdleCallback ?? ((cb: () => void) => window.setTimeout(cb, 1500));
    idle(() => prefetchPatientPages());
  }, []);
  const items = [
    ['/app', 'today'], ['/app/weekly-progress', 'weeklyProgress'], ['/app/journal', 'journal'], ['/app/chat', 'chat'], ['/app/safebox', 'safebox'],
    ['/app/games', 'games'], ['/app/music', 'music'], ['/app/medicine', 'medicine'], ['/app/reports', 'reports'], ['/app/settings', 'settings'],
  ] as const;
  return (
    <PlayerProvider>
    <div className="mx-auto flex min-h-screen max-w-6xl flex-col md:flex-row">
      <aside className="border-b border-sand-200 p-4 dark:border-ink-700 md:w-60 md:border-b-0 md:border-r">
        <Brand to="/app" />
        <nav aria-label="Main" className="mt-6 flex gap-1 overflow-x-auto md:flex-col">
          {items.map(([to, key]) => (
            <NavLink key={to} to={to} end={to === '/app'} className={navItem}>
              {t(`nav.${key}`)}
            </NavLink>
          ))}
        </nav>
        <Link
          to="/app/support"
          className="mt-6 flex min-h-12 items-center justify-center rounded-2xl bg-rose-50 px-4 font-medium text-rose-700 ring-1 ring-rose-100 hover:bg-rose-100 dark:bg-rose-700/20 dark:text-rose-100 dark:ring-rose-700/40"
        >
          {t('nav.support')}
        </Link>
        <button onClick={leave} className="mt-2 min-h-11 w-full rounded-xl text-sm text-ink-500 hover:bg-sand-100 dark:hover:bg-ink-900">
          {t('common.signOut')}
        </button>
      </aside>
      <main id="main" className="flex-1 p-4 pb-44 md:p-8 md:pb-28">
        <Outlet />
      </main>
      <MiniPlayer />
      <TabBar />
    </div>
    </PlayerProvider>
  );
}

/** Phone-sized screens: the five main places, always one tap away. */
function TabBar() {
  const { t } = useTranslation();
  const tabs = [
    ['/app', 'home', '🏠'], ['/app/weekly-progress', 'weeklyProgress', '🗓️'], ['/app/chat', 'chat', '💬'], ['/app/safebox', 'safebox', '🔒'], ['/app/settings', 'profile', '👤'],
  ] as const;
  return (
    <nav aria-label="Tabs" className="fixed inset-x-0 bottom-0 z-40 flex justify-around border-t border-sand-200 bg-white/95 px-2 pb-[max(0.5rem,env(safe-area-inset-bottom))] pt-2 backdrop-blur dark:border-ink-700 dark:bg-ink-950/95 md:hidden">
      {tabs.map(([to, key, icon]) => (
        <NavLink key={to} to={to} end={to === '/app'}
          className={({ isActive }) => cx('flex min-h-12 min-w-14 flex-col items-center justify-center gap-0.5 rounded-xl text-xs', isActive ? 'font-semibold text-sage-700 dark:text-sage-200' : 'text-ink-500')}>
          <span aria-hidden className="text-lg leading-none">{icon}</span>
          {t(`nav.${key}`)}
        </NavLink>
      ))}
    </nav>
  );
}

export function AdminLayout() {
  const { t } = useTranslation();
  const { signOut, me } = useAuth();
  // Each staff role sees only what it can use.
  const items = me?.role === 'pharmacist_reviewer'
    ? (['medicine', 'prescriptions'] as const)
    : (['questions', 'games', 'music', 'medicine', 'crisis', 'analytics', 'moderation', 'models', 'audit'] as const);
  return (
    <div className="flex min-h-screen">
      <aside className="w-64 border-r border-sand-200 bg-white p-4 dark:border-ink-700 dark:bg-ink-950">
        <Brand to="/admin" />
        <p className="mt-1 text-sm text-ink-500">{t('admin.title')} · {me?.role === 'pharmacist_reviewer' ? 'Reviewer' : 'Admin'}</p>
        <nav aria-label="Admin" className="mt-6 flex flex-col gap-1">
          <NavLink to="/admin" end className={navItem}>Overview</NavLink>
          {items.map((k) => (
            <NavLink key={k} to={`/admin/${k}`} className={navItem}>
              {t(`admin.sections.${k}`)}
            </NavLink>
          ))}
        </nav>
        <button onClick={() => void signOut()} className="mt-6 min-h-11 w-full rounded-xl text-sm text-ink-500 hover:bg-sand-100 dark:hover:bg-ink-900">
          {t('common.signOut')}
        </button>
      </aside>
      <main className="flex-1 p-8">
        <Outlet />
      </main>
    </div>
  );
}
