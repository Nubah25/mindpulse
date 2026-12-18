import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/widgets.dart';

final baselineSetProvider = FutureProvider.autoDispose<QuestionSet>(
  (ref) async => (await ref.read(apiProvider).checkins.getActiveQuestionSet('baseline'))!,
);

/// Step 2 of sign-up: the short screening (PHQ-4 + the PHQ-9 self-harm item). The profile was
/// created with the account; a self-harm answer or severe score opens Emergency Support first.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final Map<String, int> _answers = {};
  bool _busy = false;
  String? _error;

  Future<void> _submit(QuestionSet set) async {
    final t = ref.read(tProvider);
    if (set.questions.any((q) => !_answers.containsKey(q.id))) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final req = OnboardingRequest(
        source_: OnboardingRequestSource_Enum.fromJson('mobile')!,
        baseline: OnboardingRequestBaseline(
          setId: set.id,
          answers: set.questions.map((q) => OnboardingRequestBaselineAnswersInner(questionId: q.id, value: _answers[q.id]!)).toList(),
        ),
      );
      final res = (await ref.read(apiProvider).profile.submitOnboarding(req))!;
      if (!mounted) return;
      // Safety rule §7.1: severe score or self-harm answer > 0 → Emergency Support before home.
      // Update the session and navigate in the same frame so the router can't send us to Today first.
      final ev = res.supportEvent;
      final target = ev != null && ev.level.toJson() == 'emergency' ? '/support?event=${ev.id}' : '/today';
      ref.read(sessionProvider.notifier).setMe(res.me);
      context.go(target);
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e, t));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final set = ref.watch(baselineSetProvider);
    return Scaffold(
      body: SafeArea(
        child: set.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Padding(padding: const EdgeInsets.all(20), child: ErrorBanner(friendlyError(e, t), onRetry: () => ref.invalidate(baselineSetProvider)))),
          data: (qs) {
            final done = qs.questions.every((q) => _answers.containsKey(q.id));
            return ListView(padding: const EdgeInsets.all(20), children: [
              Text(t('screening.step'), style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 4),
              Text(t('screening.title'), style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(t('screening.subtitle')),
              const SizedBox(height: 20),
              BaselineStep(set: qs, answers: _answers, lang: lang, t: t, onChanged: () => setState(() {})),
              const SizedBox(height: 16),
              if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 12)],
              FilledButton(onPressed: done && !_busy ? () => _submit(qs) : null, child: Text(t('onboarding.finish'))),
            ]);
          },
        ),
      ),
    );
  }
}

/// One question at a time; answering moves to the next.
class BaselineStep extends StatefulWidget {
  const BaselineStep({super.key, required this.set, required this.answers, required this.lang, required this.t, required this.onChanged});
  final QuestionSet set;
  final Map<String, int> answers;
  final String lang;
  final Translate t;
  final VoidCallback onChanged;

  @override
  State<BaselineStep> createState() => _BaselineStepState();
}

class _BaselineStepState extends State<BaselineStep> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final qs = widget.set.questions;
    final q = qs[_i];
    final options = (q.options as List? ?? const []).cast<Map>();
    final bn = widget.lang == 'bn';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(widget.t('onboarding.baselinePrompt')),
      const SizedBox(height: 12),
      Semantics(liveRegion: true, child: Text(widget.t('onboarding.baselineProgress', {'n': _i + 1, 'total': qs.length}), style: Theme.of(context).textTheme.bodySmall)),
      const SizedBox(height: 12),
      Text((bn ? q.textBn : null) ?? q.text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 20, height: 1.35)),
      const SizedBox(height: 16),
      for (final o in options)
        ChoiceTile(
          label: ((bn ? o['labelBn'] : null) ?? o['label']) as String,
          selected: widget.answers[q.id] == o['value'],
          onTap: () {
            widget.answers[q.id] = o['value'] as int;
            widget.onChanged();
            if (_i < qs.length - 1) setState(() => _i++);
          },
        ),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        TextButton(onPressed: _i == 0 ? null : () => setState(() => _i--), child: Icon(Icons.chevron_left, semanticLabel: widget.t('onboarding.previousQuestion'))),
        TextButton(
          onPressed: _i < qs.length - 1 && widget.answers.containsKey(q.id) ? () => setState(() => _i++) : null,
          child: Icon(Icons.chevron_right, semanticLabel: widget.t('onboarding.nextQuestion')),
        ),
      ]),
    ]);
  }
}
