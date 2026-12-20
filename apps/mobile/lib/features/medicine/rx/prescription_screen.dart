// One scanned prescription: "Reading…" while the server reads it, a plain message if it couldn't, the review (the
// most important screen: the patient checks every line before anything is saved), and afterwards the prescription
// with its medicines and photo. The app never saves a medicine the patient hasn't confirmed.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';

import '../../../core/i18n.dart';
import '../../../core/realtime.dart';
import '../../../core/session.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../medicine_screen.dart' show prescriptionsProvider;
import 'medicine_fields.dart';
import 'photo_viewer.dart';
import 'rx_common.dart';
import 'schedule.dart';
import 'schedule_editor.dart';

final scanProvider = FutureProvider.autoDispose.family<PrescriptionScan, String>((ref, id) async {
  ref.watch(dataVersionProvider);
  return (await ref.read(apiProvider).medicine.getPrescriptionScan(id))!;
});

class PrescriptionScreen extends ConsumerStatefulWidget {
  const PrescriptionScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<PrescriptionScreen> createState() => _PrescriptionScreenState();
}

class _PrescriptionScreenState extends ConsumerState<PrescriptionScreen> {
  Timer? _poll;
  bool _saved = false;

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final scan = ref.watch(scanProvider(widget.id));
    // While it is being read: ask again every 2 seconds.
    final processing = scan.valueOrNull?.status == PrescriptionScanStatusEnum.processing;
    if (processing && _poll == null) {
      _poll = Timer.periodic(const Duration(seconds: 2), (_) => ref.invalidate(scanProvider(widget.id)));
    } else if (!processing && scan.hasValue && _poll != null) {
      _poll!.cancel();
      _poll = null;
    }
    final s = scan.valueOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(s?.status == PrescriptionScanStatusEnum.needsReview ? t('rx.reviewTitle') : t('medicine.title'))),
      body: s == null
          ? scan.hasError
              ? Padding(padding: const EdgeInsets.all(20), child: ErrorBanner(friendlyError(scan.error!, t), onRetry: () => ref.invalidate(scanProvider(widget.id))))
              : const Center(child: CircularProgressIndicator())
          : Column(children: [
              if (photoExpiresSoon(s.photoExpiresAt) != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? amberDark : amberLight, borderRadius: BorderRadius.circular(16)),
                  child: Text('⚠️ ${t('rx.photoExpires', {'date': dayLabel(ymdOf(s.photoExpiresAt!.toLocal()), ref.watch(localeProvider))})}'),
                ),
              Expanded(
                child: switch (s.status) {
              PrescriptionScanStatusEnum.processing => const _Reading(),
              PrescriptionScanStatusEnum.failed => _Failed(scan: s),
              PrescriptionScanStatusEnum.needsReview => ReviewView(
                  scan: s,
                  onSaved: (askTimes) async {
                    setState(() => _saved = true);
                    // Asked once, the first time a scan is saved.
                    if (askTimes && mounted) await showMedicineSettings(context, firstTime: true);
                  },
                ),
              _ => _Detail(scan: s, saved: _saved),
            },
              ),
            ]),
    );
  }
}

class _Reading extends ConsumerWidget {
  const _Reading();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    return ListView(padding: const EdgeInsets.all(24), children: [
      const SizedBox(height: 24),
      const Center(child: SizedBox(width: 48, height: 48, child: CircularProgressIndicator())),
      const SizedBox(height: 20),
      Semantics(liveRegion: true, child: Text(t('rx.reading'), style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center)),
      const SizedBox(height: 8),
      Text(t('rx.readingHint'), textAlign: TextAlign.center),
      const SizedBox(height: 20),
      FilledButton.tonal(onPressed: () => backToMedicine(context, ref), child: Text(t('rx.readingLeave'))),
    ]);
  }
}

class _Failed extends ConsumerStatefulWidget {
  const _Failed({required this.scan});
  final PrescriptionScan scan;
  @override
  ConsumerState<_Failed> createState() => _FailedState();
}

