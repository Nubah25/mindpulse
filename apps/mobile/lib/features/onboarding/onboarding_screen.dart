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
final gamesProvider = FutureProvider.autoDispose<List<Game>>((ref) async => (await ref.read(apiProvider).games.listGames()) ?? []);

const _goals = ['stress', 'low_mood', 'sleep', 'worry'];

/// Sign-up in 3 sections + consent (spec §7.1), submitted in one request.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _aboutForm = GlobalKey<FormState>();
  final _personalForm = GlobalKey<FormState>();
  int _step = 0;

  // About you
  final _age = TextEditingController();
  double _sleep = 7;
  String _occupation = 'student';
  final _supportPerson = TextEditingController();
  String _diagnosis = 'prefer_not';
  final _allergies = TextEditingController();
  final _medicines = TextEditingController();

  // Baseline
  final Map<String, int> _answers = {};

  // Make it yours
  final Set<String> _helpGoals = {};
  final Set<String> _games = {};
  TimeOfDay _reminder = const TimeOfDay(hour: 21, minute: 0);
  final _contactName = TextEditingController();
  final _contactPhone = TextEditingController();
  final _contactRelation = TextEditingController();

  // Consent
  bool _keepVoice = false, _shareCounselor = false, _analytics = false, _acceptDisclaimer = false;

  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_age, _supportPerson, _allergies, _medicines, _contactName, _contactPhone, _contactRelation]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _splitList(String s) => s.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  String _hhmm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  void _next(QuestionSet set) {
    if (_step == 0 && !_aboutForm.currentState!.validate()) return;
    if (_step == 1 && set.questions.any((q) => !_answers.containsKey(q.id))) return;
    if (_step == 2 && !_personalForm.currentState!.validate()) return;
    setState(() => _step++);
  }

  Future<void> _submit(QuestionSet set) async {
    final t = ref.read(tProvider);
    if (!_acceptDisclaimer) {
      setState(() => _error = t('onboarding.acceptDisclaimer'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final req = OnboardingRequest(
        source_: OnboardingRequestSource_Enum.fromJson('mobile')!,
        about: OnboardingRequestAbout(
          age: int.parse(_age.text.trim()),
          occupation: OnboardingRequestAboutOccupationEnum.fromJson(_occupation)!,
          usualSleepHours: _sleep,
          supportPersonNote: _supportPerson.text.trim().isEmpty ? null : _supportPerson.text.trim(),
          priorDiagnosis: OnboardingRequestAboutPriorDiagnosisEnum.fromJson(_diagnosis)!,
          allergies: _splitList(_allergies.text),
          currentMedicines: _splitList(_medicines.text).map((n) => OnboardingRequestAboutCurrentMedicinesInner(name: n)).toList(),
        ),
        baseline: OnboardingRequestBaseline(
          setId: set.id,
          answers: set.questions.map((q) => OnboardingRequestBaselineAnswersInner(questionId: q.id, value: _answers[q.id]!)).toList(),
        ),
        personalize: OnboardingRequestPersonalize(
          helpGoals: _helpGoals.map((g) => OnboardingRequestPersonalizeHelpGoalsEnum.fromJson(g)!).toList(),
          preferredGames: _games.toList(),
          reminderTime: _hhmm(_reminder),
          timezone: 'Asia/Dhaka',
          language: OnboardingRequestPersonalizeLanguageEnum.fromJson(ref.read(localeProvider)),
          emergencyContact: OnboardingRequestPersonalizeEmergencyContact(
            name: _contactName.text.trim(),
            phone: _contactPhone.text.trim(),
            relation: _contactRelation.text.trim().isEmpty ? null : _contactRelation.text.trim(),
          ),
        ),
        consent: OnboardingRequestConsent(
          acceptedDisclaimer: true,
          storeVoiceAudio: _keepVoice,
          shareWithCounselor: _shareCounselor,
          analyticsOptIn: _analytics,
        ),
      );
      final res = (await ref.read(apiProvider).profile.submitOnboarding(req))!;
      if (!mounted) return;
      // Safety rule §7.1: severe baseline or PHQ-9 item 9 > 0 → Emergency Support before home.
      // Update the session and navigate in the same frame so the router can't send us to Today first.
      final ev = res.supportEvent;
      final target = ev != null && ev.level.toJson() == 'emergency' ? '/support?event=${ev.id}' : '/today';
      ref.read(sessionProvider.notifier).setMe(res.me);
      context.go(target);
    } catch (e) {
      setState(() => _error = friendlyError(e, t('common.error')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final setAsync = ref.watch(baselineSetProvider);
    final steps = ['about', 'baseline', 'personal', 'consent'];
    return Scaffold(
      appBar: AppBar(title: Text(t('onboarding.title'))),
      body: setAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Padding(padding: const EdgeInsets.all(24), child: ErrorBanner(friendlyError(e, t('common.error')))),
        data: (set) => Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Semantics(
              label: '${t('onboarding.steps.${steps[_step]}')}, ${_step + 1} / 4',
              child: Row(children: [
                for (var i = 0; i < 4; i++)
                  Expanded(child: Container(height: 6, margin: const EdgeInsets.symmetric(horizontal: 3), decoration: BoxDecoration(borderRadius: BorderRadius.circular(3), color: i <= _step ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outlineVariant))),
              ]),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(t('onboarding.steps.${steps[_step]}'), style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                if (_step == 0) _about(t),
                if (_step == 1) BaselineStep(set: set, answers: _answers, lang: ref.watch(localeProvider), t: t, onChanged: () => setState(() {})),
                if (_step == 2) _personal(t),
                if (_step == 3) _consent(t),
                if (_error != null) ...[const SizedBox(height: 12), ErrorBanner(_error!)],
              ]),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Row(children: [
                if (_step > 0) Expanded(child: OutlinedButton(onPressed: () => setState(() => _step--), child: Text(t('common.back')))),
                if (_step > 0) const SizedBox(width: 12),
                Expanded(
                  child: _step < 3
                      ? FilledButton(
                          onPressed: _step == 1 && set.questions.any((q) => !_answers.containsKey(q.id)) ? null : () => _next(set),
                          child: Text(t('common.next')))
                      : FilledButton(onPressed: _busy ? null : () => _submit(set), child: Text(_busy ? t('common.saving') : t('onboarding.finish'))),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _about(Translate t) => Form(
        key: _aboutForm,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextFormField(
            controller: _age,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: t('onboarding.age')),
            validator: (v) {
              final n = int.tryParse(v ?? '');
              return n == null || n < 13 || n > 120 ? 'You must be at least 13' : null;
            },
          ),
          const SizedBox(height: 20),
          Text(t('onboarding.occupation')),
          const SizedBox(height: 8),
          for (final o in const ['student', 'work', 'other'])
            ChoiceTile(label: t('onboarding.occupations.$o'), selected: _occupation == o, onTap: () => setState(() => _occupation = o)),
          const SizedBox(height: 12),
          Text('${t('onboarding.sleep')}: ${_sleep.toStringAsFixed(1)} ${t('onboarding.hours')}'),
          Slider(value: _sleep, min: 0, max: 14, divisions: 28, label: _sleep.toStringAsFixed(1), onChanged: (v) => setState(() => _sleep = v)),
          TextFormField(controller: _supportPerson, decoration: InputDecoration(labelText: '${t('onboarding.supportPerson')} (${t('common.optional')})')),
          const SizedBox(height: 20),
          Text(t('onboarding.priorDiagnosis')),
          const SizedBox(height: 8),
          for (final o in const ['yes', 'no', 'prefer_not'])
            ChoiceTile(label: t('onboarding.diagnosis.$o'), selected: _diagnosis == o, onTap: () => setState(() => _diagnosis = o)),
          const SizedBox(height: 12),
          TextFormField(controller: _allergies, decoration: InputDecoration(labelText: t('onboarding.allergies'), hintText: t('onboarding.allergyPlaceholder'), helperText: 'Separate with commas')),
          const SizedBox(height: 14),
          TextFormField(controller: _medicines, decoration: InputDecoration(labelText: t('onboarding.medicines'), hintText: t('onboarding.medicinePlaceholder'), helperText: 'Separate with commas')),
        ]),
      );

  Widget _personal(Translate t) {
    final lang = ref.watch(localeProvider);
    final games = ref.watch(gamesProvider).valueOrNull ?? const <Game>[];
    return Form(
      key: _personalForm,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t('onboarding.goals')),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final g in _goals)
            FilterChip(
              label: Text(t('onboarding.goalOptions.$g')),
              selected: _helpGoals.contains(g),
              onSelected: (s) => setState(() => s ? _helpGoals.add(g) : _helpGoals.remove(g)),
            ),
        ]),
        const SizedBox(height: 20),
        Text(t('onboarding.games')),
        const SizedBox(height: 8),
        for (final g in games)
          ChoiceTile(
            radio: false,
            label: (lang == 'bn' ? g.titleBn : null) ?? g.title,
            selected: _games.contains(g.id),
            onTap: () => setState(() => _games.contains(g.id) ? _games.remove(g.id) : _games.add(g.id)),
          ),
        const SizedBox(height: 12),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(t('onboarding.reminder')),
          trailing: OutlinedButton(
            onPressed: () async {
              final picked = await showTimePicker(context: context, initialTime: _reminder);
              if (picked != null) setState(() => _reminder = picked);
            },
            child: Text(_reminder.format(context)),
          ),
        ),
        const SizedBox(height: 12),
        Text(t('onboarding.contact'), style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        TextFormField(controller: _contactName, decoration: InputDecoration(labelText: t('onboarding.contactName')), validator: (v) => (v ?? '').trim().isEmpty ? 'Add a name' : null),
        const SizedBox(height: 12),
        TextFormField(
          controller: _contactPhone,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(labelText: t('onboarding.contactPhone')),
          validator: (v) => RegExp(r'^\+?[0-9 ()-]{6,20}$').hasMatch((v ?? '').trim()) ? null : 'Enter a valid phone number',
        ),
        const SizedBox(height: 12),
        TextFormField(controller: _contactRelation, decoration: InputDecoration(labelText: t('onboarding.contactRelation'))),
      ]),
    );
  }

  Widget _consent(Translate t) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t('onboarding.consentIntro')),
        SwitchListTile(contentPadding: EdgeInsets.zero, value: _keepVoice, onChanged: (v) => setState(() => _keepVoice = v), title: Text(t('onboarding.consentVoice'))),
        SwitchListTile(contentPadding: EdgeInsets.zero, value: _shareCounselor, onChanged: (v) => setState(() => _shareCounselor = v), title: Text(t('onboarding.consentCounselor'))),
        SwitchListTile(contentPadding: EdgeInsets.zero, value: _analytics, onChanged: (v) => setState(() => _analytics = v), title: Text(t('onboarding.consentAnalytics'))),
        const SizedBox(height: 12),
        const Disclaimer(),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _acceptDisclaimer,
          onChanged: (v) => setState(() => _acceptDisclaimer = v ?? false),
          title: Text(t('onboarding.acceptDisclaimer'), style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ]);
}

/// PHQ-9 + GAD-7, one question at a time; tapping an answer moves on.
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
      Text(widget.t('onboarding.baselineIntro')),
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
        TextButton(onPressed: _i == 0 ? null : () => setState(() => _i--), child: const Icon(Icons.chevron_left, semanticLabel: 'Previous question')),
        TextButton(
          onPressed: _i < qs.length - 1 && widget.answers.containsKey(q.id) ? () => setState(() => _i++) : null,
          child: const Icon(Icons.chevron_right, semanticLabel: 'Next question'),
        ),
      ]),
    ]);
  }
}
