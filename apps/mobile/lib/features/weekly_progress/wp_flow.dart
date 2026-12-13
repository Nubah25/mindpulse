import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';

import '../../core/i18n.dart';
import '../../core/realtime.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'wp_api.dart';
import 'wp_logic.dart';
import 'wp_progress.dart';

/// The Weekly Progress questions: an intro line, then one question per screen (progress dots, Back,
/// big tap targets, no timer), the optional sleep detail, and the safety follow-up only when it applies.
/// Scoring happens on the server. Closing is always allowed.
class WpFlowScreen extends ConsumerStatefulWidget {
  const WpFlowScreen({super.key});
  @override
  ConsumerState<WpFlowScreen> createState() => _WpFlowScreenState();
}

class _WpFlowScreenState extends ConsumerState<WpFlowScreen> {
  int step = 0; // 0 = intro, 1..5 = questions, 6 = safety follow-up
  final answers = <String, int>{};
  String? sleepDetail;
  bool busy = false;
  String? error;
  String? message; // offline / already done
  WpResult? result;
  final _taps = TapBurst();

  void _back() => setState(() => step = step == 6 ? 5 : step - 1);

  Future<void> _answer(WpQuestions qs, int index, int value) async {
    if (!_taps.accept(step)) return; // the tail of a double tap on the previous question
    final q = qs.questions[index];
    setState(() => answers[q.key] = value);
    // The sleep detail is offered (optional) on the same screen when sleep was a problem.
    if (q.key == 'wp_sleep' && qs.sleepDetail != null && ruleApplies(qs.sleepDetail!.showWhen, answers)) return;
    if (q.key == 'wp_sleep') sleepDetail = null;
    final from = step;
    await Future<void>.delayed(const Duration(milliseconds: 180)); // let the tap register visibly
    if (mounted && step == from) _advance(qs); // a second tap on the same question must not advance twice
  }

  void _advance(WpQuestions qs) {
    if (step < qs.questions.length) return setState(() => step++);
    if (ruleApplies(qs.safety.showWhen, answers)) return setState(() => step = 6);
    _submit(qs, null);
  }

