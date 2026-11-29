import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  static const _tabs = [
    ('/today', 'nav.today', Icons.wb_sunny_outlined),
    ('/checkin', 'nav.checkin', Icons.check_circle_outline),
    ('/journal', 'nav.journal', Icons.edit_note),
    ('/chat', 'nav.chat', Icons.chat_bubble_outline),
    ('/games', 'nav.games', Icons.spa_outlined),
    ('/settings', 'nav.settings', Icons.tune),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final index = _tabs.indexWhere((tab) => location.startsWith(tab.$1)).clamp(0, _tabs.length - 1);
    return Scaffold(
      body: SafeArea(child: child),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'support',
        backgroundColor: Theme.of(context).colorScheme.errorContainer,
        foregroundColor: Theme.of(context).colorScheme.onErrorContainer,
        onPressed: () => context.push('/support'),
        icon: const Icon(Icons.favorite_border),
        label: Text(t('nav.support')),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => context.go(_tabs[i].$1),
        destinations: [for (final tab in _tabs) NavigationDestination(icon: Icon(tab.$3), label: t(tab.$2))],
      ),
    );
  }
}

class ComingSoon extends ConsumerWidget {
  const ComingSoon({super.key, required this.titleKey, required this.phase});
  final String titleKey;
  final int phase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(t(titleKey), style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(20), child: Text('${t('dashboard.comingSoon')} (Phase $phase).'))),
    ]);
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
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(t('admin.title'), style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            const Text('Admin and reviewer accounts use the MindPulse web portal.', textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton(onPressed: () => ref.read(sessionProvider.notifier).signOut(), child: Text(t('common.signOut'))),
          ]),
        ),
      ),
    );
  }
}
