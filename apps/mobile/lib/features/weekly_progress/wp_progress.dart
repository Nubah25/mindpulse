import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'wp_api.dart';
import 'wp_logic.dart';
import 'wp_widgets.dart';

/// Calm colours for the three bands — never alarm red for the hardest one (§6.4).
Color bandColor(String band) => switch (band) { 'high' => const Color(0xFF9A5B13), 'moderate' => const Color(0xFF7A6514), _ => MpColors.sage };
Color bandTint(String band) => switch (band) { 'high' => const Color(0xFFFBEBD6), 'moderate' => const Color(0xFFF8F0D8), _ => MpColors.sageLight };

/// The Weekly Progress tab: start (when due), this week, the 12-week chart, five areas, notes, next step.
class WeeklyProgressScreen extends ConsumerStatefulWidget {
  const WeeklyProgressScreen({super.key});
  @override
  ConsumerState<WeeklyProgressScreen> createState() => _WeeklyProgressScreenState();
}

class _WeeklyProgressScreenState extends ConsumerState<WeeklyProgressScreen> {
  @override
  void initState() {
    super.initState();
    // Answers saved while offline go out as soon as this screen opens online.
    final repo = ref.read(wpRepoProvider);
    if (repo.hasPending) {
      repo.flushPending().then((r) {
        if (r == null || !mounted) return;
        ref.invalidate(wpStatusProvider);
        ref.invalidate(wpHistoryProvider);
        if (r.supportLevel == 'emergency' && r.supportEventId != null) context.push('/support?event=${r.supportEventId}');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final history = ref.watch(wpHistoryProvider);
    final pending = ref.watch(wpRepoProvider).hasPending;
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(wpStatusProvider);
        ref.invalidate(wpHistoryProvider);
      },
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 100), children: [
        Semantics(header: true, child: Text(t('weeklyProgress.title'), style: Theme.of(context).textTheme.headlineSmall)),
        const SizedBox(height: 4),
        Text(t('weeklyProgress.subtitle')),
        const SizedBox(height: 12),
        if (pending) Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(t('weeklyProgress.offlinePending')))),
        const WeeklyProgressCard(),
        ...history.when(
          loading: () => const [Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))],
          error: (e, _) => [ErrorBanner(friendlyError(e, t('common.error')))],
          data: (weeks) {
            final done = weeks.where((w) => w.record != null).toList();
            if (done.isEmpty) return [Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Text(t('weeklyProgress.empty'))), const WpDisclaimer()];
            final latest = done.last.record!;
            final prev = done.length > 1 ? done[done.length - 2].record : null;
            return [
              WpWeekView(record: latest, previous: prev?.scores, hadEarlierWeek: prev != null, nextStep: latest.nextStep ?? 'encourage', showDisclaimer: false),
              const SizedBox(height: 8),
              WpChart(weeks: weeks),
              const SizedBox(height: 8),
              const WpDisclaimer(),
            ];
          },
        ),
      ]),
    );
  }
}

/// One week's result: band in friendly words, trend, hardest / most improved, five areas, notes, next step.
class WpWeekView extends ConsumerWidget {
  const WpWeekView({super.key, required this.record, this.previous, required this.hadEarlierWeek, required this.nextStep, this.phq9Early = false, this.showDisclaimer = true});
  final WpRecord record;
  final Map<String, int>? previous;
  final bool hadEarlierWeek;
  final String nextStep;
  final bool phq9Early;
  final bool showDisclaimer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final areas = areasOf(record.scores, previous);
    final trend = trendLabel(record.trend, hadEarlierWeek: hadEarlierWeek);
    final notes = record.flags.where((f) => f != 'core_mood_signs' || record.flags.length == 1).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        color: bandTint(record.band),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('weeklyProgress.thisWeek'), style: const TextStyle(color: Color(0xFF4A5A60))),
            const SizedBox(height: 4),
            Text(t('weeklyProgress.bands.${record.band}'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: bandColor(record.band), fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(t('weeklyProgress.trend.$trend'), style: const TextStyle(color: Color(0xFF1F2A2E))),
            if (areas.improved != null) Text(t('weeklyProgress.improved', {'area': t('weeklyProgress.areas.${areas.improved}')}), style: const TextStyle(color: Color(0xFF1F2A2E))),
            if (areas.hardest != null) Text(t('weeklyProgress.hardest', {'area': t('weeklyProgress.areas.${areas.hardest}')}), style: const TextStyle(color: Color(0xFF1F2A2E))),
          ]),
        ),
      ),
      _FiveAreas(scores: record.scores, previous: previous),
      if (notes.isNotEmpty)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('weeklyProgress.notesTitle'), style: const TextStyle(fontWeight: FontWeight.w700)),
              for (final f in notes) ...[
                const SizedBox(height: 8),
                Text(t('weeklyProgress.notes.$f')),
                if (f == 'sleep_change_pattern' && record.sleepChip != null)
                  Text(t('weeklyProgress.sleepNote', {'chip': t('weeklyProgress.sleepChips.${record.sleepChip}')}), style: Theme.of(context).textTheme.bodySmall),
              ],
            ]),
          ),
        ),
      _NextStep(nextStep: nextStep, flags: record.flags, phq9Early: phq9Early),
      if (showDisclaimer) const WpDisclaimer(),
    ]);
  }
}

