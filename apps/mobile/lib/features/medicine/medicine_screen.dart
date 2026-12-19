import 'package:file_picker/file_picker.dart';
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
import 'dose_answers.dart';
import 'dose_notifications.dart';

final todayDosesProvider = FutureProvider.autoDispose<MedicineToday>((ref) async {
  ref.watch(dataVersionProvider);
  return (await ref.read(apiProvider).medicine.getTodayDoses())!;
});
final adherenceProvider = FutureProvider.autoDispose<Adherence>((ref) async {
  ref.watch(dataVersionProvider);
  return (await ref.read(apiProvider).medicine.getAdherence())!;
});
final prescriptionsProvider = FutureProvider<List<Prescription>>((ref) async {
  ref.watch(dataVersionProvider);
  ref.watch(sessionProvider.select((s) => s.valueOrNull?.id)); // a different account never sees a cached list
  return (await ref.read(apiProvider).medicine.listPrescriptions()) ?? const [];
});
final suggestionsProvider = FutureProvider.autoDispose<List<MedicineSuggestion>>((ref) async => (await ref.read(apiProvider).medicine.listMedicineSuggestions()) ?? const []);
final uploadsProvider = FutureProvider.autoDispose<List<PrescriptionUpload>>((ref) async {
  ref.watch(dataVersionProvider);
  return (await ref.read(apiProvider).medicine.listPrescriptionUploads()) ?? const [];
});

/// How far ahead the phone schedules its own medicine notifications (the server allows up to 28 days).
const scheduleDaysAhead = 28;

/// Keeps the phone's own dose reminders in step with the person's medicines (and their edits on
/// the web, via realtime): each dose is scheduled from the server's dose list. A tap on Taken / Skipped in a
/// notification is logged as a mobile answer; "Stopped" on "Still taking …?" stops that medicine.
final doseReminderSyncProvider = FutureProvider<void>((ref) async {
  final me = ref.watch(sessionProvider).valueOrNull;
  if (me == null) return;
  final notifier = ref.read(doseNotifierProvider);
  final version = ref.read(dataVersionProvider.notifier);
  final container = ref.container; // the reminders outlive this run of the provider (the answer is for whoever is signed in)
  await notifier.init(
    (prescriptionId, time, status) async {
      final answers = container.read(doseAnswersProvider);
      if (answers == null) return;
      await answers.add(prescriptionId, time, status);
      if (await answers.send() > 0) version.state++;
    },
    onStop: (prescriptionId) async {
      try {
        await container.read(apiProvider).medicine.setPrescriptionStatus(
            prescriptionId, SetPrescriptionStatusRequest(status: SetPrescriptionStatusRequestStatusEnum.stopped));
        version.state++;
      } catch (e) {
        debugPrint('MindPulse: could not stop a medicine from its prompt (${isOffline(e) ? 'offline' : e.runtimeType})');
      }
      onNotificationRoute?.call('/medicine'); // the person sees what happened (or can stop it there)
    },
  );
  await ref.watch(prescriptionsProvider.future); // runs again whenever the medicines change
  final t = ref.watch(tProvider); // the words follow the app's language
  final MedicineSchedule? schedule;
  try {
    schedule = await ref.read(apiProvider).medicine.getMedicineSchedule(days: scheduleDaysAhead);
  } catch (e) {
    return; // offline: what is already scheduled stays
  }
  if (schedule != null) await notifier.sync(schedule, DoseLabels.from(t));
});

/// Medicines (spec §7.6) on the phone, matching the web: today's doses with Taken / Skip, this
/// week's adherence, the person's own medicines and reminder times, prescription uploads for a
/// pharmacist, and reviewed non-prescription suggestions. MindPulse never sets or changes a dose.
class MedicineScreen extends ConsumerStatefulWidget {
  const MedicineScreen({super.key});

  @override
  ConsumerState<MedicineScreen> createState() => _MedicineScreenState();
}

