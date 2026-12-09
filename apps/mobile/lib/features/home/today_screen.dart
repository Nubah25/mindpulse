import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';

import '../../core/i18n.dart';
import '../../core/realtime.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../checkin/checkin_screen.dart';
import '../progress/monthly_screen.dart';
import '../support/emergency_screen.dart';

final riskTodayProvider = FutureProvider.autoDispose<RiskToday?>((ref) {
  ref.watch(dataVersionProvider);
  return ref.read(apiProvider).risk.getRiskToday();
});
final recentDailyProvider = FutureProvider.autoDispose<List<CheckinSummary>>((ref) async {
  ref.watch(dataVersionProvider);
  return (await ref.read(apiProvider).checkins.listCheckins(kind: 'daily', days: 14)) ?? [];
});

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final me = ref.watch(sessionProvider).valueOrNull;
    final pending = ref.watch(pendingSupportProvider).valueOrNull ?? const [];
    final band = ref.watch(riskTodayProvider).valueOrNull?.band;
    final dailyDone = ref.watch(nextCheckinProvider('daily')).valueOrNull?.due == false;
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
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(pendingSupportProvider);
        ref.invalidate(riskTodayProvider);
        ref.invalidate(nextCheckinProvider);
        ref.invalidate(recentDailyProvider);
        ref.invalidate(assessmentsDueProvider);
      },
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 100), children: [
        Text(greeting, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        Semantics(header: true, child: Text(me?.profile?.displayName ?? '', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600, color: MpColors.sage))),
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
        _ThisWeek(rows: ref.watch(recentDailyProvider).valueOrNull ?? const [], t: t),
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            title: Text(t('dashboard.todayCheckin'), style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(dailyDone ? t('dashboard.done') : t('dashboard.notDone')),
            trailing: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44), padding: const EdgeInsets.symmetric(horizontal: 18)),
              onPressed: () => context.go('/checkin'),
              child: Text(dailyDone ? t('dashboard.again') : t('dashboard.start')),
            ),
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
            _QuickTile(icon: Icons.check_circle_outline, tint: const Color(0xFFF4EFE6), label: t('checkin.weeklyTitle'), onTap: () => context.go('/checkin?kind=weekly')),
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

/// "This week": daily routine scores for the last 7 days vs the 7 before (same rule as the web).
class _ThisWeek extends StatelessWidget {
  const _ThisWeek({required this.rows, required this.t});
  final List<CheckinSummary> rows;
  final Translate t;

  @override
  Widget build(BuildContext context) {
    String day(DateTime d) => '${d.year}-${d.month}-${d.day}';
    final byDay = <String, List<double>>{};
    for (final r in rows) {
      final s = r.totalScore;
      if (s != null) byDay.putIfAbsent(day(r.submittedAt.toLocal()), () => []).add(s.toDouble());
    }
    double avg(Iterable<double> xs) => xs.isEmpty ? 0 : xs.reduce((a, b) => a + b) / xs.length;
    final now = DateTime.now();
    final week = [for (var i = 6; i >= 0; i--) now.subtract(Duration(days: i))];
    final scores = [for (final d in week) byDay[day(d)] == null ? null : avg(byDay[day(d)]!)];
    final prev = [for (var i = 13; i >= 7; i--) ...?byDay[day(now.subtract(Duration(days: i)))]];
    final cur = scores.whereType<double>().toList();
    final diff = avg(cur) - avg(prev);
    final trend = cur.length >= 2 && prev.length >= 2 ? (diff >= 5 ? 'improving' : diff <= -5 ? 'worsening' : 'stable') : null;
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Card(
      color: MpColors.sage,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(t('dashboard.thisWeek'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
            if (trend != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: trend == 'worsening' ? MpColors.roseLight : MpColors.sageLight, borderRadius: BorderRadius.circular(12)),
                child: Text(t('dashboard.trend.$trend'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: trend == 'worsening' ? MpColors.rose : MpColors.sage)),
              ),
          ]),
          const SizedBox(height: 14),
          Semantics(
            label: t('dashboard.weekChart'),
            child: SizedBox(
              height: 80,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Container(
                        width: 18,
                        height: scores[i] == null ? 4 : (scores[i]!.clamp(8, 100) / 100) * 60,
                        decoration: BoxDecoration(
                          color: scores[i] == null ? Colors.white24 : (i == 6 ? Colors.white : Colors.white60),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(letters[week[i].weekday - 1], style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    ]),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          Text(t('dashboard.trendNote.${trend ?? 'none'}'), style: const TextStyle(color: Colors.white)),
        ]),
      ),
    );
  }
}
