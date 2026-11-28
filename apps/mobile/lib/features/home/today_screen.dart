import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../support/emergency_screen.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final me = ref.watch(sessionProvider).valueOrNull;
    final pending = ref.watch(pendingSupportProvider).valueOrNull ?? const [];

    // Safety net (§7.8): an emergency event never shown yet (e.g. weekly Q5 > 0 answered on the web)
    // opens Emergency Support straight away. Once seen, it stays as a banner until acknowledged.
    final unseen = pending.where((e) => e.level.toJson() == 'emergency' && e.shownAt == null).firstOrNull;
    if (unseen != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/support?event=${unseen.id}');
      });
    }

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(pendingSupportProvider),
      child: ListView(padding: const EdgeInsets.all(20), children: [
        Semantics(header: true, child: Text(t('dashboard.greeting', {'name': me?.profile?.displayName ?? ''}), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600, color: MpColors.sage))),
        const SizedBox(height: 16),
        if (pending.isNotEmpty)
          Card(
            color: MpColors.roseLight,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(t('emergency.banner'), style: const TextStyle(color: MpColors.rose, fontSize: 17)),
                const SizedBox(height: 12),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: MpColors.rose),
                  onPressed: () => context.push('/support?event=${pending.first.id}'),
                  child: Text(t('emergency.open')),
                ),
              ]),
            ),
          ),
        Card(child: ListTile(title: Text(t('dashboard.todayCheckin')), subtitle: Text(t('dashboard.comingSoon')))),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('dashboard.goals'), style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final g in me?.profile?.helpGoals ?? const <String>[]) Chip(label: Text(t('onboarding.goalOptions.$g'))),
              ]),
            ]),
          ),
        ),
        Card(child: ListTile(title: Text(t('dashboard.trend')), subtitle: Text(t('dashboard.comingSoon')))),
      ]),
    );
  }
}
