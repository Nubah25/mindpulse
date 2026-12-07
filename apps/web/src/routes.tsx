import { lazy, Suspense, type ReactNode } from 'react';
import { Navigate, Outlet, createBrowserRouter, useLocation } from 'react-router-dom';
import type { Me } from './api/client';
import { useAuth } from './auth/AuthContext';
import { AdminLayout, PatientLayout } from './components/Layouts';
import { Spinner } from './components/ui';
import { AuthPage } from './pages/AuthPage';
import { SignupPage } from './pages/SignupPage';
import { Placeholder } from './pages/Placeholder';
import { Chat } from './pages/patient/Chat';
import { CheckIn } from './pages/patient/CheckIn';
import { Games } from './pages/patient/Games';
import { Journal } from './pages/patient/Journal';
import { Medicine } from './pages/patient/Medicine';
import { SafeBox } from './pages/patient/SafeBox';
import { Dashboard } from './pages/patient/Dashboard';
import { Emergency } from './pages/patient/Emergency';
import { Onboarding } from './pages/patient/Onboarding';
import { Settings } from './pages/patient/Settings';

// Staff-only screens are split out so patients never download them.
const AdminHome = lazy(() => import('./pages/admin/AdminHome').then((m) => ({ default: m.AdminHome })));
const CrisisAdmin = lazy(() => import('./pages/admin/CrisisAdmin').then((m) => ({ default: m.CrisisAdmin })));
const GamesAdmin = lazy(() => import('./pages/admin/GamesAdmin').then((m) => ({ default: m.GamesAdmin })));
const L = (el: ReactNode) => <Suspense fallback={<Spinner />}>{el}</Suspense>;

export function homeFor(me: Me) {
  if (me.role !== 'patient') return '/admin';
  return me.onboarded ? '/app' : '/onboarding';
}

/** Gate by role; patients who haven't onboarded are sent to onboarding first. */
function Guard({ roles, onboarding }: { roles: Me['role'][]; onboarding?: 'required' | 'pending' }) {
  const { me, loading } = useAuth();
  const loc = useLocation();
  if (loading) return <Spinner />;
  if (!me) return <Navigate to="/login" replace state={{ from: loc.pathname }} />;
  if (!roles.includes(me.role)) return <Navigate to={homeFor(me)} replace />;
  if (onboarding === 'required' && !me.onboarded) return <Navigate to="/onboarding" replace />;
  if (onboarding === 'pending' && me.onboarded) return <Navigate to="/app" replace />;
  return <Outlet />;
}

function PublicOnly() {
  const { me, loading } = useAuth();
  if (loading) return <Spinner />;
  return me ? <Navigate to={homeFor(me)} replace /> : <Outlet />;
}

function RootRedirect() {
  const { me, loading } = useAuth();
  if (loading) return <Spinner />;
  return <Navigate to={me ? homeFor(me) : '/login'} replace />;
}

const P = (title: string, phase: number) => <Placeholder title={title} phase={phase} />;

export const router = createBrowserRouter([
  { path: '/', element: <RootRedirect /> },
  {
    element: <PublicOnly />,
    children: [
      { path: '/login', element: <AuthPage /> },
      { path: '/register', element: <SignupPage /> },
    ],
  },
  { element: <Guard roles={['patient']} onboarding="pending" />, children: [{ path: '/onboarding', element: <Onboarding /> }] },
  {
    element: <Guard roles={['patient']} onboarding="required" />,
    children: [
      { path: '/app/support', element: <Emergency /> },
      {
        path: '/app',
        element: <PatientLayout />,
        children: [
          { index: true, element: <Dashboard /> },
          { path: 'checkin', element: <CheckIn /> },
          { path: 'journal', element: <Journal /> },
          { path: 'safebox', element: <SafeBox /> },
          { path: 'chat', element: <Chat /> },
          { path: 'games', element: <Games /> },
          { path: 'medicine', element: <Medicine /> },
          { path: 'reports', element: P('Progress', 5) },
          { path: 'settings', element: <Settings /> },
        ],
      },
    ],
  },
  {
    element: <Guard roles={['admin', 'pharmacist_reviewer']} />,
    children: [
      {
        path: '/admin',
        element: <AdminLayout />,
        children: [
          { index: true, element: L(<AdminHome />) },
          { path: 'crisis', element: L(<CrisisAdmin />) },
          { path: 'games', element: L(<GamesAdmin />) },
          ...['questions', 'medicine', 'analytics', 'moderation', 'models', 'audit'].map((s) => ({
            path: s,
            element: P(s[0].toUpperCase() + s.slice(1), ['questions', 'medicine'].includes(s) ? 5 : 6),
          })),
        ],
      },
    ],
  },
  { path: '*', element: <RootRedirect /> },
]);