class _FailedState extends ConsumerState<_Failed> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final key = 'rx.fail.${widget.scan.errorCode ?? 'internal'}';
    final msg = t(key) == key ? t('rx.fail.internal') : t(key);
    return ListView(padding: const EdgeInsets.all(20), children: [
      Semantics(header: true, child: Text(t('rx.failTitle'), style: Theme.of(context).textTheme.titleLarge)),
      const SizedBox(height: 8),
      Semantics(liveRegion: true, child: Text(msg, style: const TextStyle(fontSize: 16))),
      const SizedBox(height: 20),
      FilledButton(onPressed: () => context.pushReplacement('/medicine/scan'), child: Text(t('rx.tryAnother'))),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: () => backToMedicine(context, ref, manual: true), child: Text(t('rx.enterManually'))),
      const SizedBox(height: 8),
      TextButton(
        style: TextButton.styleFrom(foregroundColor: MpColors.roseText(context)),
        onPressed: _busy
            ? null
            : () async {
                setState(() => _busy = true);
                try {
                  await ref.read(apiProvider).medicine.deletePrescriptionScan(widget.scan.id);
                  ref.read(dataVersionProvider.notifier).state++;
                  if (context.mounted) backToMedicine(context, ref);
                } catch (_) {
                  if (mounted) setState(() => _busy = false);
                }
              },
        child: Text(t('rx.discardScan')),
      ),
    ]);
  }
}

// ───────────── review ─────────────

class ReviewCard {
  ReviewCard({required this.key, this.draftId, required this.m, this.flags = const [], this.checked = const [], this.confirmed = false, this.removed = false, this.region});
  final String key;
  final String? draftId;
  EditableMed m;
  final List<String> flags;
  List<String> checked;
  bool confirmed;
  bool removed;
  final Region? region;

  int get left => flags.where((f) => !checked.contains(f)).length;
  bool get ready => m.ready && left == 0;
}

class ReviewView extends ConsumerStatefulWidget {
  const ReviewView({super.key, required this.scan, required this.onSaved});
  final PrescriptionScan scan;
  final Future<void> Function(bool askTimes) onSaved;
  @override
  ConsumerState<ReviewView> createState() => _ReviewViewState();
}

class _ReviewViewState extends ConsumerState<ReviewView> {
  late final RxDraft _draft = widget.scan.draft!;
  late final List<ReviewCard> _cards = [
    for (final d in _draft.medicines)
      ReviewCard(key: d.id, draftId: d.id, m: EditableMed.fromDraft(d), flags: d.flags.map((f) => f.toJson()).toList(), region: d.region == null ? null : Region.fromApi(d.region!)),
  ];
  final _today = todayYmd();
  late String _start = _today;
  late final _doctor = TextEditingController(text: _draft.doctorName);
  late String? _prescribedOn = _draft.prescribedOn == null ? null : ymdOf(_draft.prescribedOn!);
  Region? _focus;
  bool _busy = false;
  String? _error;
  var _newKeys = 0;

  @override
  void dispose() {
    _doctor.dispose();
    super.dispose();
  }