class _MedicineScreenState extends ConsumerState<MedicineScreen> {
  String? _error;
  bool _uploading = false;

  Future<void> _guard(Future<void> Function() f) async {
    setState(() => _error = null);
    try {
      await f();
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e, ref.read(tProvider)));
    }
  }

  Future<void> _answer(Dose d, String status) => _guard(() async {
        final next = d.status.toJson() == status ? 'pending' : status; // tap again to undo
        await ref.read(apiProvider).medicine.respondReminder(d.id, RespondReminderRequest(status: RespondReminderRequestStatusEnum.fromJson(next)!, source_: RespondReminderRequestSource_Enum.mobile));
        ref.invalidate(todayDosesProvider);
        ref.invalidate(adherenceProvider);
      });

  Future<void> _upload() async {
    if (_uploading) return;
    setState(() => _uploading = true);
    await _guard(() async {
      final picked = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'], withData: true);
      final f = picked?.files.firstOrNull;
      if (f == null || f.bytes == null) return;
      final ext = (f.extension ?? '').toLowerCase();
      await ref.read(apiProvider).uploadPrescription(f.name, f.bytes!, ext == 'pdf' ? 'application/pdf' : ext == 'png' ? 'image/png' : 'image/jpeg');
      ref.invalidate(uploadsProvider);
    });
    if (mounted) setState(() => _uploading = false);
  }

  Future<void> _edit([Prescription? p]) async {
    final saved = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, builder: (_) => _PrescriptionForm(initial: p));
    if (saved == true) {
      ref.invalidate(prescriptionsProvider);
      ref.invalidate(todayDosesProvider);
      ref.invalidate(adherenceProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final today = ref.watch(todayDosesProvider);
    final week = ref.watch(adherenceProvider).valueOrNull;
    final rxList = ref.watch(prescriptionsProvider);
    final rx = rxList.valueOrNull ?? const [];
    final suggestions = ref.watch(suggestionsProvider).valueOrNull ?? const [];
    final uploadList = ref.watch(uploadsProvider);
    final uploads = uploadList.valueOrNull ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(t('medicine.title')), actions: const [supportAction]),
      floatingActionButton: FloatingActionButton.extended(heroTag: 'add-medicine', onPressed: () => _edit(), icon: const Icon(Icons.add), label: Text(t('medicine.addTitle'))),
      body: RefreshIndicator(
        onRefresh: () async => ref.read(dataVersionProvider.notifier).state++,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 100), children: [
          Text(t('medicine.subtitle')),
          if (_error != null) ...[const SizedBox(height: 8), ErrorBanner(_error!)],
          const SizedBox(height: 12),
          _Heading(t('medicine.today')),
          ...today.when(
            loading: () => const [Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))],
            error: (e, _) => [ErrorBanner(friendlyError(e, t), onRetry: () => ref.invalidate(todayDosesProvider))],
            data: (d) => d.doses.isEmpty
                ? [Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(t('medicine.noDoses')))]
                : [for (final dose in d.doses) _DoseCard(dose: dose, t: t, onAnswer: (s) => _answer(dose, s))],
          ),
          if (week != null) _WeekCard(week: week, t: t),
          const SizedBox(height: 8),
          _Heading(t('medicine.noReminder')),
          if (rxList.hasError && !rxList.hasValue) ErrorBanner(friendlyError(rxList.error!, t), onRetry: () => ref.invalidate(prescriptionsProvider)),
          for (final p in rx)
            Card(
              child: ListTile(
                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text([p.times.join(' · '), if (p.note != null && p.note!.isNotEmpty) p.note!].join('  —  ')),
                trailing: TextButton(onPressed: () => _edit(p), child: Text(t('medicine.edit'))),
              ),
            ),
          const SizedBox(height: 8),
          _Heading(t('medicine.uploads')),
          if (uploadList.hasError && !uploadList.hasValue) ErrorBanner(friendlyError(uploadList.error!, t), onRetry: () => ref.invalidate(uploadsProvider)),
          for (final u in uploads)
            Card(
              child: ListTile(
                leading: Icon(u.mimeType == 'application/pdf' ? Icons.picture_as_pdf_outlined : Icons.image_outlined),
                title: Text(u.filename, overflow: TextOverflow.ellipsis),
                subtitle: Text(u.reviewedAt == null
                    ? t('medicine.waiting')
                    : [t('medicine.reviewed'), if (u.reviewNote != null) t('medicine.pharmacistNote', {'note': u.reviewNote})].join(' · ')),
              ),
            ),
          OutlinedButton.icon(onPressed: _uploading ? null : _upload, icon: const Icon(Icons.upload_file), label: Text(_uploading ? t('common.saving') : t('medicine.upload'))),
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Heading(t('medicine.suggestions')),
            Text(t('medicine.warning'), style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            for (final s in suggestions)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                    Text(s.category, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 6),
                    Text(s.description),
                    const SizedBox(height: 6),
                    Text(s.disclaimer, style: TextStyle(color: MpColors.roseText(context), fontWeight: FontWeight.w600)),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => _guard(() async {
                          await ref.read(apiProvider).medicine.dismissMedicineSuggestion(s.id);
                          ref.invalidate(suggestionsProvider);
                        }),
                        child: Text(t('medicine.dismiss')),
                      ),
                    ),
                  ]),
                ),
              ),
          ],
          const SizedBox(height: 12),
          const Disclaimer(),
        ]),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 6),
        child: Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
      );
}

