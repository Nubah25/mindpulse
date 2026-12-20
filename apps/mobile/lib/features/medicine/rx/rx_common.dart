// Shared by the prescription screens: data, error wording, the "Please check this" highlight and the fixed line
// that what was read must be checked. Same words and rules as the web.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';

import '../../../core/i18n.dart';
import '../../../core/realtime.dart';
import '../../../core/session.dart';
import 'image_prep.dart';
import 'schedule.dart';

/// The patient's medicine settings (daily times, meal offsets, photos, scan consent).
final medicineSettingsProvider = FutureProvider<MedicineSettings>((ref) async {
  ref.watch(dataVersionProvider);
  ref.watch(sessionProvider.select((s) => s.valueOrNull?.id));
  return (await ref.read(apiProvider).medicine.getMedicineSettings())!;
});

/// The daily times and meal offsets in use (defaults until loaded).
final timingProvider = Provider<(DailyTimes, MealOffsets)>((ref) {
  final s = ref.watch(medicineSettingsProvider).valueOrNull;
  return s == null ? (DailyTimes.defaults, MealOffsets.defaults) : (DailyTimes.fromApi(s.dailyTimes), MealOffsets.fromApi(s.mealOffsets));
});

/// The patient's scanned prescriptions, newest first.
final scansProvider = FutureProvider<List<PrescriptionScan>>((ref) async {
  ref.watch(dataVersionProvider);
  ref.watch(sessionProvider.select((s) => s.valueOrNull?.id));
  return (await ref.read(apiProvider).medicine.listPrescriptionScans()) ?? const [];
});

/// The API's error code (`{"error":{"code":…}}`), if any.
String? apiErrorCode(Object e) {
  if (e is! ApiException) return null;
  try {
    final body = jsonDecode(e.message ?? '') as Map<String, dynamic>;
    return (body['error'] as Map<String, dynamic>?)?['code'] as String?;
  } catch (_) {
    return null;
  }
}

/// What to tell the patient: `rx.err.<code>` when there is one, otherwise the app's usual message.
String rxErrorText(Object e, Translate t) {
  final code = e is PrepError ? e.code : apiErrorCode(e);
  if (code != null) {
    final key = 'rx.err.$code';
    final s = t(key);
    if (s != key) return s;
  }
  return friendlyError(e, t);
}

/// Which fields the reader was unsure about, which the patient has looked at, and how to mark one looked at.
class FlagState {
  const FlagState({required this.flagged, required this.checked, required this.touch});
  final bool Function(String field) flagged;
  final bool Function(String field) checked;
  final void Function(String field) touch;
  static final none = FlagState(flagged: (_) => false, checked: (_) => true, touch: (_) {});
}

const amberLight = Color(0xFFFFF7E6);
const amberDark = Color(0xFF3A2E12);
const amberRing = Color(0xFFE0B341);

/// A highlighted field: text and an icon, never colour alone. "This is right" marks it looked at; changing the
/// field does too.
class RxFlag extends ConsumerWidget {
  const RxFlag({super.key, required this.on, required this.done, required this.onOk, required this.label, required this.child});
  final bool on, done;
  final VoidCallback onOk;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!on) return child;
    final t = ref.watch(tProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: done ? null : (dark ? amberDark : amberLight),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: done ? scheme.primary.withValues(alpha: 0.5) : amberRing, width: 2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 4, children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(done ? Icons.check_circle_outline : Icons.warning_amber_rounded, size: 20, color: done ? scheme.primary : (dark ? amberRing : const Color(0xFF8A5A00))),
            const SizedBox(width: 6),
            Flexible(child: Text(done ? t('rx.checked', {'field': label}) : t('rx.pleaseCheck', {'field': label}), style: const TextStyle(fontWeight: FontWeight.w600))),
          ]),
          if (!done)
            Semantics(
              button: true,
              label: t('rx.thisIsRightFor', {'field': label}),
              excludeSemantics: true,
              child: OutlinedButton(onPressed: onOk, style: OutlinedButton.styleFrom(minimumSize: const Size(48, 44)), child: Text(t('rx.thisIsRight'))),
            ),
        ]),
        const SizedBox(height: 6),
        child,
      ]),
    );
  }
}

/// "MindPulse read this from your photo. Please check it matches…" — on the review and on a saved prescription.
class RxDisclaimer extends ConsumerWidget {
  const RxDisclaimer({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(16)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline, size: 20, color: scheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(child: Text(ref.watch(tProvider)('rx.disclaimer'), style: TextStyle(color: scheme.onSurfaceVariant))),
      ]),
    );
  }
}

/// A section heading read out as a heading.
class RxHeading extends StatelessWidget {
  const RxHeading(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6),
        // Wraps under the heading on a narrow phone or with large text.
        child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 4, children: [
          Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Picks a time with the phone's clock dialog (12-hour where the phone uses it). Returns HH:MM or null.
Future<String?> pickTime(BuildContext context, String current) async {
  final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: int.parse(current.substring(0, 2)), minute: int.parse(current.substring(3, 5))));
  if (picked == null) return null;
  return '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
}

/// Picks a date. Returns YYYY-MM-DD or null.
Future<String?> pickDate(BuildContext context, String? current, {String? last}) async {
  final now = DateTime.now();
  DateTime parse(String s) => DateTime(int.parse(s.substring(0, 4)), int.parse(s.substring(5, 7)), int.parse(s.substring(8, 10)));
  final lastDay = last == null ? DateTime(now.year + 2) : parse(last);
  var initial = current == null ? now : parse(current);
  if (initial.isAfter(lastDay)) initial = lastDay;
  final picked = await showDatePicker(context: context, initialDate: initial, firstDate: DateTime(now.year - 2), lastDate: lastDay);
  return picked == null ? null : ymdOf(picked);
}

/// Set when a scan screen asks the Medicine screen to open "add a medicine by hand".
final manualAddRequestedProvider = StateProvider<bool>((_) => false);

/// Back to the Medicine screen (it is under the scan screens), optionally opening manual entry there.
void backToMedicine(BuildContext context, WidgetRef ref, {bool manual = false}) {
  if (manual) ref.read(manualAddRequestedProvider.notifier).state = true;
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(manual ? '/medicine?add=manual' : '/medicine');
  }
}
