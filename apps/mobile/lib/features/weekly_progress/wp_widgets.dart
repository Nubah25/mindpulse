import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../medicine/dose_notifications.dart';
import '../medicine/medicine_screen.dart';
import 'wp_api.dart';
import 'wp_logic.dart';

/// Keeps the phone's Weekly Progress reminder (and its one nudge) in step with the server: scheduled on
/// the phone itself, so it arrives even without server push. Done this week, or push off → nothing.
final weeklyReminderSyncProvider = FutureProvider<void>((ref) async {
  if (ref.watch(sessionProvider).valueOrNull == null) return;
  try {
    await ref.watch(doseReminderSyncProvider.future); // sets up the notification plugin
  } catch (_) {}
  final status = await ref.watch(wpStatusProvider.future);
  await syncWeeklyReminder(ref.read(doseNotifierProvider), status, ref.read(tProvider), DateTime.now());
});

/// Schedule this cycle's reminder and nudge on the phone (or cancel them when push is off).
Future<void> syncWeeklyReminder(DoseNotifier notifier, WpStatus status, Translate t, DateTime now) async {
  if (!status.reminder.pushEnabled) return notifier.cancelWeekly();
  tzdata.initializeTimeZones();
  tz.Location loc;
  try {
    loc = tz.getLocation(status.reminder.timezone);
  } catch (_) {
    loc = tz.getLocation('Asia/Dhaka');
  }
  final plan = phoneSchedule(dueSince: status.dueSince ?? status.nextDueAt, now: now, loc: loc, day: status.reminder.day, time: status.reminder.time);
  await notifier.scheduleWeekly(
    reminder: plan.reminder == null ? null : WeeklyNote(plan.reminder!, t('weeklyProgress.notification.title'), t('weeklyProgress.notification.body')),
    nudge: plan.nudge == null ? null : WeeklyNote(plan.nudge!, t('weeklyProgress.notification.title'), t('weeklyProgress.notification.nudge')),
  );
}

/// "Your week in 5 questions" — at the top of Home while it's due.
class WeeklyProgressCard extends ConsumerWidget {
  const WeeklyProgressCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final status = ref.watch(wpStatusProvider).valueOrNull;
    if (status == null || !status.due) return const SizedBox.shrink();
    return Card(
      color: MpColors.sageLight,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.event_available_outlined, color: MpColors.sage),
            const SizedBox(width: 8),
            Expanded(child: Text(t('weeklyProgress.card.title'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: Color(0xFF1F2A2E)))),
          ]),
          const SizedBox(height: 4),
          Text(t('weeklyProgress.card.body'), style: const TextStyle(color: Color(0xFF1F2A2E))),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(onPressed: () => context.push('/weekly-progress/start'), child: Text(t('weeklyProgress.card.start'))),
          ),
        ]),
      ),
    );
  }
}

String hhmm(TimeOfDay x) => '${x.hour.toString().padLeft(2, '0')}:${x.minute.toString().padLeft(2, '0')}';
TimeOfDay parseHhmm(String s) {
  final p = s.split(':').map(int.parse).toList();
  return TimeOfDay(hour: p[0], minute: p[1]);
}

/// Day + time pickers for the weekly reminder (used in the one-time sheet, Settings and sign-up).
class ReminderPicker extends ConsumerWidget {
  const ReminderPicker({super.key, required this.day, required this.time, required this.onDay, required this.onTime});
  final int day;
  final TimeOfDay time;
  final ValueChanged<int> onDay;
  final ValueChanged<TimeOfDay> onTime;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    return Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
      DropdownMenu<int>(
        key: ValueKey(t('weeklyProgress.days.0')), // it keeps the text it first showed: start again when the language changes
        initialSelection: day,
        label: Text(t('weeklyProgress.reminder.day')),
        onSelected: (v) => v == null ? null : onDay(v),
        dropdownMenuEntries: [for (var i = 0; i < 7; i++) DropdownMenuEntry(value: i, label: t('weeklyProgress.days.$i'))],
      ),
      OutlinedButton.icon(
        icon: const Icon(Icons.schedule),
        label: Text('${t('weeklyProgress.reminder.time')}: ${time.format(context)}'),
        onPressed: () async {
          final picked = await showTimePicker(context: context, initialTime: time);
          if (picked != null) onTime(picked);
        },
      ),
    ]);
  }
}

/// Existing users, once: "Check-ins are now Weekly Progress — just 5 questions once a week."
Future<void> showWeeklyIntroSheet(BuildContext context, WidgetRef ref, WpStatus status) => showModalBottomSheet<void>(
      context: context,
      // In the tab area, so the top bar's Get Support stays visible and tappable above it.
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _WeeklyIntroSheet(status: status),
    );