  List<ReviewCard> get _live => _cards.where((c) => !c.removed).toList();

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final t = ref.read(tProvider);
    try {
      final askTimes = ref.read(medicineSettingsProvider).valueOrNull?.timesCheckedAt == null;
      final res = await ref.read(apiProvider).sendJson('POST', '/medicine/prescription-scans/${Uri.encodeComponent(widget.scan.id)}/confirm', {
        'startDate': _start,
        'doctorName': _doctor.text.trim().isEmpty ? null : _doctor.text.trim(),
        'prescribedOn': _prescribedOn,
        'medicines': [
          for (final c in _live)
            {
              if (c.draftId != null) 'draftId': c.draftId,
              'name': c.m.name.trim(),
              'form': c.m.form,
              'strengthText': c.m.strengthText.trim(),
              'doseText': c.m.doseText.trim(),
              'instructionsText': c.m.instructionsText.trim(),
              'phases': [for (final p in c.m.phases!) p.toJson()],
              'confirmed': true,
              'checked': c.checked,
            },
        ],
      });
      if (res is Map && res['scan'] != null) ref.invalidate(scanProvider(widget.scan.id));
      ref.invalidate(prescriptionsProvider);
      ref.read(dataVersionProvider.notifier).state++;
      await widget.onSaved(askTimes);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = rxErrorText(e, t);
        // A highlighted field that wasn't looked at: open that card again.
        if (apiErrorCode(e) == 'unchecked_fields') {
          for (final c in _live) {
            if (c.left > 0) c.confirmed = false;
          }
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final live = _live;
    final canSave = live.isNotEmpty && live.every((c) => c.confirmed);
    final recent = _prescribedOn != null && _prescribedOn!.compareTo(_today) <= 0 && _prescribedOn!.compareTo(addDays(_today, -3)) >= 0 && _prescribedOn != _start;
    final notConfirmed = live.where((c) => !c.confirmed).length;

    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: [
          Text(t('rx.reviewIntro')),
          if (_draft.unreadableLines > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.warning_amber_rounded, size: 18),
                const SizedBox(width: 4),
                Expanded(child: Text(t('rx.unreadable', {'count': _draft.unreadableLines}))),
              ]),
            ),
          const SizedBox(height: 10),
          // On a phone the photo is on top; picking a field moves it to that line.
          if (widget.scan.photosDeleted) Text(t('rx.photoGone')) else PhotoViewer(scanId: widget.scan.id, pages: widget.scan.pages, focus: _focus, height: 260),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                TextField(controller: _doctor, maxLength: 200, decoration: InputDecoration(labelText: '${t('rx.doctor')} (${t('common.optional')})', counterText: '')),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event_note),
                  label: Text('${t('rx.prescribedOn')} (${t('common.optional')}): ${_prescribedOn == null ? '—' : dayLabel(_prescribedOn!, lang, withWeekday: false)}'),
                  onPressed: () async {
                    final v = await pickDate(context, _prescribedOn, last: _today);
                    if (v != null) setState(() => _prescribedOn = v);
                  },
                ),
                if (_draft.dateWritten.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(t('rx.dateAsWritten', {'date': _draft.dateWritten}), style: Theme.of(context).textTheme.bodySmall)),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text('${t('rx.startDate')}: ${dayLabel(_start, lang)}'),
                  onPressed: () async {
                    final v = await pickDate(context, _start);
                    if (v != null) setState(() => _start = v);
                  },
                ),
                if (recent) ...[
                  const SizedBox(height: 6),
                  FilledButton.tonal(onPressed: () => setState(() => _start = _prescribedOn!), child: Text(t('rx.startFromPrescription', {'date': dayLabel(_prescribedOn!, lang)}))),
                ],
              ]),
            ),
          ),
          for (var i = 0; i < _cards.length; i++)
            Semantics(
              container: true,
              label: t('rx.cardLabel', {'n': i + 1, 'name': _cards[i].m.name.isEmpty ? t('rx.newMedicine') : _cards[i].m.name}),
              child: _ReviewCardView(
                key: ValueKey(_cards[i].key),
                card: _cards[i],
                start: _start,
                onChanged: () => setState(() {}),
                onFocusField: () {
                  final r = _cards[i].region;
                  if (r != null) setState(() => _focus = Region(r.page, r.x, r.y, r.w, r.h));
                },
              ),
            ),
          OutlinedButton(
            onPressed: () => setState(() => _cards.add(ReviewCard(key: 'new-${_newKeys++}', m: EditableMed.empty()))),
            child: Text(t('rx.addMissed')),
          ),
        ]),
      ),
      // The fixed line and Save stay in view.
      Material(
        elevation: 8,
        color: Theme.of(context).colorScheme.surface,
        // Never more than about half the screen: with very large text it scrolls inside, so the list stays usable.
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.45),
          child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 10 + MediaQuery.of(context).padding.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const RxDisclaimer(),
            if (_error != null) ...[const SizedBox(height: 8), ErrorBanner(_error!)],
            if (!canSave) Padding(padding: const EdgeInsets.only(top: 6), child: Text(t('rx.saveWhy', {'left': notConfirmed}), style: Theme.of(context).textTheme.bodySmall)),
            const SizedBox(height: 8),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: canSave && !_busy ? _save : null,
              child: Text(_busy ? t('common.saving') : t('rx.saveAndRemind')),
            ),
          ]),
        ),
        ),
      ),
    ]);
  }
}

