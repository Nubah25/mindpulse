import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';

import '../../core/i18n.dart';
import '../../core/brand.dart';
import '../../core/session.dart';
import '../medicine/rx/scan_screen.dart' show scanAfterSignupKey;
import '../weekly_progress/wp_api.dart';
import '../weekly_progress/wp_widgets.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

final _phone = RegExp(r'^\+?[0-9 ()-]{6,20}$');
final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

class _Contact {
  final name = TextEditingController();
  final relation = TextEditingController();
  final phone = TextEditingController();
  void dispose() => [name, relation, phone].forEach((c) => c.dispose());
}

/// The whole sign-up on one screen: required details, optional details, one "Create Account".
class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _form = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _age = TextEditingController();
  final _emailCtl = TextEditingController();
  final _password = TextEditingController();
  final List<_Contact> _contacts = [_Contact()];
  final List<TextEditingController> _meds = [];
  bool _scanAfter = false;
  SignupRequestOccupationEnum? _occupation;
  // Weekly Progress reminder (default Sunday 20:00); bedtime / wake time are no longer asked.
  int _reminderDay = 0;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 20, minute: 0);
  bool _accept = false, _busy = false;
  String? _error, _disclaimerError;

  @override
  void dispose() {
    for (final c in [_fullName, _age, _emailCtl, _password, ..._meds]) {
      c.dispose();
    }
    for (final c in _contacts) {
      c.dispose();
    }
    super.dispose();
  }


  var _live = AutovalidateMode.disabled; // after the first try, a message goes away as soon as its field is right

  Future<void> _submit() async {
    final t = ref.read(tProvider);
    final formOk = _form.currentState!.validate();
    setState(() {
      _live = AutovalidateMode.onUserInteraction;
      _disclaimerError = _accept ? null : t('signup.errors.accept');
      _error = null;
    });
    if (!formOk || _disclaimerError != null) return;
    setState(() => _busy = true);
    // The short screening replaces this screen as soon as the account exists; what still has to be sent needs these.
    final reminder = ref.read(wpRepoProvider);
    final prefs = ref.read(prefsProvider);
    final scanAfter = _scanAfter;
    try {
      await ref.read(sessionProvider.notifier).signUp(SignupRequest(
            email: _emailCtl.text.trim(),
            password: _password.text,
            fullName: _fullName.text.trim(),
            age: int.parse(_age.text.trim()),
            occupation: _occupation,
            emergencyContacts: [
              for (final c in _contacts) EmergencyContactInput(name: c.name.text.trim(), relation: c.relation.text.trim(), phone: c.phone.text.trim()),
            ],
            medications: _meds.map((m) => m.text.trim()).where((m) => m.isNotEmpty).toList(),
            acceptedDisclaimer: true,
            language: ref.read(localeProvider) == 'bn' ? SignupRequestLanguageEnum.bn : SignupRequestLanguageEnum.en,
          ));
      // The Weekly Progress reminder they picked (can be changed later in Settings).
      try {
        await reminder.saveReminder(day: _reminderDay, time: hhmm(_reminderTime));
      } catch (e) {
        debugPrint('MindPulse: the reminder time was not saved at sign-up (${e.runtimeType})');
      }
      // "Scan my prescription after signing up": Today opens the scan once setup is done (it asks for consent first).
      if (scanAfter) await prefs.setBool(scanAfterSignupKey, true);
      // The router moves on to the short screening once the session updates.
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e, t));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final title = Theme.of(context).textTheme.titleMedium;
    String? required(String? v, String msg) => (v ?? '').trim().isEmpty ? msg : null;
    Widget optional(String label) => Text('$label (${t('common.optional')})', style: title);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _form,
                autovalidateMode: _live,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Center(child: MindPulseLogo(size: 64)),
                  const SizedBox(height: 12),
                  Text(t('app.name'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: MpColors.sage, fontWeight: FontWeight.w600)),
                  Text(t('app.tagline'), textAlign: TextAlign.center),
                  const SizedBox(height: 28),
                  Text(t('auth.signUp'), style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 16),

                  TextFormField(controller: _fullName, decoration: InputDecoration(labelText: t('signup.fullName')), autofillHints: const [AutofillHints.name], textInputAction: TextInputAction.next,
                      validator: (v) => required(v, t('signup.errors.fullName'))),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _age,
                    decoration: InputDecoration(labelText: t('signup.age')),
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null) return t('signup.errors.ageNumber');
                      if (n <= 0) return t('signup.errors.agePositive');
                      if (n < 13) return t('signup.errors.ageMin');
                      if (n > 120) return t('signup.errors.ageMax');
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(controller: _emailCtl, decoration: InputDecoration(labelText: t('auth.email')), keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email], textInputAction: TextInputAction.next,
                      validator: (v) => _email.hasMatch((v ?? '').trim()) ? null : t('signup.errors.email')),
                  const SizedBox(height: 14),
                  PasswordField(controller: _password, label: t('auth.password'), helperText: t('auth.passwordHint'), autofillHints: const [AutofillHints.newPassword],
                      validator: (v) => (v ?? '').length >= 8 ? null : t('auth.passwordHint')),

                  const SizedBox(height: 24),
                  Text(t('signup.contacts'), style: title),
                  Text(t('signup.contactsHint')),
                  const SizedBox(height: 8),
                  for (var i = 0; i < _contacts.length; i++)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(children: [
                          TextFormField(controller: _contacts[i].name, decoration: InputDecoration(labelText: t('onboarding.contactName')), validator: (v) => required(v, t('signup.errors.contactName'))),
                          const SizedBox(height: 10),
                          TextFormField(controller: _contacts[i].relation, decoration: InputDecoration(labelText: t('signup.relationship'), hintText: t('signup.relationshipPlaceholder')), validator: (v) => required(v, t('signup.errors.relationship'))),
                          const SizedBox(height: 10),
                          TextFormField(controller: _contacts[i].phone, decoration: InputDecoration(labelText: t('onboarding.contactPhone')), keyboardType: TextInputType.phone,
                              validator: (v) => _phone.hasMatch((v ?? '').trim()) ? null : t('signup.errors.phone')),
                          if (_contacts.length > 1)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () => setState(() => _contacts.removeAt(i).dispose()),
                                icon: const Icon(Icons.close),
                                label: Text(t('signup.removeContact', {'n': i + 1})),
                              ),
                            ),
                        ]),
                      ),
                    ),
                  if (_contacts.length < 5) OutlinedButton.icon(onPressed: () => setState(() => _contacts.add(_Contact())), icon: const Icon(Icons.add), label: Text(t('signup.addContact'))),

                  const SizedBox(height: 24),
                  optional(t('signup.profession')),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, children: [
                    for (final o in SignupRequestOccupationEnum.values)
                      ChoiceChip(
                        label: Text(t('onboarding.occupations.${o.toJson()}')),
                        selected: _occupation == o,
                        onSelected: (on) => setState(() => _occupation = on ? o : null),
                      ),
                  ]),

                  const SizedBox(height: 24),
                  Text(t('weeklyProgress.signupReminder'), style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  ReminderPicker(day: _reminderDay, time: _reminderTime, onDay: (v) => setState(() => _reminderDay = v), onTime: (v) => setState(() => _reminderTime = v)),

                  const SizedBox(height: 24),
                  optional(t('signup.medications')),
                  const SizedBox(height: 8),
                  for (var i = 0; i < _meds.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(children: [
                        Expanded(child: TextFormField(controller: _meds[i], decoration: InputDecoration(labelText: t('signup.medicationN', {'n': i + 1}), hintText: t('onboarding.medicinePlaceholder')))),
                        IconButton(tooltip: t('signup.removeMedication', {'n': i + 1}), onPressed: () => setState(() => _meds.removeAt(i).dispose()), icon: const Icon(Icons.close)),
                      ]),
                    ),
                  OutlinedButton.icon(onPressed: () => setState(() => _meds.add(TextEditingController())), icon: const Icon(Icons.add), label: Text(t('signup.addMedication'))),

                  const SizedBox(height: 24),
                  optional(t('signup.prescriptions')),
                  Text(t('signup.prescriptionsHint')),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _scanAfter,
                    title: Text(t('signup.scanAfter')),
                    onChanged: (v) => setState(() => _scanAfter = v ?? false),
                  ),

                  const SizedBox(height: 24),
                  const Disclaimer(),
                  const SizedBox(height: 8),
                  Text(t('settings.voiceBody'), style: Theme.of(context).textTheme.bodyMedium),
                  CheckboxListTile(
                    value: _accept,
                    onChanged: (v) => setState(() => _accept = v ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    title: Text(t('onboarding.acceptDisclaimer')),
                    subtitle: _disclaimerError == null ? null : Text(_disclaimerError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                  const SizedBox(height: 12),
                  if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 12)],
                  FilledButton(onPressed: _busy ? null : _submit, child: Text(t('signup.create'))),
                  TextButton(onPressed: () => context.go('/login'), child: Text('${t('auth.haveAccount')} ${t('auth.signIn')}')),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