class _WeeklyIntroSheet extends ConsumerStatefulWidget {
  const _WeeklyIntroSheet({required this.status});
  final WpStatus status;
  @override
  ConsumerState<_WeeklyIntroSheet> createState() => _WeeklyIntroSheetState();
}

class _WeeklyIntroSheetState extends ConsumerState<_WeeklyIntroSheet> {
  late int day = widget.status.reminder.day;
  late TimeOfDay time = parseHhmm(widget.status.reminder.time);
  bool busy = false;
  String? error;

  Future<void> _close({required bool save}) async {
    final t = ref.read(tProvider);
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref.read(wpRepoProvider).saveReminder(day: save ? day : null, time: save ? hhmm(time) : null, introSeen: true);
    } catch (e) {
      debugPrint('MindPulse: the weekly reminder was not saved (${e is ApiException ? e.code : e.runtimeType})');
      if (!mounted) return;
      // "Later" may always close; a time that was not saved stays on screen to try again.
      if (save) {
        setState(() {
          busy = false;
          error = friendlyError(e, t);
        });
        return;
      }
    }
    if (!mounted) return; // already closed by hand: popping now would close the page below
    ref.invalidate(wpStatusProvider);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + sheetBottomInset(context)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.event_available_outlined, size: 40, color: MpColors.sage),
        const SizedBox(height: 8),
        Text(t('weeklyProgress.intro_sheet.title'), style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(t('weeklyProgress.intro_sheet.body'), textAlign: TextAlign.center),
        const SizedBox(height: 16),
        ReminderPicker(day: day, time: time, onDay: (v) => setState(() => day = v), onTime: (v) => setState(() => time = v)),
        const SizedBox(height: 16),
        if (error != null) ...[ErrorBanner(error!), const SizedBox(height: 12)],
        FilledButton(onPressed: busy ? null : () => _close(save: true), child: Text(t('weeklyProgress.intro_sheet.save'))),
        TextButton(onPressed: busy ? null : () => _close(save: false), child: Text(t('weeklyProgress.intro_sheet.later'))),
      ]),
    );
  }
}

/// Settings → Weekly Progress: day, time, push on/off.
class WeeklyReminderSettings extends ConsumerStatefulWidget {
  const WeeklyReminderSettings({super.key});
  @override
  ConsumerState<WeeklyReminderSettings> createState() => _WeeklyReminderSettingsState();
}

class _WeeklyReminderSettingsState extends ConsumerState<WeeklyReminderSettings> {
  WpReminder? r;
  String? note;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    setState(() => failed = false);
    ref.read(wpRepoProvider).reminder().then((v) {
      if (mounted) setState(() => r = v);
    }).catchError((Object _) {
      if (mounted) setState(() => failed = true); // never a spinner forever
    });
  }

  Future<void> _save({int? day, String? time, bool? push}) async {
    final t = ref.read(tProvider);
    try {
      final v = await ref.read(wpRepoProvider).saveReminder(day: day, time: time, pushEnabled: push);
      ref.invalidate(wpStatusProvider);
      if (mounted) {
        setState(() {
          r = v;
          note = t('weeklyProgress.reminder.saved');
        });
      }
    } catch (e) {
      if (mounted) setState(() => note = friendlyError(e, t));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final v = r;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t('weeklyProgress.reminder.title'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 8),
          if (v == null && failed)
            Row(children: [
              Expanded(child: Text(t('common.error'))),
              TextButton(onPressed: _load, child: Text(t('weeklyProgress.retry'))),
            ])
          else if (v == null)
            const LinearProgressIndicator()
          else ...[
            ReminderPicker(day: v.day, time: parseHhmm(v.time), onDay: (d) => _save(day: d), onTime: (x) => _save(time: hhmm(x))),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(t('weeklyProgress.reminder.push')),
              subtitle: v.pushEnabled ? null : Text(t('weeklyProgress.reminder.pushOff')),
              value: v.pushEnabled,
              onChanged: (on) => _save(push: on),
            ),
          ],
          if (note != null) Text(note!, style: Theme.of(context).textTheme.bodySmall),
        ]),
      ),
    );
  }
}

/// Always visible on every result screen (§6.4), with a link to Emergency Support.
class WpDisclaimer extends ConsumerWidget {
  const WpDisclaimer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(t('weeklyProgress.disclaimer'))),
          ]),
          TextButton(onPressed: () => context.push('/support'), child: Text(t('weeklyProgress.supportLink'))),
        ]),
      ),
    );
  }
}
