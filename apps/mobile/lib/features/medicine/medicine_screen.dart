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
import 'dose_answers.dart';
import 'dose_notifications.dart';
import 'rx/medicine_fields.dart';
import 'rx/photo_viewer.dart';
import 'rx/rx_common.dart';
import 'rx/schedule.dart';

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
/// week's adherence, the person's own medicines and reminder times, their older prescription uploads, and
/// pharmacist, and reviewed non-prescription suggestions. MindPulse never sets or changes a dose.
class MedicineScreen extends ConsumerStatefulWidget {
  const MedicineScreen({super.key, this.addManual = false});

  /// Opened with `?add=manual`: the add-a-medicine form opens straight away.
  final bool addManual;

  @override
  ConsumerState<MedicineScreen> createState() => _MedicineScreenState();
}

class _MedicineScreenState extends ConsumerState<MedicineScreen> {
  String? _error;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    if (widget.addManual) WidgetsBinding.instance.addPostFrameCallback((_) => _edit());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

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

  Future<void> _edit([Prescription? p]) async {
    if (!mounted) return;
    final saved = await showMedicineSheet(context, initial: p);
    if (saved == true) {
      ref.invalidate(prescriptionsProvider);
      ref.invalidate(todayDosesProvider);
      ref.invalidate(adherenceProvider);
    }
  }

  /// "Add prescription": scan it, or enter it by hand.
  Future<void> _addChooser() async {
    final t = ref.read(tProvider);
    final pick = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + sheetBottomInset(c)),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Semantics(header: true, child: Text(t('rx.addPrescription').replaceFirst('+ ', ''), style: Theme.of(c).textTheme.titleLarge)),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.document_scanner_outlined),
            title: Text(t('rx.scanOption'), style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(t('rx.scanOptionHint')),
            onTap: () => Navigator.pop(c, 'scan'),
          ),
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: Text(t('rx.manualOption'), style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(t('rx.manualOptionHint')),
            onTap: () => Navigator.pop(c, 'manual'),
          ),
        ]),
      ),
    );
    if (!mounted) return;
    if (pick == 'scan') unawaited(context.push('/medicine/scan'));
    if (pick == 'manual') await _edit();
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
    final scanList = ref.watch(scansProvider);
    final scans = scanList.valueOrNull ?? const <PrescriptionScan>[];
    // A scan screen asked for "enter manually instead".
    ref.listen(manualAddRequestedProvider, (_, asked) {
      if (asked) {
        ref.read(manualAddRequestedProvider.notifier).state = false;
        WidgetsBinding.instance.addPostFrameCallback((_) => _edit());
      }
    });
    // While a prescription is being read: look again every 3 seconds ("Ready to check" appears by itself).
    final reading = scans.any((s) => s.status == PrescriptionScanStatusEnum.processing);
    if (reading && _poll == null) {
      _poll = Timer.periodic(const Duration(seconds: 3), (_) => ref.invalidate(scansProvider));
    } else if (!reading && _poll != null) {
      _poll!.cancel();
      _poll = null;
    }
    const order = ['active', 'paused', 'completed', 'stopped'];
    final meds = [...rx]..sort((a, b) => order.indexOf(a.status?.toJson() ?? 'active').compareTo(order.indexOf(b.status?.toJson() ?? 'active')));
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
                : [for (final dose in d.doses) _DoseCard(dose: dose, t: t, lang: ref.watch(localeProvider), onAnswer: (s) => _answer(dose, s))],
          ),
          if (week != null) _WeekCard(week: week, t: t),
          const SizedBox(height: 8),
          RxHeading(t('rx.myPrescriptions'), trailing: FilledButton.tonal(onPressed: _addChooser, child: Text(t('rx.addPrescription')))),
          if (scanList.hasError && !scanList.hasValue) ErrorBanner(friendlyError(scanList.error!, t), onRetry: () => ref.invalidate(scansProvider)),
          if (scanList.hasValue && scans.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(t('rx.empty'))),
          for (final s in scans) _ScanCard(scan: s),
          RxHeading(t('rx.myMedicines'), trailing: TextButton.icon(onPressed: () => showMedicineSettings(context), icon: const Icon(Icons.tune), label: Text(t('rx.settingsTitle')))),
          if (rxList.hasError && !rxList.hasValue) ErrorBanner(friendlyError(rxList.error!, t), onRetry: () => ref.invalidate(prescriptionsProvider)),
          for (final p in meds) MedicineRow(key: ValueKey(p.id), rx: p),
          const SizedBox(height: 8),
          // Files uploaded before scanning: kept for the patient to see or delete. Nothing new is uploaded here.
          if (uploads.isNotEmpty) ...[
            _Heading(t('medicine.uploads')),
            Text(t('medicine.uploadsHint'), style: Theme.of(context).textTheme.bodySmall),
            for (final u in uploads) _UploadTile(upload: u),
          ],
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
  const _DoseCard({required this.dose, required this.t, required this.lang, required this.onAnswer});
  final Dose dose;
  final Translate t;
  final String lang;
  final void Function(String status) onAnswer;

  @override
  Widget build(BuildContext context) {
    final status = dose.status.toJson();
    final meal = dose.meal?.toJson();
    final details = [
      if (dose.doseText.isNotEmpty) dose.doseText,
      if (meal != null && meal != 'none') t('rx.meal.$meal'),
      if ((dose.instructionsText ?? '').isNotEmpty) dose.instructionsText!,
      if ((dose.note ?? '').isNotEmpty) dose.note!,
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        // Time, then the medicine, then Taken / Skip: each on its own line, so it fits a 320 px phone at any text size
        // (a 12-hour time is too wide to sit beside the name there).
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(clock12(dose.time, lang), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: MpColors.sage)),
          Text(dose.name, style: const TextStyle(fontWeight: FontWeight.w600)),
          if (details.isNotEmpty) Text(details.join(' · '), style: Theme.of(context).textTheme.bodySmall),
          if (status == 'missed') Text(t('medicine.missed'), style: TextStyle(color: MpColors.roseText(context), fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(alignment: WrapAlignment.end, spacing: 6, runSpacing: 6, children: [
            Semantics(
              label: '${dose.name} ${clock12(dose.time, lang)}: ${t('medicine.taken')}',
              selected: status == 'taken',
              button: true,
              excludeSemantics: true,
              child: status == 'taken'
                  ? FilledButton(onPressed: () => onAnswer('taken'), child: Text(t('medicine.takenDone')))
                  : OutlinedButton(onPressed: () => onAnswer('taken'), child: Text(t('medicine.taken'))),
            ),
            Semantics(
              label: '${dose.name} ${clock12(dose.time, lang)}: ${t('medicine.skip')}',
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

/// A scanned prescription in the list: thumbnail, who wrote it, and where it is (reading, ready to check, saved).
class _ScanCard extends ConsumerWidget {
  const _ScanCard({required this.scan});
  final PrescriptionScan scan;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final status = scan.status.toJson();
    final title = (scan.doctorName ?? '').isNotEmpty ? t('rx.fromDoctor', {'name': scan.doctorName}) : t('rx.prescription');
    final date = scan.prescribedOn != null ? ymdOf(scan.prescribedOn!) : ymdOf(scan.createdAt.toLocal());
    final scheme = Theme.of(context).colorScheme;
    final ready = status == 'needs_review';
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      child: ListTile(
        minVerticalPadding: 12,
        leading: ScanThumb(scanId: scan.id, hasPhoto: !scan.photosDeleted && status != 'processing'),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(dayLabel(date, lang, withWeekday: false)),
          if (photoExpiresSoon(scan.photoExpiresAt) != null)
            Text('⚠️ ${t('rx.photoExpires', {'date': dayLabel(ymdOf(scan.photoExpiresAt!.toLocal()), lang)})}'),
        ]),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: ready ? (dark ? amberDark : amberLight) : scheme.primaryContainer, borderRadius: BorderRadius.circular(20)),
          child: Text(t('rx.badge.$status'), style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: ready ? null : scheme.onPrimaryContainer)),
        ),
        onTap: () => context.push('/medicine/prescriptions/${scan.id}'),
      ),
    );
  }
}