class _ReviewCardView extends ConsumerWidget {
  const _ReviewCardView({super.key, required this.card, required this.start, required this.onChanged, required this.onFocusField});
  final ReviewCard card;
  final String start;
  final VoidCallback onChanged;
  final VoidCallback onFocusField;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final title = [card.m.name, card.m.strengthText].where((s) => s.isNotEmpty).join(' ');
    final shownTitle = title.isEmpty ? t('rx.newMedicine') : title;
    final rose = TextButton.styleFrom(foregroundColor: MpColors.roseText(context));

    if (card.removed) {
      return Card(
        child: ListTile(
          title: Text(t('rx.removed', {'name': shownTitle})),
          trailing: TextButton(onPressed: () {
            card.removed = false;
            onChanged();
          }, child: Text(t('rx.undo'))),
        ),
      );
    }
    if (card.confirmed) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [const Icon(Icons.check_circle, color: MpColors.sage), const SizedBox(width: 6), Expanded(child: Text(shownTitle, style: const TextStyle(fontWeight: FontWeight.w600)))]),
            if (card.m.doseText.isNotEmpty) Text([card.m.doseText, if (card.m.instructionsText.isNotEmpty) card.m.instructionsText].join(' · ')),
            if (card.m.phases != null) ...[const SizedBox(height: 6), SchedulePreview(phases: card.m.phases!, start: start)],
            Wrap(spacing: 4, children: [
              TextButton(onPressed: () {
                card.confirmed = false;
                onChanged();
              }, child: Text(t('medicine.edit'))),
              TextButton(style: rose, onPressed: () {
                card
                  ..removed = true
                  ..confirmed = false;
                onChanged();
              }, child: Text(t('rx.remove'))),
            ]),
          ]),
        ),
      );
    }

    final flags = FlagState(
      flagged: card.flags.contains,
      checked: card.checked.contains,
      touch: (f) {
        if (card.flags.contains(f) && !card.checked.contains(f)) {
          card.checked = [...card.checked, f];
          onChanged();
        }
      },
    );
    final left = card.left;
    final why = left > 0 ? t('rx.checkFirst') : doseMissing(card.m.doseText, card.m.phases ?? const []) ? t('rx.needDose') : t('rx.needSchedule');
    return Card(
      shape: left > 0 ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: amberRing, width: 2)) : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Semantics(header: true, child: Text(shownTitle, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)))),
            if (left > 0) ...[const Icon(Icons.warning_amber_rounded, size: 18), const SizedBox(width: 4), Flexible(child: Text(t('rx.toCheck', {'count': left}), textAlign: TextAlign.end))],
          ]),
          const SizedBox(height: 8),
          MedicineFields(
            value: card.m,
            onChanged: (m) {
              card.m = m;
              onChanged();
            },
            start: start,
            flags: flags,
            onFocusField: (_) => onFocusField(),
            idPrefix: 'card-${card.key}',
          ),
          if (!card.ready) Padding(padding: const EdgeInsets.only(top: 8), child: Text(why, style: Theme.of(context).textTheme.bodySmall)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, children: [
            FilledButton(onPressed: card.ready ? () {
              card.confirmed = true;
              onChanged();
            } : null, child: Text(t('rx.looksRight'))),
            TextButton(style: rose, onPressed: () {
              card.removed = true;
              onChanged();
            }, child: Text(t('rx.remove'))),
          ]),
        ]),
      ),
    );
  }
}

// ───────────── after saving ─────────────

