import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';

import '../../core/support_button.dart';
import '../../core/i18n.dart';
import '../../core/realtime.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

final assessmentsDueProvider = FutureProvider.autoDispose<AssessmentsDue>((ref) async {
  ref.watch(dataVersionProvider);
  return (await ref.read(apiProvider).assessments.getDueAssessments())!;
});

/// Monthly PHQ-9 + GAD-7 (spec §7.1, §7.7), one question at a time like the web. The patient sees
/// only a soft verdict; a self-harm answer (item 9 > 0) opens Emergency Support from the server.
class MonthlyScreen extends ConsumerStatefulWidget {
  const MonthlyScreen({super.key});

  @override
  ConsumerState<MonthlyScreen> createState() => _MonthlyScreenState();
}

class _MonthlyScreenState extends ConsumerState<MonthlyScreen> {
  bool _started = false, _saving = false;
  int _i = 0;
  final Map<String, int> _answers = {};
  String? _error;
  String? _verdict;
  bool _done = false;

  Future<void> _finish(AssessmentsDue d) async {
    final t = ref.read(tProvider);
    setState(() {
      _saving = true;
      _error = null;
    });
    AssessmentPart part(QuestionSet s) => AssessmentPart(
          setId: s.id,
          answers: [for (final q in s.questions) OnboardingRequestBaselineAnswersInner(questionId: q.id, value: _answers[q.id]!)],
        );
    try {
      final res = (await ref.read(apiProvider).assessments.submitAssessment(AssessmentSubmit(
            source_: AssessmentSubmitSource_Enum.fromJson('mobile'),
            phq9: part(d.phq9),
            gad7: part(d.gad7),
          )))!;
      ref.invalidate(assessmentsDueProvider);
      if (!mounted) return;
      final ev = res.supportEvent;
      if (ev != null && ev.level.toJson() == 'emergency') return context.go('/support?event=${ev.id}');
      setState(() {
        _done = true;
        _verdict = res.assessment.verdict;
      });
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e, t));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final due = ref.watch(assessmentsDueProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t('monthly.title')), actions: const [supportAction]),
      body: due.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Padding(padding: const EdgeInsets.all(20), child: ErrorBanner(friendlyError(e, t), onRetry: () => ref.invalidate(assessmentsDueProvider))),
        data: (d) => ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 40), children: _content(context, d, t, lang)),
      ),
    );
  }

  List<Widget> _content(BuildContext context, AssessmentsDue d, Translate t, String lang) {
    final intro = Text(t('monthly.subtitle'));
    if (_done) {
      return [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(t('monthly.result.title'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(t('monthly.result.${_verdict ?? 'null'}'), style: const TextStyle(fontSize: 17)),
              const SizedBox(height: 16),
              if (_verdict == 'worsening')
                OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: MpColors.roseText(context)),
                  onPressed: () => context.push('/support'),
                  child: Text(t('monthly.openSupport')),
                ),
              const SizedBox(height: 8),
              FilledButton(onPressed: () => context.go('/today'), child: Text(t('monthly.backHome'))),
            ]),
          ),
        ),
      ];
    }
    if (!d.due) {
      final n = d.nextDueAt.toLocal();
      return [intro, const SizedBox(height: 16), Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(t('monthly.notDue', {'date': '${n.day}/${n.month}'}))))];
    }
    if (!_started) {
      return [intro, const SizedBox(height: 20), FilledButton(onPressed: () => setState(() => _started = true), child: Text(t('monthly.start')))];
    }

    final qs = [...d.phq9.questions, ...d.gad7.questions];
    final q = qs[_i];
    final last = _i == qs.length - 1;
    final options = (q.options as List? ?? const []).cast<Map<String, dynamic>>();
    final text = (lang == 'bn' ? q.textBn : null) ?? q.text;
    return [
      Row(children: [
        Expanded(child: Semantics(liveRegion: true, child: Text(t('monthly.progress', {'n': _i + 1, 'total': qs.length}), style: const TextStyle(fontWeight: FontWeight.w600, color: MpColors.sage)))),
        Text('${((_i + 1) / qs.length * 100).round()}%'),
      ]),
      const SizedBox(height: 6),
      ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: (_i + 1) / qs.length, minHeight: 6)),
      const SizedBox(height: 20),
      Text(t('monthly.prompt'), style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 4),
      Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600))),
      const SizedBox(height: 16),
      for (final o in options)
        ChoiceTile(
          label: ((lang == 'bn' ? o['labelBn'] : null) ?? o['label']) as String,
          selected: _answers[q.id] == o['value'],
          onTap: () {
            setState(() => _answers[q.id] = o['value'] as int);
            final at = _i;
            if (!last) Timer(const Duration(milliseconds: 180), () => mounted && _i == at ? setState(() => _i++) : null);
          },
        ),
      if (_error != null) ...[const SizedBox(height: 8), ErrorBanner(_error!)],
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: OutlinedButton(onPressed: _i == 0 || _saving ? null : () => setState(() => _i--), child: Text(t('common.back')))),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: FilledButton(
            onPressed: !_answers.containsKey(q.id) || _saving ? null : (last ? () => _finish(d) : () => setState(() => _i++)),
            child: Text(last ? (_saving ? t('common.saving') : t('monthly.finish')) : t('common.next')),
          ),
        ),
      ]),
    ];
  }
}
