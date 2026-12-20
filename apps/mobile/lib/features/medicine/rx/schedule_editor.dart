// The schedule part of a medicine: one or more parts ("then …" for a taper), each saying when, with or without
// food, how often and for how long. Shared by the scan review and manual entry. Timing only — doses are text.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/i18n.dart';
import '../../../core/theme.dart';
import 'rx_common.dart';
import 'schedule.dart';

class ScheduleEditor extends ConsumerWidget {
  const ScheduleEditor({super.key, required this.phases, required this.onChanged, required this.start, required this.flags});
  final List<Phase> phases;
  final ValueChanged<List<Phase>> onChanged;
  final String start;
  final FlagState flags;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    void set(int i, Phase p, [String? field]) {
      if (field != null) flags.touch(field);
      onChanged([for (var j = 0; j < phases.length; j++) j == i ? p : phases[j]]);
    }

    void addPhase() {
      // "Then …": the part before needs a length first (a week, which the patient can change).
      final prev = [for (var j = 0; j < phases.length; j++) j == phases.length - 1 && phases[j].duration == null ? phases[j].copyWith(duration: const RxLength(7, 'day')) : phases[j]];
      onChanged([...prev, const Phase(slots: {'night': ''})]);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < phases.length; i++)
        _PhaseEditor(
          index: i,
          count: phases.length,
          phase: phases[i],
          flags: flags,
          isLast: i == phases.length - 1,
          onSet: (p, [f]) => set(i, p, f),
          onRemove: () => onChanged([...phases]..removeAt(i)),
        ),
      if (phases.length < 6) Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: addPhase, child: Text(t('rx.addPhase')))),
      SchedulePreview(phases: phases, start: start),
    ]);
  }
}

class _PhaseEditor extends ConsumerWidget {
  const _PhaseEditor({required this.index, required this.count, required this.phase, required this.flags, required this.isLast, required this.onSet, required this.onRemove});
  final int index, count;
  final Phase phase;
  final FlagState flags;
  final bool isLast;
  final void Function(Phase p, [String? field]) onSet;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final (daily, offsets) = ref.watch(timingProvider);
    final mode = phase.asNeeded ? 'asNeeded' : phase.times.isNotEmpty ? 'times' : 'slots';
    final scheme = Theme.of(context).colorScheme;

    void toggleSlot(String s) {
      final slots = {...phase.slots}, slotTimes = {...phase.slotTimes};
      if (slots.containsKey(s)) {
        slots.remove(s);
        slotTimes.remove(s);
      } else {
        slots[s] = '';
      }
      onSet(phase.copyWith(slots: slots, slotTimes: slotTimes), 'frequency');
    }

