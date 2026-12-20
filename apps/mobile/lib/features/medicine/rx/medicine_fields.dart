// One medicine's fields — name, form, strength, dose, schedule, instructions — exactly as written. The same form
// checks a scanned line and adds a medicine by hand. Nothing here computes, converts or suggests a dose or a name.
// Also: add / edit a medicine by hand, the medicine settings, and a medicine in a list (Day 3 of 7, pause, stop).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindpulse_api/api.dart';

import '../../../core/i18n.dart';
import '../../../core/realtime.dart';
import '../../../core/session.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import 'rx_common.dart';
import 'schedule.dart';
import 'schedule_editor.dart';

class MedicineFields extends ConsumerWidget {
  const MedicineFields({super.key, required this.value, required this.onChanged, required this.start, required this.flags, this.onFocusField, required this.idPrefix});
  final EditableMed value;
  final ValueChanged<EditableMed> onChanged;
  final String start;
  final FlagState flags;
  final ValueChanged<String>? onFocusField;
  final String idPrefix;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    void set(EditableMed m, [String? field]) {
      if (field != null) flags.touch(field);
      onChanged(m);
    }

    Widget focus(String field, Widget child) => Focus(skipTraversal: true, canRequestFocus: false, onFocusChange: (f) => f ? onFocusField?.call(field) : null, child: child);
    Widget flag(String field, Widget child) => RxFlag(on: flags.flagged(field), done: flags.checked(field), onOk: () => flags.touch(field), label: t('rx.field.$field'), child: focus(field, child));
    final optional = t('common.optional');

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      flag('name', _Labelled(hint: t('rx.asWritten'), child: RxTextBox(key: ValueKey('$idPrefix-name'), label: t('rx.field.name'), value: value.name, maxLength: 120, onChanged: (v) => set(value.copyWith(name: v), 'name')))),
      const SizedBox(height: 8),
      flag(
        'form',
        DropdownButtonFormField<String>(
          key: ValueKey('$idPrefix-form-${value.form}'),
          initialValue: value.form ?? '',
          isExpanded: true,
          decoration: InputDecoration(labelText: t('rx.field.form')),
          items: [
            DropdownMenuItem(value: '', child: Text(t('rx.formNone'))),
            for (final f in rxForms) DropdownMenuItem(value: f, child: Text(t('rx.form.$f'))),
          ],
          onChanged: (v) => set(value.copyWith(form: (v == null || v.isEmpty) ? null : v), 'form'),
        ),
      ),
      const SizedBox(height: 8),
      flag('strength', RxTextBox(key: ValueKey('$idPrefix-strength'), label: '${t('rx.field.strength')} ($optional)', hint: t('rx.strengthPlaceholder'), value: value.strengthText, maxLength: 60, onChanged: (v) => set(value.copyWith(strengthText: v), 'strength'))),
      const SizedBox(height: 8),
      flag('dose', _Labelled(hint: t('rx.doseHint'), child: RxTextBox(key: ValueKey('$idPrefix-dose'), label: t('rx.field.dose'), hint: t('rx.dosePlaceholder'), value: value.doseText, maxLength: 120, onChanged: (v) => set(value.copyWith(doseText: v), 'dose')))),
      const SizedBox(height: 8),
      if (value.phases != null)
        focus('frequency', ScheduleEditor(phases: value.phases!, onChanged: (p) => set(value.copyWith(phases: p)), start: start, flags: flags))
      else
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark ? amberDark : amberLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: amberRing, width: 2),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.warning_amber_rounded, size: 20),
              const SizedBox(width: 6),
              Expanded(child: Text(t('rx.scheduleUnread'))),
            ]),
            const SizedBox(height: 8),
            FilledButton.tonal(onPressed: () => set(value.copyWith(phases: const [Phase(slots: {'morning': ''})]), 'frequency'), child: Text(t('rx.setSchedule'))),
          ]),
        ),
      const SizedBox(height: 8),
      _Labelled(
        hint: t('rx.asWritten'),
        child: RxTextBox(key: ValueKey('$idPrefix-instr'), label: '${t('rx.field.instructions')} ($optional)', hint: t('rx.instructionsPlaceholder'), value: value.instructionsText, maxLength: 240, onChanged: (v) => set(value.copyWith(instructionsText: v))),
      ),
    ]);
  }
}

