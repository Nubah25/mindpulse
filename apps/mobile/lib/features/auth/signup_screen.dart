import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

final _phone = RegExp(r'^\+?[0-9 ()-]{6,20}$');
final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
const _maxUpload = 5 * 1024 * 1024;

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
  final List<PlatformFile> _files = [];
  SignupRequestOccupationEnum? _occupation;
  TimeOfDay? _bedtime, _wakeTime;
  bool _accept = false, _busy = false;
  String? _error, _sleepError, _disclaimerError, _fileError;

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

  String _hhmm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pickTime(bool bed) async {
    final picked = await showTimePicker(context: context, initialTime: (bed ? _bedtime : _wakeTime) ?? TimeOfDay(hour: bed ? 23 : 7, minute: 0));
    if (picked != null) setState(() => bed ? _bedtime = picked : _wakeTime = picked);
  }

  Future<void> _pickFiles() async {
    final res = await FilePicker.pickFiles(allowMultiple: true, withData: true, type: FileType.custom, allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'heic', 'pdf']);
    if (res == null) return;
    final t = ref.read(tProvider);
    setState(() {
      _fileError = res.files.any((f) => f.size > _maxUpload) ? t('onboarding.uploadTooBig') : null;
      _files.addAll(res.files.where((f) => f.size <= _maxUpload && f.bytes != null));
    });
  }

  String _mime(String name) {
    final ext = name.split('.').last.toLowerCase();
    return switch (ext) { 'pdf' => 'application/pdf', 'png' => 'image/png', 'webp' => 'image/webp', 'heic' => 'image/heic', _ => 'image/jpeg' };
  }

  Future<void> _submit() async {
    final t = ref.read(tProvider);
    final formOk = _form.currentState!.validate();
    setState(() {
      _sleepError = (_bedtime == null) != (_wakeTime == null) ? 'Add both bedtime and wake-up time, or neither' : null;
      _disclaimerError = _accept ? null : 'Please read and accept this to continue';
      _error = null;
    });
    if (!formOk || _sleepError != null || _disclaimerError != null) return;
    setState(() => _busy = true);
    try {
      await ref.read(sessionProvider.notifier).signUp(SignupRequest(
            email: _emailCtl.text.trim(),
            password: _password.text,
            fullName: _fullName.text.trim(),
            age: int.parse(_age.text.trim()),
            occupation: _occupation,
            bedtime: _bedtime == null ? null : _hhmm(_bedtime!),
            wakeTime: _wakeTime == null ? null : _hhmm(_wakeTime!),
            emergencyContacts: [
              for (final c in _contacts) EmergencyContactInput(name: c.name.text.trim(), relation: c.relation.text.trim(), phone: c.phone.text.trim()),
            ],
            medications: _meds.map((m) => m.text.trim()).where((m) => m.isNotEmpty).toList(),
            acceptedDisclaimer: true,
            language: ref.read(localeProvider) == 'bn' ? SignupRequestLanguageEnum.bn : SignupRequestLanguageEnum.en,
          ));
      // Prescriptions go up with the new session; any that fail can be added again later.
      final api = ref.read(apiProvider);
      for (final f in _files) {
        try {
          await api.uploadPrescription(f.name, f.bytes!, _mime(f.name));
        } catch (_) {}
      }
      // The router moves on to the short screening once the session updates.
    } catch (e) {
      setState(() => _error = friendlyError(e, t('common.error')));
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
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const CircleAvatar(radius: 30, backgroundColor: MpColors.sage, child: Icon(Icons.spa_outlined, color: Colors.white, size: 30)),
                  const SizedBox(height: 12),
                  Text(t('app.name'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: MpColors.sage, fontWeight: FontWeight.w600)),
                  Text(t('app.tagline'), textAlign: TextAlign.center),
                  const SizedBox(height: 28),
                  Text(t('auth.signUp'), style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 16),

                  TextFormField(controller: _fullName, decoration: InputDecoration(labelText: t('signup.fullName')), autofillHints: const [AutofillHints.name], textInputAction: TextInputAction.next,
                      validator: (v) => required(v, 'Add your full name')),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _age,
                    decoration: InputDecoration(labelText: t('signup.age')),
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null) return 'Enter your age as a whole number';
                      if (n <= 0) return 'Age must be a positive number';
                      if (n < 13) return 'You must be at least 13';
                      if (n > 120) return 'Enter a real age';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(controller: _emailCtl, decoration: InputDecoration(labelText: t('auth.email')), keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email], textInputAction: TextInputAction.next,
                      validator: (v) => _email.hasMatch((v ?? '').trim()) ? null : 'Enter a valid email address'),
                  const SizedBox(height: 14),
                  TextFormField(controller: _password, obscureText: true, decoration: InputDecoration(labelText: t('auth.password'), helperText: t('auth.passwordHint')), autofillHints: const [AutofillHints.newPassword],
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
                          TextFormField(controller: _contacts[i].name, decoration: InputDecoration(labelText: t('onboarding.contactName')), validator: (v) => required(v, 'Add a name')),
                          const SizedBox(height: 10),
                          TextFormField(controller: _contacts[i].relation, decoration: InputDecoration(labelText: t('signup.relationship'), hintText: t('signup.relationshipPlaceholder')), validator: (v) => required(v, 'Add the relationship')),
                          const SizedBox(height: 10),
                          TextFormField(controller: _contacts[i].phone, decoration: InputDecoration(labelText: t('onboarding.contactPhone')), keyboardType: TextInputType.phone,
                              validator: (v) => _phone.hasMatch((v ?? '').trim()) ? null : 'Enter a valid phone number'),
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
                  optional(t('signup.sleep')),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: OutlinedButton(onPressed: () => _pickTime(true), child: Text('${t('signup.bedtime')}: ${_bedtime?.format(context) ?? '—'}'))),
                    const SizedBox(width: 10),
                    Expanded(child: OutlinedButton(onPressed: () => _pickTime(false), child: Text('${t('signup.wakeTime')}: ${_wakeTime?.format(context) ?? '—'}'))),
                  ]),
                  if (_sleepError != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_sleepError!, style: TextStyle(color: Theme.of(context).colorScheme.error))),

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
                  for (var i = 0; i < _files.length; i++)
                    ListTile(
                      leading: const Icon(Icons.description_outlined),
                      title: Text(_files[i].name, overflow: TextOverflow.ellipsis),
                      trailing: IconButton(tooltip: t('onboarding.removeFile'), onPressed: () => setState(() => _files.removeAt(i)), icon: const Icon(Icons.close)),
                    ),
                  OutlinedButton.icon(onPressed: _pickFiles, icon: const Icon(Icons.upload_file), label: Text(t('signup.addPrescription'))),
                  if (_fileError != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_fileError!, style: TextStyle(color: Theme.of(context).colorScheme.error))),

                  const SizedBox(height: 24),
                  const Disclaimer(),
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