/// One of the patient's older uploads: open it (a photo is shown here, in memory only) or delete it.
class _UploadTile extends ConsumerStatefulWidget {
  const _UploadTile({required this.upload});
  final PrescriptionUpload upload;
  @override
  ConsumerState<_UploadTile> createState() => _UploadTileState();
}

class _UploadTileState extends ConsumerState<_UploadTile> {
  bool _busy = false;
  String? _error;

  Future<void> _run(Future<void> Function() f) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await f();
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e, ref.read(tProvider)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final u = widget.upload;
    final isPdf = u.mimeType == 'application/pdf';
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(isPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined),
            const SizedBox(width: 10),
            Expanded(child: Text(u.filename, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600))),
          ]),
          if (u.reviewNote != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(t('medicine.pharmacistNote', {'note': u.reviewNote}))),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 6), child: ErrorBanner(_error!)),
          Wrap(alignment: WrapAlignment.end, spacing: 4, children: [
            Semantics(
              button: true,
              label: '${t('medicine.openFile')}: ${u.filename}',
              excludeSemantics: true,
              child: TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                          if (isPdf) {
                            await showDialog<void>(context: context, builder: (c) => AlertDialog(content: Text(t('rx.pdfNoPreview')), actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(t('common.close')))]));
                            return;
                          }
                          final bytes = await ref.read(apiProvider).uploadFile(u.id);
                          if (!mounted) return;
                          await showDialog<void>(
                            context: context,
                            builder: (c) => Dialog(
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                Flexible(child: InteractiveViewer(maxScale: 5, child: Image.memory(bytes, semanticLabel: u.filename))),
                                TextButton(onPressed: () => Navigator.pop(c), child: Text(t('common.close'))),
                              ]),
                            ),
                          );
                        }),
                child: Text(t('medicine.openFile')),
              ),
            ),
            Semantics(
              button: true,
              label: '${t('medicine.deleteFile')}: ${u.filename}',
              excludeSemantics: true,
              child: TextButton(
                style: TextButton.styleFrom(foregroundColor: MpColors.roseText(context)),
                onPressed: _busy
                    ? null
                    : () async {
                        final yes = await showDialog<bool>(
                          context: context,
                          builder: (c) => AlertDialog(
                            content: Text(t('medicine.deleteFileConfirm', {'name': u.filename})),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('common.cancel'))),
                              FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('medicine.deleteFile'))),
                            ],
                          ),
                        );
                        if (yes != true) return;
                        await _run(() async {
                          await ref.read(apiProvider).medicine.deletePrescriptionUpload(u.id);
                          ref.invalidate(uploadsProvider);
                        });
                      },
                child: Text(t('medicine.deleteFile')),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