class _DoseCard extends StatelessWidget {
  const _DoseCard({required this.dose, required this.t, required this.onAnswer});
  final Dose dose;
  final Translate t;
  final void Function(String status) onAnswer;

  @override
  Widget build(BuildContext context) {
    final status = dose.status.toJson();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        // Time and medicine on top, Taken / Skip underneath: fits a 320 px phone at any text size.
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(dose.time, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: MpColors.sage)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(dose.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                if (dose.doseText.isNotEmpty || (dose.note ?? '').isNotEmpty)
                  Text([if (dose.doseText.isNotEmpty) dose.doseText, if ((dose.note ?? '').isNotEmpty) dose.note!].join(' · '), style: Theme.of(context).textTheme.bodySmall),
                if (status == 'missed') Text(t('medicine.missed'), style: TextStyle(color: MpColors.roseText(context), fontWeight: FontWeight.w600)),
              ]),
            ),
          ]),
          const SizedBox(height: 8),
          Wrap(alignment: WrapAlignment.end, spacing: 6, runSpacing: 6, children: [
            Semantics(
              label: '${dose.name} ${dose.time}: ${t('medicine.taken')}',
              selected: status == 'taken',
              button: true,
              excludeSemantics: true,
              child: status == 'taken'
                  ? FilledButton(onPressed: () => onAnswer('taken'), child: Text(t('medicine.takenDone')))
                  : OutlinedButton(onPressed: () => onAnswer('taken'), child: Text(t('medicine.taken'))),
            ),
            Semantics(
              label: '${dose.name} ${dose.time}: ${t('medicine.skip')}',
              selected: status == 'skipped',
              button: true,
              excludeSemantics: true,
              child: TextButton(onPressed: () => onAnswer('skipped'), child: Text(status == 'skipped' ? t('medicine.skipped') : t('medicine.skip'))),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.week, required this.t});
  final Adherence week;
  final Translate t;

  @override
  Widget build(BuildContext context) {
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    Color dot(String s) => s == 'taken' ? MpColors.sage : s == 'missed' ? MpColors.rose : const Color(0xFFE9E2D3);
    return Card(
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('medicine.week'), style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Semantics(
            label: week.days.map((d) => '${letters[d.date.weekday - 1]}: ${d.status.toJson()}').join(', '),
            excludeSemantics: true,
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (final d in week.days)
                Column(children: [
                  Container(width: 26, height: 26, decoration: BoxDecoration(color: dot(d.status.toJson()), shape: BoxShape.circle)),
                  const SizedBox(height: 4),
                  Text(letters[d.date.weekday - 1], style: Theme.of(context).textTheme.bodySmall),
                ]),
            ]),
          ),
          const SizedBox(height: 10),
          Text(week.daysWithDoses > 0 ? t('medicine.summary', {'taken': week.daysTaken, 'total': week.daysWithDoses}) : t('medicine.summaryNone')),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: Icon(Icons.help_outline, color: MpColors.roseText(context)),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text(t('medicine.wrongTitle')),
                  content: Text(t('medicine.wrongBody')),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c), child: Text(t('common.close'))),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: MpColors.rose),
                      onPressed: () {
                        Navigator.pop(c);
                        context.push('/support');
                      },
                      child: Text(t('medicine.getSupport')),
                    ),
                  ],
                ),
              ),
              label: Text(t('medicine.wrong'), style: TextStyle(color: MpColors.roseText(context))),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Add or edit one of the person's own medicines: name, when (free text) and reminder times.