    final title = count > 1 ? (index == 0 ? t('rx.phaseFirst') : t('rx.phaseThen', {'n': index + 1})) : t('rx.when');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(border: Border.all(color: scheme.outlineVariant), borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(header: true, child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
        const SizedBox(height: 6),
        RxFlag(
          on: flags.flagged('frequency'),
          done: flags.checked('frequency'),
          onOk: () => flags.touch('frequency'),
          label: t('rx.field.frequency'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final m in const ['slots', 'times', 'asNeeded'])
                ChoiceChip(
                  label: Text(t('rx.mode.$m')),
                  selected: mode == m,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => onSet(
                    m == 'asNeeded'
                        ? phase.copyWith(asNeeded: true, times: const [], slots: const {}, slotTimes: const {})
                        : m == 'times'
                            ? phase.copyWith(asNeeded: false, slots: const {}, slotTimes: const {}, times: const ['08:00'])
                            : phase.copyWith(asNeeded: false, times: const [], slots: const {'morning': ''}),
                    'frequency',
                  ),
                ),
            ]),
            if (mode == 'slots')
              for (final s in rxSlots) _SlotRow(slot: s, phase: phase, daily: daily, offsets: offsets, lang: lang, onToggle: () => toggleSlot(s), onSet: onSet),
            if (mode == 'times') ...[
              for (var j = 0; j < phase.times.length; j++)
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.schedule),
                      label: Text(clock12(phase.times[j], lang)),
                      onPressed: () async {
                        final v = await pickTime(context, phase.times[j]);
                        if (v != null) onSet(phase.copyWith(times: [for (var k = 0; k < phase.times.length; k++) k == j ? v : phase.times[k]]), 'frequency');
                      },
                    ),
                  ),
                  if (phase.times.length > 1)
                    IconButton(tooltip: t('medicine.removeTime'), icon: const Icon(Icons.close), onPressed: () => onSet(phase.copyWith(times: [...phase.times]..removeAt(j)), 'frequency')),
                ]),
              if (phase.times.length < 6)
                Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => onSet(phase.copyWith(times: [...phase.times, '20:00']), 'frequency'), child: Text(t('medicine.addTime')))),
            ],
            if (mode == 'asNeeded') Padding(padding: const EdgeInsets.only(top: 8), child: Text(t('rx.asNeededHint'), style: Theme.of(context).textTheme.bodySmall)),
          ]),
        ),
        if (mode != 'asNeeded') ...[
          RxFlag(
            on: flags.flagged('meal'),
            done: flags.checked('meal'),
            onOk: () => flags.touch('meal'),
            label: t('rx.field.meal'),
            child: _Dropdown(
              label: t('rx.field.meal'),
              value: phase.meal,
              items: {for (final m in rxMeals) m: t('rx.meal.$m')},
              onChanged: (v) => onSet(phase.copyWith(meal: v), 'meal'),
            ),
          ),
          RxFlag(
            on: flags.flagged('weekday'),
            done: flags.checked('weekday'),
            onOk: () => flags.touch('weekday'),
            label: t('rx.field.weekday'),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _Dropdown(
                label: t('rx.repeat'),
                value: phase.repeat,
                items: {for (final r in rxRepeats) r: t('rx.repeatOpt.$r')},
                onChanged: (v) => onSet(phase.copyWith(repeat: v, weekday: v == 'weekly' ? (phase.weekday ?? 5) : null), 'frequency'),
              ),
              if (phase.repeat == 'weekly')
                _Dropdown(
                  label: t('rx.field.weekday'),
                  value: '${phase.weekday ?? 5}',
                  items: {for (var d = 0; d < 7; d++) '$d': weekdayName(d, lang)},
                  onChanged: (v) => onSet(phase.copyWith(weekday: int.parse(v)), 'weekday'),
                ),
            ]),
          ),
        ],
        RxFlag(
          on: flags.flagged('duration'),
          done: flags.checked('duration'),
          onOk: () => flags.touch('duration'),
          label: t('rx.field.duration'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (phase.duration != null)
              Row(children: [
                SizedBox(
                  width: 96,
                  child: _NumberField(
                    label: t('rx.durationNumber'),
                    value: phase.duration!.n,
                    min: 1,
                    max: 366,
                    onChanged: (n) => onSet(phase.copyWith(duration: RxLength(n, phase.duration!.unit)), 'duration'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Dropdown(
                    label: t('rx.durationUnit'),
                    value: phase.duration!.unit,
                    items: {for (final u in rxUnits) u: t('rx.unit.$u')},
                    onChanged: (v) => onSet(phase.copyWith(duration: RxLength(phase.duration!.n, v)), 'duration'),
                  ),
                ),
              ])
            else
              Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('${t('rx.field.duration')}: ${t('rx.continue')}')),
            if (isLast)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: phase.duration == null,
                title: Text(t('rx.continueNoEnd')),
                onChanged: (v) => onSet(phase.copyWith(duration: v == true ? null : const RxLength(7, 'day')), 'duration'),
              ),
          ]),
        ),
        if (count > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(style: TextButton.styleFrom(foregroundColor: MpColors.roseText(context)), onPressed: onRemove, child: Text(t('rx.removePhase'))),
          ),
      ]),
    );
  }
}

class _SlotRow extends ConsumerWidget {
  const _SlotRow({required this.slot, required this.phase, required this.daily, required this.offsets, required this.lang, required this.onToggle, required this.onSet});
  final String slot;
  final Phase phase;
  final DailyTimes daily;
  final MealOffsets offsets;
  final String lang;
  final VoidCallback onToggle;
  final void Function(Phase p, [String? field]) onSet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final on = phase.slots.containsKey(slot);
    final name = t('rx.slot.$slot');
    final time = phase.slotTimes[slot] ?? slotTime(slot, phase.meal, daily, offsets);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        value: on,
        title: Text(name),
        onChanged: (_) => onToggle(),
      ),
      if (on)
        Padding(
          padding: const EdgeInsets.only(left: 40, bottom: 6),
          child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            SizedBox(
              width: 170,
              child: RxTextBox(
                key: ValueKey('slotdose-$slot'),
                label: t('rx.slotDose', {'slot': name}),
                hint: t('rx.slotDosePlaceholder'),
                value: phase.slots[slot] ?? '',
                maxLength: 40,
                onChanged: (v) => onSet(phase.copyWith(slots: {...phase.slots, slot: v}), 'dose'),
              ),
            ),
            Semantics(
              label: t('rx.slotTime', {'slot': name}),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.schedule),
                label: Text(clock12(time, lang)),
                onPressed: () async {
                  final v = await pickTime(context, time);
                  if (v != null) onSet(phase.copyWith(slotTimes: {...phase.slotTimes, slot: v}));
                },
              ),
            ),
            if (phase.slotTimes.containsKey(slot))
              TextButton(onPressed: () => onSet(phase.copyWith(slotTimes: {...phase.slotTimes}..remove(slot))), child: Text(t('rx.useMyTimes'))),
          ]),
        ),
    ]);
  }
}

