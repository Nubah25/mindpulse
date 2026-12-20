import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';

import '../features/auth/auth_screen.dart';
import '../features/auth/signup_screen.dart';
import '../features/chat/chat_screen.dart';
import '../features/journal/journal_screen.dart';
import '../features/safebox/safebox_screen.dart';
import '../features/games/games_screen.dart';
import '../features/home/home_shell.dart';
import '../features/home/today_screen.dart';
import '../features/medicine/medicine_screen.dart';
import '../features/medicine/rx/prescription_screen.dart';
import '../features/medicine/rx/scan_screen.dart';
import '../features/music/catalogue.dart';
import '../features/music/music_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/progress/monthly_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/support/emergency_screen.dart';
import '../features/medicine/dose_notifications.dart';
import '../features/weekly_progress/wp_flow.dart';
import '../features/weekly_progress/wp_progress.dart';
import 'session.dart';
import 'brand.dart';
import 'theme.dart';

/// Bridges Riverpod session changes into go_router's refreshListenable.
class _SessionListenable extends ChangeNotifier {
  _SessionListenable(Ref ref) {
    ref.listen(sessionProvider, (_, __) => notifyListeners());
  }
}

String? redirectFor(AsyncValue<Me?> session, String location) {
  if (session.isLoading && !session.hasValue) return location == '/splash' ? null : '/splash';
  final me = session.valueOrNull;
  final public = location == '/login' || location == '/register';
  if (me == null) return public ? null : '/login';
  if (me.role != 'patient') return location == '/staff' ? null : '/staff';
  if (!me.onboarded) return location == '/onboarding' ? null : '/onboarding';
  if (public || location == '/splash' || location == '/onboarding' || location == '/staff') return '/today';
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: _SessionListenable(ref),
    redirect: (context, state) => redirectFor(ref.read(sessionProvider), state.matchedLocation),
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const AuthScreen()),
      GoRoute(path: '/register', builder: (_, __) => const SignupScreen()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/staff', builder: (_, __) => const StaffNotice()),
      GoRoute(
        path: '/support',
        pageBuilder: (_, state) => MaterialPage(fullscreenDialog: true, child: EmergencyScreen(eventId: state.uri.queryParameters['event'])),
      ),
      GoRoute(path: '/medicine', builder: (_, state) => MedicineScreen(addManual: state.uri.queryParameters['add'] == 'manual')),
      GoRoute(path: '/medicine/scan', builder: (_, __) => const ScanScreen()),
      GoRoute(path: '/medicine/prescriptions/:id', builder: (_, state) => PrescriptionScreen(id: state.pathParameters['id']!)),
      GoRoute(path: '/progress', builder: (_, __) => const ProgressScreen()),
      GoRoute(path: '/monthly', builder: (_, __) => const MonthlyScreen()),
      // The Weekly Progress questions, full screen (a reminder notification opens straight here).
      GoRoute(path: '/weekly-progress/start', pageBuilder: (_, __) => const MaterialPage(fullscreenDialog: true, child: WpFlowScreen())),
      GoRoute(
          path: '/games/:id',
          redirect: (_, state) => retiredModeRedirect(state.pathParameters['id']!, state.uri.queryParameters['mode']),
          pageBuilder: (_, state) => MaterialPage(fullscreenDialog: true, child: PlayGameScreen(gameId: state.pathParameters['id']!, mode: state.uri.queryParameters['mode']))),
      ShellRoute(
        builder: (_, state, child) => HomeShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(path: '/today', builder: (_, __) => const TodayScreen()),
          GoRoute(path: '/weekly-progress', builder: (_, __) => const WeeklyProgressScreen()),
          // Check-ins became Weekly Progress: old links land on the new page.
          GoRoute(path: '/checkin', redirect: (_, __) => '/weekly-progress'),
          GoRoute(path: '/journal', builder: (_, __) => const JournalScreen()),
          GoRoute(path: '/safebox', builder: (_, state) => SafeBoxScreen(key: ValueKey(state.uri.query), initialTab: state.uri.queryParameters['tab'])),
          GoRoute(path: '/chat', builder: (_, __) => const ChatScreen()),
          GoRoute(path: '/games', builder: (_, state) => GamesScreen(key: ValueKey(state.uri.query), retired: state.uri.queryParameters['retired'] == '1', intro: state.uri.queryParameters['intro'])),
          GoRoute(path: '/music', builder: (_, state) => MusicScreen(key: ValueKey(state.uri.query), initialTab: int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0, initialMood: state.uri.queryParameters['mood'])),
          GoRoute(path: '/music/playlist/:id', builder: (_, state) => PlaylistScreen(id: state.pathParameters['id']!)),
          // "See all": a category or Trending, scrolling on and on.
          GoRoute(path: '/music/category/:id', builder: (_, state) => CategoryScreen(id: state.pathParameters['id']!)),
          GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
        ],
      ),
    ],
  );
  // Tapping a Weekly Progress notification opens question 1.
  onNotificationRoute = (route) => router.push(route);
  return router;
});

/// While the app checks the saved sign-in: the name and a spinner, then a reassuring line if it's slow
/// (the first request after the server has been idle can take a few seconds).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool slow = false;
  late final Timer _timer = Timer(const Duration(seconds: 6), () => setState(() => slow = true));

  @override
  void initState() {
    super.initState();
    _timer; // start it
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  /// Continues the phone's launch screen without a jump: the same background and the logo at the same
  /// size (100 dp) in the same place, then the name and a spinner below it.
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: dark ? MpColors.darkBackground : MpColors.logoBackground,
      body: Stack(children: [
        // The launch window ends above the navigation bar, so its logo is centred there too.
        Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewPaddingOf(context).bottom),
          child: const Center(child: MindPulseLogo(size: 100)),
        ),
        Align(
          alignment: const Alignment(0, 0.42),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('MindPulse', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
            if (slow) ...[
              const SizedBox(height: 16),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 32), child: Text('Connecting… this can take a few seconds.', textAlign: TextAlign.center)),
            ],
          ]),
        ),
      ]),
    );
  }
}