  Future<void> _submit(WpQuestions qs, String? safety) async {
    final t = ref.read(tProvider);
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final r = await ref.read(wpRepoProvider).submit(WpSubmission(
            setId: qs.setId, answers: Map.of(answers), sleepDetail: sleepDetail, safety: safety, answeredAt: DateTime.now(),
          ));
      ref.invalidate(wpStatusProvider);
      ref.invalidate(wpHistoryProvider);
      ref.read(dataVersionProvider.notifier).state++;
      if (!mounted) return;
      setState(() => result = r);
      // §4: "Yes" opens Emergency Support at once. "I'd rather not say": gentle support, never forced.
      if (r.supportLevel == 'emergency' && r.supportEventId != null) {
        context.push('/support?event=${r.supportEventId}');
      } else if (safety == 'declined') {
        WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? showGentleSupport(context, ref, r.supportEventId) : null);
      }
    } on WpSavedOffline {
      if (mounted) setState(() => message = t('weeklyProgress.offline'));
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 409) {
        setState(() => message = t('weeklyProgress.already'));
      } else {
        setState(() => error = friendlyError(e, t('common.error')));
      }
    } catch (e) {
      if (mounted) setState(() => error = friendlyError(e, t('common.error')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final qs = ref.watch(wpQuestionsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(t('weeklyProgress.title')),
        leading: IconButton(icon: const Icon(Icons.close), tooltip: t('common.close'), onPressed: () => context.canPop() ? context.pop() : context.go('/weekly-progress')),
      ),
      body: SafeArea(
        child: qs.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Padding(padding: const EdgeInsets.all(20), child: ErrorBanner(friendlyError(e, t('common.error')))),
          data: (q) {
            if (result != null) return _result(t, result!);
            if (message != null) return _done(t, message!);
            if (step == 0) return _intro(t, q, lang);
            if (step == 6) return _safety(t, q, lang);
            return _question(t, q, lang, step - 1);
          },
        ),
      ),
    );
  }

  Widget _intro(Translate t, WpQuestions q, String lang) => ListView(padding: const EdgeInsets.all(24), children: [
        const Icon(Icons.event_available_outlined, size: 48, color: MpColors.sage),
        const SizedBox(height: 16),
        Text(q.intro[lang] ?? q.intro['en'] ?? t('weeklyProgress.intro'), style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        FilledButton(onPressed: () => setState(() => step = 1), child: Text(t('weeklyProgress.start'))),
      ]);

  Widget _dots(int index, int total, Translate t) => Semantics(
        label: t('weeklyProgress.progress', {'n': index + 1, 'total': total}),
        excludeSemantics: true,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < total; i++)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == index ? 22 : 10, height: 10,
              decoration: BoxDecoration(color: i <= index ? MpColors.sage : MpColors.sageLight, borderRadius: BorderRadius.circular(5)),
            ),
          const SizedBox(width: 8),
          Text(t('weeklyProgress.progressShort', {'n': index + 1, 'total': total})),
        ]),
      );

  Widget _question(Translate t, WpQuestions qs, String lang, int index) {
    final q = qs.questions[index];
    final selected = answers[q.key];
    final showDetail = q.key == 'wp_sleep' && qs.sleepDetail != null && selected != null && ruleApplies(qs.sleepDetail!.showWhen, answers);
    return ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
      _dots(index, qs.questions.length, t),
      const SizedBox(height: 20),
      Text(q.label(lang), style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 16),
      for (final o in q.options)
        ChoiceTile(label: o.text(lang), selected: selected == o.value, onTap: () => _answer(qs, index, (o.value as num).toInt())),
      if (showDetail) ...[
        const SizedBox(height: 8),
        Text(qs.sleepDetail!.label(lang), style: const TextStyle(fontWeight: FontWeight.w600)),
        Text(t('weeklyProgress.sleepDetailHint'), style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final o in qs.sleepDetail!.options)
            ChoiceChip(
              label: Text(o.text(lang)),
              selected: sleepDetail == o.value,
              onSelected: (on) => setState(() => sleepDetail = on ? o.value as String : null),
            ),
        ]),
        const SizedBox(height: 16),
        FilledButton(onPressed: () => _advance(qs), child: Text(t('weeklyProgress.nextQuestion'))),
      ],
      const SizedBox(height: 8),
      if (index > 0 || step > 1) TextButton.icon(onPressed: _back, icon: const Icon(Icons.arrow_back), label: Text(t('weeklyProgress.back'))),
      if (busy) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
      if (error != null) ErrorBanner(error!),
    ]);
  }

  Widget _safety(Translate t, WpQuestions qs, String lang) => ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
        Text(t('weeklyProgress.safetyLead')),
        const SizedBox(height: 16),
        Text(qs.safety.label(lang), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        for (final o in qs.safety.options)
          ChoiceTile(label: o.text(lang), selected: false, onTap: busy ? () {} : () => _taps.accept(6) ? _submit(qs, o.value as String) : null),
        TextButton.icon(onPressed: busy ? null : _back, icon: const Icon(Icons.arrow_back), label: Text(t('weeklyProgress.back'))),
        if (busy) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        if (error != null) ErrorBanner(error!),
      ]);

  Widget _result(Translate t, WpResult r) => ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
        WpWeekView(record: r.record, previous: r.previous, hadEarlierWeek: r.record.trend != 'first_week', nextStep: r.nextStep, phq9Early: r.phq9Early),
        const SizedBox(height: 8),
        FilledButton(onPressed: () => context.go('/weekly-progress'), child: Text(t('common.close'))),
      ]);

  Widget _done(Translate t, String text) => ListView(padding: const EdgeInsets.all(24), children: [
        Text(text, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        FilledButton(onPressed: () => context.go('/weekly-progress'), child: Text(t('common.close'))),
      ]);
}

/// "I'd rather not say": helplines and the Safe Box, offered gently — nothing is forced.
Future<void> showGentleSupport(BuildContext context, WidgetRef ref, String? eventId) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final t = ref.read(tProvider);
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(t('weeklyProgress.gentle.title'), style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(t('weeklyProgress.gentle.body')),
            const SizedBox(height: 16),
            FilledButton(onPressed: () {
              Navigator.pop(ctx);
              context.push(eventId == null ? '/support' : '/support?event=$eventId');
            }, child: Text(t('weeklyProgress.gentle.helplines'))),
            OutlinedButton(onPressed: () {
              Navigator.pop(ctx);
              context.go('/safebox');
            }, child: Text(t('weeklyProgress.gentle.safebox'))),
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('weeklyProgress.gentle.close'))),
          ]),
        );
      },
    );