/// "Starts Sun, Dec 20 · 8:00 AM and 9:00 PM · for 7 days" and "14 reminders · last day …" — in plain words.
class SchedulePreview extends ConsumerWidget {
  const SchedulePreview({super.key, required this.phases, required this.start});
  final List<Phase> phases;
  final String start;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final (daily, offsets) = ref.watch(timingProvider);
    final lines = previewLines(phases, start, daily, offsets, t, lang);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: scheme.primaryContainer.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final l in lines.$1) Text(l),
          const SizedBox(height: 4),
          Text(lines.$2, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
        ]),
      ),
    );
  }
}

/// The preview's lines and its summary line (exposed for tests).
(List<String>, String) previewLines(List<Phase> phases, String start, DailyTimes daily, MealOffsets offsets, Translate t, String lang) {
  final ranges = phaseRanges(phases, start);
  final lines = <String>[];
  for (var i = 0; i < ranges.length; i++) {
    final r = ranges[i], p = r.phase;
    final times = phaseTimes(p, daily, offsets).map((x) => clock12(x, lang)).toList();
    final when = p.asNeeded ? t('rx.mode.asNeeded') : times.isNotEmpty ? listWords(times, lang) : '—';
    final repeat = p.repeat == 'daily' ? '' : p.repeat == 'alternate' ? t('rx.repeatOpt.alternate') : weekdayName(p.weekday ?? 0, lang);
    final length = r.end != null ? t('rx.forDays', {'count': daysBetween(r.start, r.end!) + 1}) : t('rx.continue');
    lines.add([i == 0 ? t('rx.startsOn', {'date': dayLabel(r.start, lang)}) : t('rx.thenFrom', {'date': dayLabel(r.start, lang)}), when, repeat, length].where((s) => s.isNotEmpty).join(' · '));
  }
  final count = reminderCount(phases, start, daily, offsets);
  final end = endOf(phases, start);
  final summary = count == null ? t('rx.noEnd') : [t('rx.reminders', {'count': count}), if (end != null) t('rx.lastDay', {'date': dayLabel(end, lang)})].join(' · ');
  return (lines, summary);
}

class _Dropdown extends StatelessWidget {
  const _Dropdown({required this.label, required this.value, required this.items, required this.onChanged});
  final String label, value;
  final Map<String, String> items;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: DropdownButtonFormField<String>(
          key: ValueKey(value), // follows a change made elsewhere
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: [for (final e in items.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) => v == null ? null : onChanged(v),
        ),
      );
}

/// A text box that keeps its own controller (so typing doesn't jump), updated when the value changes elsewhere.
class RxTextBox extends StatefulWidget {
  const RxTextBox({super.key, required this.label, required this.value, required this.onChanged, this.hint, this.maxLength});
  final String label, value;
  final String? hint;
  final int? maxLength;
  final ValueChanged<String> onChanged;
  @override
  State<RxTextBox> createState() => RxTextBoxState();
}

class RxTextBoxState extends State<RxTextBox> {
  late final _c = TextEditingController(text: widget.value);
  @override
  void didUpdateWidget(RxTextBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _c.text) _c.text = widget.value;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _c,
        maxLength: widget.maxLength,
        decoration: InputDecoration(labelText: widget.label, hintText: widget.hint, counterText: ''),
        onChanged: widget.onChanged,
      );
}

class _NumberField extends StatefulWidget {
  const _NumberField({required this.label, required this.value, required this.min, required this.max, required this.onChanged});
  final String label;
  final int value, min, max;
  final ValueChanged<int> onChanged;
  @override
  State<_NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<_NumberField> {
  late final _c = TextEditingController(text: '${widget.value}');
  @override
  void didUpdateWidget(_NumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (int.tryParse(_c.text) != widget.value && _c.text.isNotEmpty) _c.text = '${widget.value}';
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _c,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: widget.label),
        onChanged: (v) {
          final n = int.tryParse(v);
          if (n != null) widget.onChanged(n.clamp(widget.min, widget.max));
        },
      );
}
