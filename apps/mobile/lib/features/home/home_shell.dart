import '../update/update_prompt.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n.dart';
import '../../core/realtime.dart';
import '../medicine/dose_answers.dart';
import '../medicine/medicine_screen.dart';
import '../journal/voice_pending.dart';
import '../safebox/safebox_sync.dart';
import '../music/player.dart';
import '../weekly_progress/wp_api.dart' show wpPendingSyncProvider;
import '../weekly_progress/wp_widgets.dart';
import '../../core/session.dart';
import '../../core/support_button.dart';

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  // Bottom bar from the Core Screens mockup. Journal, Games (and Medicines later) open from Home.
  static const _tabs = [
    ('/today', 'nav.home', Icons.home_outlined),
    ('/weekly-progress', 'nav.weeklyProgress', Icons.event_available_outlined),
    ('/chat', 'nav.chat', Icons.chat_bubble_outline),
    ('/safebox', 'nav.safebox', Icons.lock_outline),
    ('/settings', 'nav.profile', Icons.person_outline),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    ref.watch(
        realtimeProvider); // keeps this user's socket open while the app shell is showing
    ref.watch(
        doseReminderSyncProvider); // phone-side dose reminders follow the person's medicines
    ref.watch(
        weeklyReminderSyncProvider); // and the weekly Weekly Progress reminder
    ref.watch(
        voiceUploadLoopProvider); // voice notes saved offline upload on their own
    ref.watch(wpPendingSyncProvider); // so do Weekly Progress answers
    ref.watch(doseAnswersLoopProvider); // and Taken / Skipped tapped in a reminder
    ref.watch(safeboxSyncLoopProvider); // and so do the titles of Safe Box items
    final index = _tabs
        .indexWhere((tab) => location.startsWith(tab.$1))
        .clamp(0, _tabs.length - 1);
    // "Get Support" sits in a fixed row at the top right, part of the layout, so it never covers a button, a field or
    // the tabs. On the Companion the top bar's "Talk to a Helpline" is the support entry, and Games stay a calm space.
    final showSupport = !location.startsWith('/chat') && !location.startsWith('/games');
    final home = Scaffold(
      body: SafeArea(
        // The tab content is its own semantics container: a page route's barrier inside it would otherwise hide the
        // top row (painted before it) from TalkBack.
        child: Column(children: [
          if (showSupport) const SupportTopRow(),
          // New app versions are offered on Home only (see UpdateWatcher).
          Expanded(key: const ValueKey('shell-body'), child: UpdateWatcher(location: location, child: Semantics(container: true, child: child))),
        ]),
      ),
      // The mini-player sits above the tabs, so music keeps playing (and stays in reach) on every screen.
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
        const MiniPlayer(),
        // Tab labels keep their size with large system text, so they never break mid-word (screen readers read them in full).
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.0,
          child: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (i) => context.go(_tabs[i].$1),
            destinations: [
              for (final tab in _tabs)
                NavigationDestination(icon: Icon(tab.$3), label: t(tab.$2))
            ],
          ),
        ),
      ]),
    );
    // Back from a tab or a tile goes Home first; from Home it leaves the app.
    return PopScope(
      canPop: location == '/today',
      onPopInvokedWithResult: (popped, _) {
        if (!popped) context.go('/today');
      },
      child: home,
    );
  }
}

/// Staff accounts use the web admin console.
class StaffNotice extends ConsumerWidget {
  const StaffNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(t('admin.title'),
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center),
                const SizedBox(height: 12),
                const Text(
                    'Admin and reviewer accounts use the MindPulse web portal.',
                    textAlign: TextAlign.center),
                const SizedBox(height: 24),
                FilledButton(
                    onPressed: () =>
                        ref.read(sessionProvider.notifier).signOut(),
                    child: Text(t('common.signOut'))),
              ]),
        ),
      ),
    );
  }
}
