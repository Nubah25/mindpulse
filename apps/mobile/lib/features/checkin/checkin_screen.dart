import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';

import '../../core/i18n.dart';
import '../../core/realtime.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

final nextCheckinProvider = FutureProvider.autoDispose.family<CheckinNext, String>(
  (ref, kind) async {
    ref.watch(dataVersionProvider);
    return (await ref.read(apiProvider).checkins.getNextCheckin(kind))!;
  },
);

const _faces = ['☹', '🙁', '😐', '🙂', '😀'];
const _weeklyTag = {'weekly_q1': 'mood', 'weekly_q2': 'mood', 'weekly_q3': 'anxiety', 'weekly_q4': 'energy', 'weekly_q5': 'safety'};

/// Daily & weekly check-ins on one screen (spec §7.1). Scoring and escalation happen on the
/// server; weekly Q5 > 0 comes back as an emergency event and opens Emergency Support.
class CheckinScreen extends ConsumerStatefulWidget {
  const CheckinScreen({super.key, this.initialKind = 'daily'});
  final String initialKind;

  @override
  ConsumerState<CheckinScreen> createState() => _CheckinScreenState();
}

class _CheckinScreenState extends ConsumerState<CheckinScreen> {
  late String _kind = widget.initialKind == 'weekly' ? 'weekly' : 'daily';
  final Map<String, Object> _answers = {};
  bool _busy = false, _showMissing = false, _saved = false;
  String? _error;

  void _switch(String kind) => setState(() {
        _kind = kind;
        _answers.clear();
        _saved = false;
        _showMissing = false;
        _error = null;
      });

  Future<void> _submit(CheckinNext next) async {
    final qs = next.set_.questions;
    if (qs.any((q) => !_answers.containsKey(q.id))) return setState(() => _showMissing = true);
    final t = ref.read(tProvider);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = (await ref.read(apiProvider).checkins.submitCheckin(CheckinSubmit(
            kind: CheckinSubmitKindEnum.fromJson(_kind)!,
            setId: next.set_.id,
            source_: CheckinSubmitSource_Enum.fromJson('mobile'),
            answers: [for (final q in qs) CheckinSubmitAnswersInner(questionId: q.id, value: _answers[q.id])],
          )))!;
      ref.invalidate(nextCheckinProvider);
      if (!mounted) return;
      final ev = res.supportEvent;
      if (ev != null && ev.level.toJson() == 'emergency') return context.go('/support?event=${ev.id}');
      setState(() {
        _saved = true;
        _answers.clear();
        _showMissing = false;
      });
    } catch (e) {
      setState(() => _error = friendlyError(e, t('common.error')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final next = ref.watch(nextCheckinProvider(_kind));
    final usualSleep = ref.watch(sessionProvider).valueOrNull?.profile?.usualSleepHours?.toDouble() ?? 7;

    return ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 100), children: [
      Text(_kind == 'weekly' ? t('checkin.weeklyTitle') : t('checkin.title'), style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 12),
      SegmentedButton<String>(
        segments: [ButtonSegment(value: 'daily', label: Text(t('checkin.daily'))), ButtonSegment(value: 'weekly', label: Text(t('checkin.weekly')))],
        selected: {_kind},
        showSelectedIcon: false,
        onSelectionChanged: (s) => _switch(s.first),
      ),
      const SizedBox(height: 16),
      ...next.when(
        loading: () => const [Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))],
        error: (e, _) => [ErrorBanner(friendlyError(e, t('common.error')))],
        data: (n) {
          final qs = n.set_.questions;
          return [
            if (_saved) _Note(_kind == 'daily' ? t('checkin.savedDaily') : t('checkin.savedWeekly')),
            if (!_saved && !n.due)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(_kind == 'daily' ? t('checkin.doneToday') : t('checkin.weeklyNotDue', {'when': _date(n.lastSubmittedAt, lang)})),
              ),
            if (_kind == 'weekly') ...[
              Text(t('checkin.weeklyIntro')),
              const SizedBox(height: 4),
              Text(t('checkin.weeklyScale'), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),
            ],
            for (final q in qs)
              _kind == 'weekly'
                  ? _WeeklyItem(
                      q: q, t: t, lang: lang, value: _answers[q.id] as int?, missing: _showMissing && !_answers.containsKey(q.id),
                      onChanged: (v) => setState(() => _answers[q.id] = v),
                    )
                  : _DailyItem(
                      q: q, t: t, lang: lang, value: _answers[q.id], usualSleep: usualSleep, missing: _showMissing && !_answers.containsKey(q.id),
                      onChanged: (v) => setState(() {
                        _answers[q.id] = v;
                        _saved = false;
                      }),
                      // The slider's starting value is an answer, but not an edit: keep "saved" showing.
                      onDefault: (v) => setState(() => _answers[q.id] = v),
                    ),
            if (_showMissing && qs.any((q) => !_answers.containsKey(q.id)))
              Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t('checkin.answerAll'), style: TextStyle(color: Theme.of(context).colorScheme.error))),
            if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 8)],
            FilledButton(
              onPressed: _busy ? null : () => _submit(n),
              child: Text(_busy ? t('common.saving') : _kind == 'daily' ? t('checkin.submitDaily') : t('checkin.submitWeekly')),
            ),
          ];
        },
      ),
    ]);
  }

  String _date(DateTime? d, String lang) => d == null ? '' : '${d.toLocal().day}/${d.toLocal().month}';
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Card(
        color: MpColors.sageLight,
        child: Padding(padding: const EdgeInsets.all(14), child: Text(text, style: const TextStyle(color: MpColors.sage, fontWeight: FontWeight.w600))),
      );
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.title, required this.child, this.tag, this.missing = false, this.safety = false});
  final String title;
  final String? tag;
  final Widget child;
  final bool missing, safety;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: safety ? MpColors.roseLight : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: missing ? Theme.of(context).colorScheme.error : Colors.transparent, width: 2),
      ),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Semantics(
          container: true,
          label: title,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (tag != null) Text(tag!.toUpperCase(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.4, color: safety ? MpColors.rose : Theme.of(context).colorScheme.primary)),
            if (tag != null) const SizedBox(height: 4),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            child,
          ]),
        ),
      ),
    );
  }
}

