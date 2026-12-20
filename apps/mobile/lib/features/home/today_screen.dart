import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';

import '../../core/i18n.dart';
import '../../core/realtime.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../progress/monthly_screen.dart';
import '../medicine/rx/scan_screen.dart' show scanAfterSignupKey;
import '../support/emergency_screen.dart';
import '../weekly_progress/wp_api.dart';
import '../weekly_progress/wp_widgets.dart';

final riskTodayProvider = FutureProvider.autoDispose<RiskToday?>((ref) {
  ref.watch(dataVersionProvider);
  return ref.read(apiProvider).risk.getRiskToday();
});

/// The one-time "Check-ins are now Weekly Progress" sheet is shown at most once per app session.
bool _introShownThisSession = false;

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wp = ref.watch(wpStatusProvider).valueOrNull;
    if (wp != null && wp.showIntro && !_introShownThisSession) {
      _introShownThisSession = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) showWeeklyIntroSheet(context, ref, wp);
      });
    }
    final t = ref.watch(tProvider);
    final me = ref.watch(sessionProvider).valueOrNull;
    final pendingLoad = ref.watch(pendingSupportProvider);
    final pending = pendingLoad.valueOrNull ?? const [];
    final band = ref.watch(riskTodayProvider).valueOrNull?.band;
    final monthlyDue = ref.watch(assessmentsDueProvider).valueOrNull?.due == true;
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? t('dashboard.morning') : hour < 17 ? t('dashboard.afternoon') : t('dashboard.evening');

    // Safety net (§7.8): an emergency event never shown yet (e.g. weekly Q5 > 0 answered on the web)
    // opens Emergency Support straight away. Once seen, it stays as a banner until acknowledged.
    final unseen = pending.where((e) => e.level.toJson() == 'emergency' && e.shownAt == null).firstOrNull;
    if (unseen != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/support?event=${unseen.id}');
      });
    } else if (pendingLoad.hasValue && ref.read(prefsProvider).getBool(scanAfterSignupKey) == true) {
      // Chosen at sign-up: open the scan once, after setup — only once the safety check above has loaded.
      ref.read(prefsProvider).remove(scanAfterSignupKey);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.push('/medicine/scan');
      });
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(pendingSupportProvider);
        ref.invalidate(riskTodayProvider);
        ref.invalidate(wpStatusProvider);
        ref.invalidate(assessmentsDueProvider);
      },
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 100), children: [
        Text(greeting, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        Semantics(header: true, child: Text(me?.profile?.displayName ?? '', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600, color: MpColors.sage))),
        const SizedBox(height: 16),
        // "Your week in 5 questions" — at the top while it's due.
        const WeeklyProgressCard(),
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
        // Soft label + next step only — never a number (spec §7.7).
        if (band != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('risk.today'), style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 4),
                Text(t('risk.labels.$band'), style: Theme.of(context).textTheme.titleLarge?.copyWith(color: MpColors.sage, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Text(t('risk.nextSteps.$band')),
              ]),
            ),
          ),
        if (monthlyDue)
          Card(
            color: MpColors.sageLight,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              title: Text(t('monthly.homeTitle'), style: const TextStyle(fontWeight: FontWeight.w600, color: MpColors.sage)),
              subtitle: Text(t('monthly.homeBody')),
              trailing: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44), padding: const EdgeInsets.symmetric(horizontal: 18)),
                onPressed: () => context.push('/monthly'),
                child: Text(t('monthly.start')),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(t('dashboard.quick'), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.6,
          children: [
            _QuickTile(icon: Icons.mic_none_rounded, tint: MpColors.sageLight, label: t('dashboard.quickItems.journal'), onTap: () => context.go('/journal')),
            _QuickTile(icon: Icons.spa_outlined, tint: const Color(0xFFEAF5F1), label: t('dashboard.quickItems.games'), onTap: () => context.go('/games')),
            _QuickTile(icon: Icons.music_note_outlined, tint: const Color(0xFFDDEFF8), label: t('music.dashboard.title'), onTap: () => context.go('/music')),
            _QuickTile(icon: Icons.lock_outline, tint: MpColors.roseLight, label: t('dashboard.quickItems.safebox'), onTap: () => context.go('/safebox')),
            _QuickTile(icon: Icons.medication_outlined, tint: MpColors.roseLight, label: t('medicine.title'), onTap: () => context.push('/medicine')),
            _QuickTile(icon: Icons.insights_outlined, tint: MpColors.sageLight, label: t('progress.title'), onTap: () => context.push('/progress')),
            _QuickTile(icon: Icons.event_note_outlined, tint: const Color(0xFFEAF5F1), label: t('monthly.title'), onTap: () => context.push('/monthly')),
          ],
        ),
      ]),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({required this.icon, required this.tint, required this.label, required this.onTap});
  final IconData icon;
  final Color tint;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Container(width: 38, height: 38, decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: MpColors.sage)),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}