class _Labelled extends StatelessWidget {
  const _Labelled({required this.hint, required this.child});
  final String hint;
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        child,
        Padding(padding: const EdgeInsets.only(top: 4, left: 4), child: Text(hint, style: Theme.of(context).textTheme.bodySmall)),
      ]);
}

/// The request body for a medicine (only the set parts of the day are sent).
Map<String, Object?> medicineBody(EditableMed m, String start, {Prescription? initial}) => {
      'name': m.name.trim(),
      'doseText': m.doseText.trim(),
      'form': m.form,
      'strengthText': m.strengthText.trim().isEmpty ? null : m.strengthText.trim(),
      'instructionsText': m.instructionsText.trim().isEmpty ? null : m.instructionsText.trim(),
      'phases': [for (final p in m.phases!) p.toJson()],
      'startDate': start,
      'note': initial?.note,
      'prescribedByNote': initial?.prescribedByNote,
    };

/// Add or edit a medicine by hand: the same fields as checking a scanned line. Returns true when saved.
Future<bool?> showMedicineSheet(BuildContext context, {Prescription? initial}) =>
    showModalBottomSheet<bool>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => MedicineSheet(initial: initial));

class MedicineSheet extends ConsumerStatefulWidget {
  const MedicineSheet({super.key, this.initial});
  final Prescription? initial;
  @override
  ConsumerState<MedicineSheet> createState() => _MedicineSheetState();
}

class _MedicineSheetState extends ConsumerState<MedicineSheet> {
  late EditableMed _m = widget.initial == null ? EditableMed.empty() : EditableMed.fromRx(widget.initial!);
  late String _start = widget.initial?.startDate == null ? todayYmd() : ymdOf(widget.initial!.startDate!);
  bool _busy = false;
  String? _error;

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = ref.read(apiProvider);
      final body = medicineBody(_m, _start, initial: widget.initial);
      if (widget.initial == null) {
        await api.sendJson('POST', '/medicine/prescriptions', body);
      } else {
        await api.sendJson('PUT', '/medicine/prescriptions/${Uri.encodeComponent(widget.initial!.id)}', body);
      }
      ref.read(dataVersionProvider.notifier).state++;
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = rxErrorText(e, ref.read(tProvider)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final ready = _m.ready;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + sheetBottomInset(context)),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Semantics(header: true, child: Text(widget.initial?.name ?? t('medicine.addTitle'), style: Theme.of(context).textTheme.titleLarge)),
          const SizedBox(height: 12),
          MedicineFields(value: _m, onChanged: (m) => setState(() => _m = m), start: _start, flags: FlagState.none, idPrefix: 'med'),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.event),
            label: Text('${t('rx.startDate')}: ${dayLabel(_start, lang)}'),
            onPressed: () async {
              final v = await pickDate(context, _start);
              if (v != null) setState(() => _start = v);
            },
          ),
          if (_m.name.trim().isNotEmpty && doseMissing(_m.doseText, _m.phases ?? const [])) ...[
            const SizedBox(height: 8),
            Row(children: [const Icon(Icons.warning_amber_rounded, size: 20), const SizedBox(width: 6), Expanded(child: Text(t('rx.needDose')))]),
          ],
          if (widget.initial != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(t('rx.editKeepsHistory'), style: Theme.of(context).textTheme.bodySmall)),
          Padding(padding: const EdgeInsets.only(top: 8), child: Text(t('medicine.warning'), style: Theme.of(context).textTheme.bodySmall)),
          if (_error != null) ...[const SizedBox(height: 8), ErrorBanner(_error!)],
          const SizedBox(height: 12),
          FilledButton(onPressed: _busy || !ready ? null : _save, child: Text(_busy ? t('common.saving') : t('medicine.save'))),
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t('common.cancel'))),
        ]),
      ),
    );
  }
}

/// Daily times, meal offsets, photos and consent. `firstTime`: asked once, the first time a scan is saved.
Future<void> showMedicineSettings(BuildContext context, {bool firstTime = false}) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: !firstTime,
      enableDrag: !firstTime,
      builder: (_) => MedicineSettingsSheet(firstTime: firstTime),
    );

class MedicineSettingsSheet extends ConsumerStatefulWidget {
  const MedicineSettingsSheet({super.key, this.firstTime = false});
  final bool firstTime;
  @override
  ConsumerState<MedicineSettingsSheet> createState() => _MedicineSettingsSheetState();
}