class _DailyItem extends StatelessWidget {
  const _DailyItem({required this.q, required this.t, required this.lang, required this.value, required this.usualSleep, required this.onChanged, required this.onDefault, required this.missing});
  final Question q;
  final Translate t;
  final String lang;
  final Object? value;
  final double usualSleep;
  final bool missing;
  final ValueChanged<Object> onChanged;
  final ValueChanged<Object> onDefault;

  @override
  Widget build(BuildContext context) {
    final title = (lang == 'bn' ? q.textBn : null) ?? q.text;
    final opts = q.options is Map ? Map<String, dynamic>.from(q.options as Map) : const <String, dynamic>{};
    final Widget input = switch (q.answerType.toJson()) {
      'slider' => _sleepSlider(opts),
      'faces' => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          // The five faces share the width (≤ 52 px each), so they fit a 320 px phone at any text size.
          for (var i = 0; i < 5; i++)
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 52, maxHeight: 52),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Semantics(
                    button: true,
                    selected: value == i + 1,
                    excludeSemantics: true, // read "Okay", not the emoji
                    label: (opts['labels'] is List && (opts['labels'] as List).length > i) ? '${(opts['labels'] as List)[i]}' : '${i + 1}',
                    child: InkResponse(
                      onTap: () => onChanged(i + 1),
                      radius: 30,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(shape: BoxShape.circle, color: value == i + 1 ? MpColors.sageLight : null, border: Border.all(color: value == i + 1 ? MpColors.sage : Colors.transparent, width: 2)),
                        child: Opacity(opacity: value == i + 1 ? 1 : 0.5, child: FittedBox(child: Text(_faces[i], style: const TextStyle(fontSize: 28)))),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      'yes_no' => _pills([('yes', true, t('checkin.yes')), ('no', false, t('checkin.no'))]),
      _ => _pills([('yes', 'yes', t('checkin.yes')), ('some', 'some', t('checkin.some')), ('no', 'no', t('checkin.no'))]),
    };
    return _QuestionCard(title: title, missing: missing, child: input);
  }

  Widget _sleepSlider(Map<String, dynamic> opts) {
    final min = (opts['min'] as num?)?.toDouble() ?? 0, max = (opts['max'] as num?)?.toDouble() ?? 12;
    final v = (value as num?)?.toDouble() ?? usualSleep.clamp(min, max);
    if (value == null) WidgetsBinding.instance.addPostFrameCallback((_) => onDefault(v));
    return Row(children: [
      Expanded(child: Slider(value: v, min: min, max: max, divisions: ((max - min) * 2).round(), label: t('checkin.hours', {'n': _h(v)}), onChanged: (x) => onChanged(x))),
      SizedBox(width: 56, child: Text(t('checkin.hours', {'n': _h(v)}), textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w700, color: MpColors.sage))),
    ]);
  }

  String _h(double v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

  Widget _pills(List<(String, Object, String)> choices) => Row(children: [
        for (final (key, v, label) in choices)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(key: Key('${q.key}-$key'), label: SizedBox(width: double.infinity, child: Text(label, textAlign: TextAlign.center)), selected: value == v, onSelected: (_) => onChanged(v), showCheckmark: false),
            ),
          ),
      ]);
}

class _WeeklyItem extends StatelessWidget {
  const _WeeklyItem({required this.q, required this.t, required this.lang, required this.value, required this.onChanged, required this.missing});
  final Question q;
  final Translate t;
  final String lang;
  final int? value;
  final bool missing;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final tag = _weeklyTag[q.key] ?? 'mood';
    final safety = q.isSafetyItem || tag == 'safety';
    return _QuestionCard(
      title: (lang == 'bn' ? q.textBn : null) ?? q.text,
      tag: t('checkin.tags.$tag'),
      safety: safety,
      missing: missing,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (safety) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(t('checkin.safetyNote'), style: Theme.of(context).textTheme.bodySmall)),
        Row(children: [
          for (var n = 0; n <= 3; n++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  key: Key('${q.key}-$n'),
                  label: SizedBox(width: double.infinity, child: Text('$n', textAlign: TextAlign.center)),
                  selected: value == n,
                  showCheckmark: false,
                  selectedColor: safety ? MpColors.roseLight : null,
                  side: BorderSide(color: safety ? MpColors.rose.withValues(alpha: value == n ? 1 : 0.35) : (value == n ? MpColors.sage : Colors.black12), width: value == n ? 2 : 1),
                  onSelected: (_) => onChanged(n),
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}
