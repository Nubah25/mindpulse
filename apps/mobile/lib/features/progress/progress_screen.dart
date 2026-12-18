import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/support_button.dart';
import '../../core/i18n.dart';
import '../../core/realtime.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../music/music_api.dart';
import '../weekly_progress/wp_widgets.dart';

final reportProvider = FutureProvider.autoDispose.family<ReportSummary, String>((ref, period) async {
  ref.watch(dataVersionProvider);
  return (await ref.read(apiProvider).risk.getReportSummary(period: period))!;
});

/// The patient's own progress (spec §7.9), same content as the web Progress page: everyday words
/// and counts, never clinical scores; the PDF can be shared if they choose.
class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  String _period = 'week';
  bool _sharing = false;
  String? _error;

  Future<void> _share() async {
    final t = ref.read(tProvider);
    setState(() {
      _sharing = true;
      _error = null;
    });
    try {
      final bytes = await ref.read(apiProvider).reportPdf(_period);
      final name = 'mindpulse-report-${DateTime.now().toIso8601String().substring(0, 10)}.pdf';
      await SharePlus.instance.share(ShareParams(files: [XFile.fromData(Uint8List.fromList(bytes), mimeType: 'application/pdf', name: name)], fileNameOverrides: [name]));
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e, t));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final report = ref.watch(reportProvider(_period));
    return Scaffold(
      appBar: AppBar(title: Text(t('progress.title')), actions: const [supportAction]),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(reportProvider),
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 40), children: [
          Text(t('progress.subtitle')),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: [ButtonSegment(value: 'week', label: Text(t('progress.week'))), ButtonSegment(value: 'month', label: Text(t('progress.month')))],
            selected: {_period},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _period = s.first),
          ),
          const SizedBox(height: 16),
          ...report.when(
            loading: () => const [Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))],
            error: (e, _) => [ErrorBanner(friendlyError(e, t), onRetry: () => ref.invalidate(reportProvider(_period)))],
            data: (r) => _body(context, r, t),
          ),
          // "Music helped you 4 of the last 5 times you felt stressed" — only after 3+ before/after answers.
          if (ref.watch(musicInsightProvider).valueOrNull case final i?)
            Card(
              child: ListTile(
                leading: const Icon(Icons.music_note_rounded),
                title: Text(t('music.insight', {'helped': i.helped, 'total': i.total, 'mood': t('music.moods.${i.mood}')})),
              ),
            ),
          if (_error != null) ...[const SizedBox(height: 8), ErrorBanner(_error!)],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _sharing || !report.hasValue ? null : _share,
            icon: const Icon(Icons.ios_share),
            label: Text(_sharing ? t('progress.downloading') : t('progress.download')),
          ),
          const SizedBox(height: 8),
          Text(t('progress.share'), style: Theme.of(context).textTheme.bodySmall),
        ]),
      ),
    );
  }

  List<Widget> _body(BuildContext context, ReportSummary r, Translate t) {
    String date(DateTime? d) => d == null ? '' : '${d.toLocal().day}/${d.toLocal().month}';
    final verdict = r.monthlyCheck.lastVerdict;
    final wp = r.weeklyProgress;
    return [
      _Section(title: t('weeklyProgress.title'), children: [
        if (wp.latest case final l?) ...[
          Text(t('progress.latestWeek', {'band': t('weeklyProgress.bands.${l.band ?? 'low'}')}), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text([if (l.trend != null) t('weeklyProgress.trend.${l.trend}'), t('progress.weeksAnswered', {'n': wp.weeksAnswered})].join(' · ')),
        ] else
          Text(t('weeklyProgress.empty')),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(onPressed: () => context.go('/weekly-progress'), child: Text(t('progress.seeWeekly'))),
        ),
        const WpDisclaimer(),
      ]),
      _Section(title: t('progress.days'), children: [
        _Row(t('progress.goodStretch'), t('progress.daysN', {'n': r.dayLabels.goodStretch}), MpColors.sageLight),
        _Row(t('progress.steady'), t('progress.daysN', {'n': r.dayLabels.steady}), const Color(0xFFF4EFE6)),
        _Row(t('progress.tougher'), t('progress.daysN', {'n': r.dayLabels.tougher}), MpColors.roseLight),
      ]),
      _Section(title: t('progress.monthlyCheck'), children: [
        Text(verdict != null ? t('progress.lastResult', {'label': t('progress.verdict.$verdict')}) : t('progress.noComparison')),
        if (r.monthlyCheck.nextDueAt != null) Text(t('progress.nextDue', {'date': date(r.monthlyCheck.nextDueAt)}), style: Theme.of(context).textTheme.bodySmall),
      ]),
      _Section(title: t('progress.journal'), children: [
        Text(t('progress.journalN', {'n': r.journal.entries})),
        if (r.journal.entries > 0)
          Text('${t('journal.moods.calm')} ${r.journal.calm} · ${t('journal.moods.okay')} ${r.journal.okay} · ${t('journal.moods.low')} ${r.journal.low}', style: Theme.of(context).textTheme.bodySmall),
      ]),
      _Section(title: t('progress.games'), children: [
        Text(t('progress.gamesN', {'n': r.games.sessions})),
        if (r.games.favourite != null) Text(t('progress.favourite', {'name': r.games.favourite}), style: Theme.of(context).textTheme.bodySmall),
      ]),
      _Section(title: t('progress.medicine'), children: [
        Text(r.medicine != null ? t('progress.medicineN', {'taken': r.medicine!.daysAllTaken, 'total': r.medicine!.daysWithDoses}) : t('progress.noMedicine')),
      ]),
      if (r.earlier case final e?)
        _Section(title: t('progress.earlier'), children: [
          Text(t('progress.earlierBody', {'n': e.daily + e.weekly, 'from': date(e.from), 'to': date(e.to)})),
          if (e.mood != null) Text(t('progress.mood', {'mood': t('progress.moods.${e.mood}')}), style: Theme.of(context).textTheme.bodySmall),
          if (e.sleepHours != null) Text(t('progress.sleep', {'n': e.sleepHours}), style: Theme.of(context).textTheme.bodySmall),
        ]),
    ];
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Semantics(header: true, child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16))),
            const SizedBox(height: 8),
            ...children,
          ]),
        ),
      );
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, this.tone);
  final String label, value;
  final Color tone;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: tone, shape: BoxShape.circle, border: Border.all(color: Colors.black12))),
          const SizedBox(width: 8),
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      );
}