class _MedicineSettingsSheetState extends ConsumerState<MedicineSettingsSheet> {
  DailyTimes? _daily;
  MealOffsets? _offsets;
  bool? _keep;
  bool _busy = false;
  String? _error;

  Future<void> _put(Map<String, Object?> body, {bool close = false}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(apiProvider).sendJson('PUT', '/me/medicine-settings', body);
      ref.invalidate(medicineSettingsProvider);
      ref.read(dataVersionProvider.notifier).state++;
      if (close && mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = rxErrorText(e, ref.read(tProvider)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final settings = ref.watch(medicineSettingsProvider);
    final s = settings.valueOrNull;
    if (s != null) {
      _daily ??= DailyTimes.fromApi(s.dailyTimes);
      _offsets ??= MealOffsets.fromApi(s.mealOffsets);
      _keep ??= s.keepPrescriptionPhotos;
    }
    final daily = _daily, offsets = _offsets;
    final small = Theme.of(context).textTheme.bodySmall;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + sheetBottomInset(context)),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Semantics(header: true, child: Text(widget.firstTime ? t('rx.checkTimesTitle') : t('rx.settingsTitle'), style: Theme.of(context).textTheme.titleLarge)),
          if (widget.firstTime) Padding(padding: const EdgeInsets.only(top: 8), child: Text(t('rx.checkTimesBody'))),
          if (settings.hasError && s == null) ErrorBanner(friendlyError(settings.error!, t), onRetry: () => ref.invalidate(medicineSettingsProvider)),
          if (daily == null || offsets == null) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
          if (daily != null && offsets != null) ...[
            RxHeading(t('rx.dailyTimes')),
            Text(t('rx.dailyTimesHint'), style: small),
            for (final k in DailyTimes.keys)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t('rx.daily.$k')),
                trailing: OutlinedButton(
                  onPressed: () async {
                    final v = await pickTime(context, daily[k]);
                    if (v != null) setState(() => _daily = daily.copyWithKey(k, v));
                  },
                  child: Text(clock12(daily[k], lang)),
                ),
              ),
            RxHeading(t('rx.mealOffsets')),
            _Minutes(label: t('rx.offsetBefore'), value: offsets.before, onChanged: (v) => setState(() => _offsets = MealOffsets(before: v, after: offsets.after))),
            _Minutes(label: t('rx.offsetAfter'), value: offsets.after, onChanged: (v) => setState(() => _offsets = MealOffsets(before: offsets.before, after: v))),
            Text(t('rx.timingOnly'), style: small),
            if (!widget.firstTime) ...[
              RxHeading(t('rx.photosAndConsent')),
              SwitchListTile(contentPadding: EdgeInsets.zero, value: _keep ?? true, title: Text(t('rx.keepPhotos')), onChanged: (v) => setState(() => _keep = v)),
              if (s?.scanConsentAt != null)
                Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
                  Text(t('rx.consentGiven', {'date': dayLabel(ymdOf(s!.scanConsentAt!.toLocal()), lang, withWeekday: false)})),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: MpColors.roseText(context)),
                    onPressed: _busy
                        ? null
                        : () async {
                            final yes = await showDialog<bool>(
                              context: context,
                              builder: (c) => AlertDialog(
                                content: Text(t('rx.withdrawConfirm')),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('common.cancel'))),
                                  FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('rx.withdraw'))),
                                ],
                              ),
                            );
                            if (yes == true) await _put({'scanConsent': false});
                          },
                    child: Text(t('rx.withdraw')),
                  ),
                ])
              else
                Text(t('rx.consentNone'), style: small),
            ],
          ],
          if (_error != null) ...[const SizedBox(height: 8), ErrorBanner(_error!)],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _busy || daily == null || offsets == null
                ? null
                : () => _put({
                      'dailyTimes': daily.toJson(),
                      'mealOffsets': offsets.toJson(),
                      if (!widget.firstTime && _keep != null) 'keepPrescriptionPhotos': _keep,
                      if (widget.firstTime) 'timesChecked': true,
                    }, close: true),
            child: Text(widget.firstTime ? t('rx.timesRight') : t('common.save')),
          ),
          if (!widget.firstTime) TextButton(onPressed: () => Navigator.pop(context), child: Text(t('common.cancel'))),
        ]),
      ),
    );
  }
}

class _Minutes extends StatelessWidget {
  const _Minutes({required this.label, required this.value, required this.onChanged});
  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: TextFormField(
          initialValue: '$value',
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: label),
          onChanged: (v) {
            final n = int.tryParse(v);
            if (n != null) onChanged(n.clamp(0, 120));
          },
        ),
      );
}