class _FiveAreas extends ConsumerWidget {
  const _FiveAreas({required this.scores, this.previous});
  final Map<String, int> scores;
  final Map<String, int>? previous;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    Widget bar(double v, Color c, double h) => ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: v / 3, minHeight: h, color: c, backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t('weeklyProgress.fiveAreas'), style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(t('weeklyProgress.thisVsLast'), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          for (final k in wpItems)
            Semantics(
              label: '${t('weeklyProgress.areas.$k')}: ${scores[k]} / 3'
                  '${previous == null ? '' : ', ${t('weeklyProgress.lastWeek')}: ${previous![k]} / 3'}',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  SizedBox(width: 96, child: Text(t('weeklyProgress.areas.$k'))),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      bar((scores[k] ?? 0).toDouble(), MpColors.sage, 10),
                      if (previous != null) ...[const SizedBox(height: 3), bar((previous![k] ?? 0).toDouble(), const Color(0xFF9CB8B0), 5)],
                    ]),
                  ),
                ]),
              ),
            ),
          if (previous == null) Text(t('weeklyProgress.noLastWeek'), style: Theme.of(context).textTheme.bodySmall),
        ]),
      ),
    );
  }
}

class _NextStep extends ConsumerWidget {
  const _NextStep({required this.nextStep, required this.flags, required this.phq9Early});
  final String nextStep;
  final List<String> flags;
  final bool phq9Early;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final actions = <(String, IconData, VoidCallback)>[
      if (nextStep == 'encourage') ...[
        ('game', Icons.spa_outlined, () => context.go('/games')),
        ('music', Icons.music_note_outlined, () => context.go(flags.contains('sleep_change_pattern') ? '/music?mood=tired' : '/music')),
      ],
      if (nextStep == 'extra_support') ...[
        ('safebox', Icons.lock_outline, () => context.go('/safebox')),
        if (flags.contains('sleep_change_pattern')) ('music', Icons.bedtime_outlined, () => context.go('/music?mood=tired')) else ('game', Icons.spa_outlined, () => context.go('/games')),
        ('chat', Icons.chat_bubble_outline, () => context.go('/chat')),
      ],
      if (nextStep == 'professional') ...[
        ('support', Icons.favorite_border, () => context.push('/support')),
        ('report', Icons.description_outlined, () => context.push('/progress')),
        if (phq9Early) ('monthly', Icons.event_note_outlined, () => context.push('/monthly')),
        ('chat', Icons.chat_bubble_outline, () => context.go('/chat')),
      ],
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t('weeklyProgress.nextTitle'), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(t('weeklyProgress.next.$nextStep')),
          if (phq9Early) Padding(padding: const EdgeInsets.only(top: 4), child: Text(t('weeklyProgress.phq9Early'))),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (key, icon, go) in actions) OutlinedButton.icon(onPressed: go, icon: Icon(icon), label: Text(t('weeklyProgress.actions.$key'))),
          ]),
        ]),
      ),
    );
  }
}

/// Weekly totals for the last 12 weeks, with the three band zones softly shaded; missed weeks are gaps.
class WpChart extends ConsumerWidget {
  const WpChart({super.key, required this.weeks});
  final List<WpWeek> weeks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Screen readers get the same data as a list (colour is never the only signal).
    final spoken = [
      for (final w in weeks)
        '${t('weeklyProgress.week', {'date': '${w.weekStart.toLocal().day}/${w.weekStart.toLocal().month}'})}: '
            '${w.record == null ? t('weeklyProgress.missed') : '${w.record!.total} (${t('weeklyProgress.bands.${w.record!.band}')})'}',
    ].join('; ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('weeklyProgress.chart'), style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(t('weeklyProgress.chartHint'), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          Semantics(
            label: '${t('weeklyProgress.chartTable')}: $spoken',
            excludeSemantics: true,
            child: SizedBox(height: 160, width: double.infinity, child: CustomPaint(painter: _ChartPainter(weeks, dark))),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 12, runSpacing: 4, children: [
            for (final b in const ['low', 'moderate', 'high'])
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 12, height: 12, decoration: BoxDecoration(color: bandTint(b), border: Border.all(color: bandColor(b)), borderRadius: BorderRadius.circular(3))),
                const SizedBox(width: 4),
                Text(t('weeklyProgress.bands.$b'), style: Theme.of(context).textTheme.bodySmall),
              ]),
          ]),
        ]),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.weeks, this.dark);
  final List<WpWeek> weeks;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    double y(num total) => size.height - (total / 15) * size.height;
    // Band zones: 0–4, 5–9, 10–15 (lower is easier).
    for (final (lo, hi, band) in const [(0, 4.5, 'low'), (4.5, 9.5, 'moderate'), (9.5, 15, 'high')]) {
      canvas.drawRect(Rect.fromLTRB(0, y(hi), size.width, y(lo)), Paint()..color = bandTint(band).withValues(alpha: dark ? 0.25 : 0.7));
    }
    final n = max(1, weeks.length - 1);
    double x(int i) => weeks.length == 1 ? size.width / 2 : i * size.width / n;
    final line = Paint()
      ..color = dark ? const Color(0xFF9CD3C5) : MpColors.sage
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    Path? path;
    for (var i = 0; i < weeks.length; i++) {
      final r = weeks[i].record;
      if (r == null) {
        path = null; // a missed week is a neutral gap
        continue;
      }
      final p = Offset(x(i), y(r.total));
      if (path == null) {
        path = Path()..moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, line);
      canvas.drawCircle(p, 4.5, Paint()..color = line.color);
    }
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) => old.weeks != weeks || old.dark != dark;
}
