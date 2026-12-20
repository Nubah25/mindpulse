import React, { lazy, Suspense, type ReactNode } from 'react';
import { Navigate, Outlet, createBrowserRouter, useLocation } from 'react-router-dom';
import type { Me } from './api/client';
import { useAuth } from './auth/AuthContext';
import { AdminLayout, PatientLayout } from './components/Layouts';
import { Spinner } from './components/ui';
import { AuthPage } from './pages/AuthPage';
// In the first download: sign-in, Today, and Emergency Support — which must open instantly, even on
// a slow connection. Everything else loads on demand (and is prefetched once Today has loaded).
import { Dashboard } from './pages/patient/Dashboard';
import { Emergency } from './pages/patient/Emergency';

/** Lazy page + its loader, so the loader can also be used to prefetch. */
function page<K extends string>(load: () => Promise<Record<K, React.ComponentType>>, name: K) {
  const C = lazy(() => load().then((m) => ({ default: m[name] })));
  return Object.assign(C, { preload: load });
}
const SignupPage = page(() => import('./pages/SignupPage'), 'SignupPage');
const Download = page(() => import('./pages/Download'), 'Download');
const Onboarding = page(() => import('./pages/patient/Onboarding'), 'Onboarding');
const WeeklyProgress = page(() => import('./pages/patient/WeeklyProgress'), 'WeeklyProgress');
const WeeklyProgressFlow = page(() => import('./pages/patient/WeeklyProgress'), 'WeeklyProgressFlow');
const Journal = page(() => import('./pages/patient/Journal'), 'Journal');
const SafeBox = page(() => import('./pages/patient/SafeBox'), 'SafeBox');
const Chat = page(() => import('./pages/patient/Chat'), 'Chat');
const Games = page(() => import('./pages/patient/Games'), 'Games');
const Music = page(() => import('./pages/patient/Music'), 'Music');
const Medicine = page(() => import('./pages/patient/Medicine'), 'Medicine');
const ScanPage = page(() => import('./pages/patient/rx/ScanPage'), 'ScanPage');
const PrescriptionPage = page(() => import('./pages/patient/rx/PrescriptionPage'), 'PrescriptionPage');
const Progress = page(() => import('./pages/patient/Progress'), 'Progress');
const MonthlyCheck = page(() => import('./pages/patient/MonthlyCheck'), 'MonthlyCheck');
const Settings = page(() => import('./pages/patient/Settings'), 'Settings');

/** Warm the patient pages in the background once the first screen is up. */
export function prefetchPatientPages() {
  for (const p of [WeeklyProgress, Journal, Chat, SafeBox, Games, Music, Medicine, Progress, MonthlyCheck, Settings]) void p.preload().catch(() => undefined);
}

// Staff-only screens are split out so patients never download them.
const AdminHome = lazy(() => import('./pages/admin/AdminHome').then((m) => ({ default: m.AdminHome })));
const CrisisAdmin = lazy(() => import('./pages/admin/CrisisAdmin').then((m) => ({ default: m.CrisisAdmin })));
const GamesAdmin = lazy(() => import('./pages/admin/GamesAdmin').then((m) => ({ default: m.GamesAdmin })));
const MusicAdmin = lazy(() => import('./pages/admin/MusicAdmin').then((m) => ({ default: m.MusicAdmin })));
const MedicineAdmin = lazy(() => import('./pages/admin/MedicineAdmin').then((m) => ({ default: m.MedicineAdmin })));
const Analytics = lazy(() => import('./pages/admin/Analytics').then((m) => ({ default: m.Analytics })));
const Moderation = lazy(() => import('./pages/admin/Moderation').then((m) => ({ default: m.Moderation })));
const ModelReports = lazy(() => import('./pages/admin/ModelReports').then((m) => ({ default: m.ModelReports })));
const AuditLog = lazy(() => import('./pages/admin/AuditLog').then((m) => ({ default: m.AuditLog })));
const QuestionSets = lazy(() => import('./pages/admin/QuestionSets').then((m) => ({ default: m.QuestionSets })));
const PrescriptionReviews = lazy(() => import('./pages/admin/PrescriptionReviews').then((m) => ({ default: m.PrescriptionReviews })));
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

/** Staff pages only one staff role may use; the other is sent back to the console home. */
function RoleOnly({ role }: { role: Me['role'] }) {
  const { me } = useAuth();
  return me?.role === role ? <Outlet /> : <Navigate to="/admin" replace />;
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


export const router = createBrowserRouter([
  { path: '/', element: <RootRedirect /> },
  // Public, signed in or not: the Android app download.
  { path: '/download', element: L(<Download />) },
  {
    element: <PublicOnly />,
    children: [
      { path: '/login', element: <AuthPage /> },
      { path: '/register', element: L(<SignupPage />) },
    ],
  },
  { element: <Guard roles={['patient']} onboarding="pending" />, children: [{ path: '/onboarding', element: L(<Onboarding />) }] },
  {
    element: <Guard roles={['patient']} onboarding="required" />,
    children: [
      { path: '/app/support', element: <Emergency /> },
      {
        path: '/app',
        element: <PatientLayout />,
        children: [
          { index: true, element: <Dashboard /> },
          { path: 'weekly-progress', element: L(<WeeklyProgress />) },
          { path: 'weekly-progress/start', element: L(<WeeklyProgressFlow />) },
          // Check-ins became Weekly Progress: old links land on the new page.
          { path: 'checkin', element: <Navigate to="/app/weekly-progress" replace /> },
          { path: 'journal', element: L(<Journal />) },
          { path: 'safebox', element: L(<SafeBox />) },
          { path: 'chat', element: L(<Chat />) },
          { path: 'games', element: L(<Games />) },
          { path: 'music', element: L(<Music />) },
          { path: 'medicine', element: L(<Medicine />) },
          { path: 'medicine/scan', element: L(<ScanPage />) },
          { path: 'medicine/prescriptions/:id', element: L(<PrescriptionPage />) },
          { path: 'reports', element: L(<Progress />) },
          { path: 'monthly', element: L(<MonthlyCheck />) },
          { path: 'settings', element: L(<Settings />) },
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
          { path: 'medicine', element: L(<MedicineAdmin />) },
          { element: <RoleOnly role="pharmacist_reviewer" />, children: [{ path: 'prescriptions', element: L(<PrescriptionReviews />) }] },
          {
            element: <RoleOnly role="admin" />,
            children: [
              { path: 'crisis', element: L(<CrisisAdmin />) },
              { path: 'games', element: L(<GamesAdmin />) },
              { path: 'music', element: L(<MusicAdmin />) },
              { path: 'questions', element: L(<QuestionSets />) },
              { path: 'analytics', element: L(<Analytics />) },
              { path: 'moderation', element: L(<Moderation />) },
              { path: 'models', element: L(<ModelReports />) },
              { path: 'audit', element: L(<AuditLog />) },
            ],
          },
        ],
      },
    ],
  },
  { path: '*', element: <RootRedirect /> },
]);