/// How far along a course is ("Day 3 of 7"), or null.
({int day, int of})? progressOf(Prescription r, [String? today]) {
  if (r.startDate == null || r.endDate == null) return null;
  final d = today ?? todayYmd(), s = ymdOf(r.startDate!), e = ymdOf(r.endDate!);
  if (d.compareTo(s) < 0 || d.compareTo(e) > 0) return null;
  return (day: daysBetween(s, d) + 1, of: daysBetween(s, e) + 1);
}

/// A medicine in a list: what it is, when, how far along, and edit / pause / stop.
class MedicineRow extends ConsumerStatefulWidget {
  const MedicineRow({super.key, required this.rx});
  final Prescription rx;
  @override
  ConsumerState<MedicineRow> createState() => _MedicineRowState();
}

class _MedicineRowState extends ConsumerState<MedicineRow> {
  bool _busy = false;
  String? _error;

  Future<void> _status(SetPrescriptionStatusRequestStatusEnum s) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(apiProvider).medicine.setPrescriptionStatus(widget.rx.id, SetPrescriptionStatusRequest(status: s));
      ref.read(dataVersionProvider.notifier).state++;
    } catch (e) {
      if (mounted) setState(() => _error = rxErrorText(e, ref.read(tProvider)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final rx = widget.rx;
    final st = rx.status?.toJson() ?? 'active';
    final p = progressOf(rx);
    final title = [rx.name, if ((rx.strengthText ?? '').isNotEmpty) rx.strengthText!].join(' ');
    final line = [if (rx.doseText.isNotEmpty) rx.doseText, if ((rx.instructionsText ?? '').isNotEmpty) rx.instructionsText!].join(' · ');
    final badge = st == 'active' ? (p != null ? t('rx.dayOf', {'day': p.day, 'of': p.of}) : t('rx.status.active')) : t('rx.status.$st');
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                if (rx.source_?.toJson() == 'scan') Text(t('rx.fromScan'), style: Theme.of(context).textTheme.bodySmall),
                if (line.isNotEmpty) Text(line),
              ]),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(20)),
              child: Text(badge, style: TextStyle(color: scheme.onPrimaryContainer, fontWeight: FontWeight.w600, fontSize: 13)),
            ),
          ]),
          if (st == 'active' && rx.phases.isNotEmpty && rx.startDate != null) ...[
            const SizedBox(height: 8),
            SchedulePreview(phases: rx.phases.map(Phase.fromApi).toList(), start: ymdOf(rx.startDate!)),
          ] else if (st == 'active' && rx.times.isNotEmpty) ...[
            // An older medicine (no start date): its reminder times, and its note as it was typed.
            const SizedBox(height: 4),
            Text([listWords([for (final x in rx.times) clock12(x, ref.watch(localeProvider))], ref.watch(localeProvider)), if ((rx.note ?? '').isNotEmpty) rx.note!].join(' · ')),
          ],
          if (_error != null) ...[const SizedBox(height: 8), ErrorBanner(_error!)],
          Wrap(spacing: 4, children: [
            if (st != 'stopped') TextButton(onPressed: _busy ? null : () => showMedicineSheet(context, initial: rx), child: Text(t('medicine.edit'))),
            if (st == 'active') TextButton(onPressed: _busy ? null : () => _status(SetPrescriptionStatusRequestStatusEnum.paused), child: Text(t('rx.pause'))),
            if (st == 'paused') TextButton(onPressed: _busy ? null : () => _status(SetPrescriptionStatusRequestStatusEnum.active), child: Text(t('rx.resume'))),
            if (st == 'active' || st == 'paused')
              TextButton(
                style: TextButton.styleFrom(foregroundColor: MpColors.roseText(context)),
                onPressed: _busy
                    ? null
                    : () async {
                        final yes = await showDialog<bool>(
                          context: context,
                          builder: (c) => AlertDialog(
                            content: Text(t('rx.stopConfirm', {'name': rx.name})),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('common.cancel'))),
                              FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('rx.stop'))),
                            ],
                          ),
                        );
                        if (yes == true) await _status(SetPrescriptionStatusRequestStatusEnum.stopped);
                      },
                child: Text(t('rx.stop')),
              ),
          ]),
        ]),
      ),
    );
  }
}