class _Detail extends ConsumerStatefulWidget {
  const _Detail({required this.scan, required this.saved});
  final PrescriptionScan scan;
  final bool saved;
  @override
  ConsumerState<_Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<_Detail> {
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
      if (mounted) setState(() => _error = rxErrorText(e, ref.read(tProvider)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String body, String yes) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(body),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(ref.read(tProvider)('common.cancel'))),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(yes)),
          ],
        ),
      ) ==
      true;

  Future<void> _delete(bool hasMeds) async {
    final t = ref.read(tProvider);
    bool? stop = hasMeds ? null : false;
    final go = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(t('rx.deletePrescription')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('rx.deleteBody')),
              if (hasMeds) ...[
                const SizedBox(height: 12),
                Text(t('rx.deleteMedsQuestion'), style: const TextStyle(fontWeight: FontWeight.w600)),
                for (final v in const [true, false])
                  ChoiceTile(label: v ? t('rx.deleteStopMeds') : t('rx.deleteKeepMeds'), selected: stop == v, onTap: () => set(() => stop = v)),
              ],
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('common.cancel'))),
            FilledButton(style: FilledButton.styleFrom(backgroundColor: MpColors.rose), onPressed: stop == null ? null : () => Navigator.pop(c, true), child: Text(t('rx.deleteConfirm'))),
          ],
        ),
      ),
    );
    if (go != true) return;
    await _run(() async {
      await ref.read(apiProvider).medicine.deletePrescriptionScan(widget.scan.id, stopMedicines: hasMeds ? '$stop' : null);
      ref.read(dataVersionProvider.notifier).state++;
      if (mounted) backToMedicine(context, ref);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final s = widget.scan;
    final rx = ref.watch(prescriptionsProvider);
    final meds = (rx.valueOrNull ?? const <Prescription>[]).where((r) => r.scanId == s.id).toList();
    final hasMeds = meds.any((m) => m.status == null || m.status == RxStatus.active || m.status == RxStatus.paused);
    final sub = [
      if (s.prescribedOn != null) t('rx.writtenOn', {'date': dayLabel(ymdOf(s.prescribedOn!), lang, withWeekday: false)}),
      if (s.confirmedAt != null) t('rx.savedOn', {'date': dayLabel(ymdOf(s.confirmedAt!.toLocal()), lang, withWeekday: false)}),
    ].join(' · ');
    final rose = TextButton.styleFrom(foregroundColor: MpColors.roseText(context));
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
      Semantics(header: true, child: Text(s.doctorName != null && s.doctorName!.isNotEmpty ? t('rx.fromDoctor', {'name': s.doctorName}) : t('rx.prescription'), style: Theme.of(context).textTheme.titleLarge)),
      if (sub.isNotEmpty) Text(sub),
      if (widget.saved) ...[
        const SizedBox(height: 10),
        Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.primaryContainer, borderRadius: BorderRadius.circular(16)),
            child: Text('🌿 ${t('rx.allSet')}', style: TextStyle(fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onPrimaryContainer)),
          ),
        ),
      ],
      const SizedBox(height: 12),
      if (s.photosDeleted)
        Text(t('rx.photoDeleted'))
      else ...[
        PhotoViewer(scanId: s.id, pages: s.pages, height: 240),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: rose,
            onPressed: _busy
                ? null
                : () async {
                    if (!await _confirm(t('rx.deletePhotoConfirm'), t('rx.deletePhoto'))) return;
                    await _run(() async {
                      await ref.read(apiProvider).medicine.deletePrescriptionScanImages(s.id);
                      ref.read(dataVersionProvider.notifier).state++;
                    });
                  },
            child: Text(t('rx.deletePhoto')),
          ),
        ),
      ],
      if (_error != null) ...[const SizedBox(height: 8), ErrorBanner(_error!)],
      const SizedBox(height: 8),
      if (rx.hasError && !rx.hasValue) ErrorBanner(friendlyError(rx.error!, t), onRetry: () => ref.invalidate(prescriptionsProvider)),
      for (final m in meds) MedicineRow(key: ValueKey(m.id), rx: m),
      if (rx.hasValue && meds.isEmpty) Text(t('rx.noMedsLeft')),
      const SizedBox(height: 8),
      const RxDisclaimer(),
      const SizedBox(height: 8),
      Align(alignment: Alignment.centerLeft, child: TextButton(style: rose, onPressed: _busy ? null : () => _delete(hasMeds), child: Text(t('rx.deletePrescription')))),
    ]);
  }
}
