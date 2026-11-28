import { Navigate, Outlet, createBrowserRouter, useLocation } from 'react-router-dom';
import type { Me } from './api/client';
import { useAuth } from './auth/AuthContext';
import { AdminLayout, PatientLayout } from './components/Layouts';
import { Spinner } from './components/ui';
import { AuthPage } from './pages/AuthPage';
import { Placeholder } from './pages/Placeholder';
import { AdminHome } from './pages/admin/AdminHome';
import { Dashboard } from './pages/patient/Dashboard';
import { Emergency } from './pages/patient/Emergency';
import { Onboarding } from './pages/patient/Onboarding';
import { Settings } from './pages/patient/Settings';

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
      { path: '/login', element: <AuthPage mode="login" /> },
      { path: '/register', element: <AuthPage mode="register" /> },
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
          { path: 'checkin', element: P('Check-in', 4) },
          { path: 'journal', element: P('Journal', 4) },
          { path: 'chat', element: P('Companion', 3) },
          { path: 'games', element: P('Games', 3) },
          { path: 'medicine', element: P('Medicine', 5) },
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
          { index: true, element: <AdminHome /> },
          ...['questions', 'games', 'medicine', 'crisis', 'analytics', 'moderation', 'models', 'audit'].map((s) => ({
            path: s,
            element: P(s[0].toUpperCase() + s.slice(1), ['games', 'crisis'].includes(s) ? 3 : ['questions', 'medicine'].includes(s) ? 5 : 6),
          })),
        ],
      },
    ],
  },
  { path: '*', element: <RootRedirect /> },
]);