class _PrescriptionForm extends ConsumerStatefulWidget {
  const _PrescriptionForm({this.initial});
  final Prescription? initial;

  @override
  ConsumerState<_PrescriptionForm> createState() => _PrescriptionFormState();
}

class _PrescriptionFormState extends ConsumerState<_PrescriptionForm> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final _note = TextEditingController(text: widget.initial?.note ?? '');
  late final List<String> _times = [...?widget.initial?.times];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_times.isEmpty) _times.add('08:00');
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pick(int i) async {
    final hm = _times[i].split(':').map(int.parse).toList();
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: hm[0], minute: hm[1]));
    if (picked != null) setState(() => _times[i] = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await f();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e, ref.read(tProvider)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final api = ref.read(apiProvider).medicine;
    final input = PrescriptionInput(name: _name.text.trim(), doseText: widget.initial?.doseText ?? '', times: _times.toSet().toList()..sort(), note: _note.text.trim().isEmpty ? null : _note.text.trim());
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + sheetBottomInset(context)),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(widget.initial == null ? t('medicine.addTitle') : widget.initial!.name, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(controller: _name, decoration: InputDecoration(labelText: t('medicine.name'), hintText: t('medicine.namePlaceholder')), onChanged: (_) => setState(() {})),
          const SizedBox(height: 8),
          TextField(controller: _note, decoration: InputDecoration(labelText: t('medicine.when'), hintText: t('medicine.whenPlaceholder'))),
          const SizedBox(height: 12),
          Text(t('medicine.times'), style: const TextStyle(fontWeight: FontWeight.w600)),
          for (var i = 0; i < _times.length; i++)
            Row(children: [
              Expanded(child: OutlinedButton.icon(onPressed: () => _pick(i), icon: const Icon(Icons.schedule), label: Text(_times[i]))),
              if (_times.length > 1) IconButton(tooltip: t('medicine.removeTime'), onPressed: () => setState(() => _times.removeAt(i)), icon: const Icon(Icons.close)),
            ]),
          if (_times.length < 6) TextButton(onPressed: () => setState(() => _times.add('20:00')), child: Text(t('medicine.addTime'))),
          if (_error != null) ...[const SizedBox(height: 8), ErrorBanner(_error!)],
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy || _name.text.trim().isEmpty
                ? null
                : () => _run(() async => widget.initial == null ? await api.createPrescription(input) : await api.updatePrescription(widget.initial!.id, input)),
            child: Text(_busy ? t('common.saving') : t('medicine.save')),
          ),
          if (widget.initial != null)
            TextButton(
              style: TextButton.styleFrom(foregroundColor: MpColors.roseText(context)),
              onPressed: _busy ? null : () => _run(() => api.deletePrescription(widget.initial!.id)),
              child: Text(t('medicine.stopTaking')),
            ),
        ]),
      ),
    );
  }
}
