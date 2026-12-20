import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindpulse_api/api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// A tap on Taken / Skipped in a dose notification. `time` is the dose's local HH:mm.
typedef DoseAction = Future<void> Function(String prescriptionId, String time, String status);

/// "Stopped" tapped on a "Still taking …?" prompt.
typedef StopAction = Future<void> Function(String prescriptionId);

/// Opens a screen when a notification is tapped (set by the app once its router exists).
void Function(String route)? onNotificationRoute;

/// Weekly Progress notifications use fixed ids (one reminder + one nudge per cycle, never stacking).
/// Notification accent: the brand colour (assets/brand/brand.json "primary"). The small icon is
/// res/drawable*/ic_stat_mindpulse, the white MindPulse mark.
const _brand = Color(0xFF2F6F6A);

const wpReminderId = 7700001;
const wpNudgeId = 7700002;
const wpPayload = 'weekly_progress';

/// "Open MindPulse to keep your reminders coming", after the last dose the phone has scheduled.
const keepRemindersId = 7700003;

/// Opens the Medicines screen (several medicines at once, "Last day … tomorrow", a prompt tapped).
const medicinePayload = 'medicine';
const _stillPrefix = 'still|';

/// Where tapping a notification leads (null = stay put; dose buttons are handled separately).
/// A Weekly Progress reminder or nudge opens question 1 directly.
String? routeForNotification(String? payload) {
  if (payload == wpPayload) return '/weekly-progress/start';
  if (payload == medicinePayload || (payload ?? '').startsWith(_stillPrefix)) return '/medicine';
  return null;
}

/// Tap (app running) or launch (app closed) from a notification: deep-link if it has a route.
void openFromNotification(String? payload) {
  final route = routeForNotification(payload);
  if (route != null) onNotificationRoute?.call(route);
}

/// One notification response, the same whether the app was running or was opened by it.
void handleNotification(NotificationResponse r, DoseAction onAction, {StopAction? onStop}) {
  final payload = r.payload ?? '';
  if (payload.startsWith(_stillPrefix) && r.actionId != null) {
    // "Still taking …?": Yes changes nothing; Stopped stops its reminders.
    if (r.actionId == 'stopped') onStop?.call(payload.substring(_stillPrefix.length));
    return;
  }
  if (routeForNotification(r.payload) != null) return openFromNotification(r.payload); // straight to question 1
  final parts = (r.payload ?? '').split('|');
  final status = r.actionId;
  if (parts.length == 2 && (status == 'taken' || status == 'skipped')) onAction(parts[0], parts[1], status!);
}

/// The calendar day (yyyy-MM-dd) of [at] where the person is.
String dayIn(String timezone, DateTime at) => tz.TZDateTime.from(at, locationFor(timezone)).toIso8601String().substring(0, 10);

tz.Location locationFor(String name) {
  if (!tz.timeZoneDatabase.isInitialized) tzdata.initializeTimeZones();
  try {
    return tz.getLocation(name);
  } catch (_) {
    return tz.getLocation('Asia/Dhaka');
  }
}

/// The words in medicine notifications, in the app's language.
class DoseLabels {
  const DoseLabels({
    required this.taken,
    required this.skip,
    required this.group,
    required this.lastDay,
    required this.stillTaking,
    required this.yes,
    required this.stopped,
    required this.keepTitle,
    required this.keepBody,
    required this.meals,
  });
  final String taken, skip, group, yes, stopped, keepTitle, keepBody;
  final String Function(String name) lastDay, stillTaking;
  /// before / after / with / empty → words; "none" says nothing.
  final Map<String, String> meals;

  factory DoseLabels.from(String Function(String key, [Map<String, Object?> params]) t) => DoseLabels(
        taken: t('medicine.taken'),
        skip: t('medicine.skip'),
        group: t('medicine.notify.group'),
        lastDay: (n) => t('medicine.notify.lastDay', {'name': n}),
        stillTaking: (n) => t('medicine.notify.stillTaking', {'name': n}),
        yes: t('medicine.notify.yes'),
        stopped: t('medicine.notify.stopped'),
        keepTitle: t('medicine.notify.keepTitle'),
        keepBody: t('medicine.notify.keepBody'),
        meals: {for (final m in const ['before', 'after', 'with', 'empty']) m: t('medicine.meal.$m')},
      );
}

/// One notification the phone will show.
class PlannedNote {
  const PlannedNote({required this.id, required this.at, required this.title, required this.body, required this.payload, this.actions = const []});
  final int id;
  final DateTime at;
  final String title, body, payload;
  /// (action id, label): taken / skipped on a single dose, yes / stopped on "Still taking …?".
  final List<(String, String)> actions;
}

/// "1 tablet · after food · শোবার আগে": the dose and instructions as written, nothing added or worked out.
String doseLine(ScheduledDose d, DoseLabels l) =>
    [d.doseText, l.meals[d.meal.toJson()] ?? '', d.instructionsText ?? ''].where((s) => s.trim().isNotEmpty).join(' · ');

/// Every notification for the doses and prompts ahead. One medicine at a time → its name, dose and Taken / Skipped;
/// several at the same minute → one notification listing them (answered in the app).
List<PlannedNote> planDoseNotes(MedicineSchedule s, DoseLabels l) {
  final out = <PlannedNote>[];
  for (final g in s.doseTimes) {
    if (g.doses.length == 1) {
      final d = g.doses.single;
      out.add(PlannedNote(
        id: notificationId(d.prescriptionId, g.at.toUtc().toIso8601String()),
        at: g.at,
        title: d.name,
        body: doseLine(d, l),
        payload: '${d.prescriptionId}|${g.time}',
        actions: [('taken', l.taken), ('skipped', l.skip)],
      ));
    } else {
      out.add(PlannedNote(
        id: notificationId('group', g.at.toUtc().toIso8601String()),
        at: g.at,
        title: l.group,
        body: g.doses.map((d) => doseLine(d, l).isEmpty ? d.name : '${d.name}: ${doseLine(d, l)}').join('\n'),
        payload: medicinePayload,
      ));
    }
  }
  for (final p in s.prompts) {
    final still = p.kind == MedicinePromptKindEnum.stillTaking;
    out.add(PlannedNote(
      id: notificationId('${p.kind.toJson()}|${p.prescriptionId}', p.at.toUtc().toIso8601String()),
      at: p.at,
      title: still ? l.stillTaking(p.name) : l.lastDay(p.name),
      body: '',
      payload: still ? '$_stillPrefix${p.prescriptionId}' : medicinePayload,
      actions: still ? [('yes', l.yes), ('stopped', l.stopped)] : const [],
    ));
  }
  // The phone only knows the next few weeks: if the app isn't opened before then, say so rather than go quiet.
  if (s.doseTimes.isNotEmpty) {
    out.add(PlannedNote(id: keepRemindersId, at: s.doseTimes.last.at.add(const Duration(hours: 1)), title: l.keepTitle, body: l.keepBody, payload: medicinePayload));
  }
  return out;
}

/// One Weekly Progress notification to schedule on the phone.
class WeeklyNote {
  WeeklyNote(this.at, this.title, this.body);
  final DateTime at;
  final String title, body;
}

/// Dose reminders scheduled on the phone itself (spec §7.6), one by one from the server's dose list
/// (GET /medicine/schedule): exact days, course ends, several medicines at once, "Still taking …?". They work
/// offline and on any hosting, and Taken / Skipped is logged to the API. Server push (FCM) is a second channel.
abstract class DoseNotifier {
  Future<void> init(DoseAction onAction, {StopAction? onStop});
  /// Replace every scheduled medicine notification with these.
  Future<void> sync(MedicineSchedule schedule, DoseLabels labels);
  /// Cancel every scheduled reminder (sign-out / delete my data).
  Future<void> clear();
  /// Replace the Weekly Progress reminder and nudge (null = none) for this cycle.
  Future<void> scheduleWeekly({WeeklyNote? reminder, WeeklyNote? nudge});
  /// Cancel the Weekly Progress reminder and nudge (done this week, or push turned off).
  Future<void> cancelWeekly();
}

/// Used on the web and in tests.
class NoopDoseNotifier implements DoseNotifier {
  final synced = <List<PlannedNote>>[];
  @override
  Future<void> init(DoseAction onAction, {StopAction? onStop}) async {}
  @override
  Future<void> sync(MedicineSchedule schedule, DoseLabels labels) async => synced.add(planDoseNotes(schedule, labels));
  bool cleared = false;
  @override
  Future<void> clear() async => cleared = true;
  final weekly = <({WeeklyNote? reminder, WeeklyNote? nudge})>[];
  int weeklyCancelled = 0;
  @override
  Future<void> scheduleWeekly({WeeklyNote? reminder, WeeklyNote? nudge}) async => weekly.add((reminder: reminder, nudge: nudge));
  @override
  Future<void> cancelWeekly() async => weeklyCancelled++;
}

class LocalDoseNotifier implements DoseNotifier {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  static const _channel = 'medicine';
  static const _category = 'MEDICINE';
  static const _stillCategory = 'MEDICINE_STILL';

  @override
  Future<void> init(DoseAction onAction, {StopAction? onStop}) async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('@drawable/ic_stat_mindpulse'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          notificationCategories: [
            DarwinNotificationCategory(_category, actions: [
              DarwinNotificationAction.plain('taken', 'Taken', options: {DarwinNotificationActionOption.foreground}),
              DarwinNotificationAction.plain('skipped', 'Skipped', options: {DarwinNotificationActionOption.foreground}),
            ]),
            DarwinNotificationCategory(_stillCategory, actions: [
              DarwinNotificationAction.plain('yes', 'Yes'),
              DarwinNotificationAction.plain('stopped', 'Stopped', options: {DarwinNotificationActionOption.foreground}),
            ]),
          ],
        ),
      ),
      onDidReceiveNotificationResponse: (r) => handleNotification(r, onAction, onStop: onStop),
    );
    _ready = true;
    // Opened by tapping a Weekly Progress notification while the app was closed. (Taken / Skipped that opened the
    // app arrive above: the plugin hands them over when it starts.)
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) openFromNotification(launch?.notificationResponse?.payload);
  }

  @override
  Future<void> sync(MedicineSchedule schedule, DoseLabels labels) async {
    if (!_ready) return;
    final notes = planDoseNotes(schedule, labels);
    if (notes.isNotEmpty) {
      await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
      await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, sound: true);
    }
    // Replace only the medicine notifications — never the Weekly Progress ones.
    for (final p in await _plugin.pendingNotificationRequests()) {
      if (p.id != wpReminderId && p.id != wpNudgeId) await _plugin.cancel(id: p.id);
    }
    final now = DateTime.now();
    for (final n in notes) {
      if (!n.at.isAfter(now)) continue;
      final still = n.payload.startsWith(_stillPrefix);
      await _plugin.zonedSchedule(
        id: n.id,
        scheduledDate: tz.TZDateTime.from(n.at, tz.UTC),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channel, 'Medicine reminders',
            channelDescription: 'Reminders for the medicines you added',
            importance: Importance.high,
            priority: Priority.high,
            icon: 'ic_stat_mindpulse',
            color: _brand,
            styleInformation: n.body.contains('\n') ? BigTextStyleInformation(n.body) : null,
            actions: [for (final (id, label) in n.actions) AndroidNotificationAction(id, label, showsUserInterface: id != 'yes', cancelNotification: true)],
          ),
          iOS: DarwinNotificationDetails(categoryIdentifier: n.actions.isEmpty ? null : (still ? _stillCategory : _category)),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: n.title,
        body: n.body,
        payload: n.payload,
      );
    }
  }

  @override
  Future<void> clear() async {
    if (_ready) await _plugin.cancelAll();
  }

  @override
  Future<void> scheduleWeekly({WeeklyNote? reminder, WeeklyNote? nudge}) async {
    if (!_ready) return;
    await cancelWeekly();
    if (reminder == null && nudge == null) return;
    await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, sound: true);
    const details = NotificationDetails(
      android: AndroidNotificationDetails('weekly_progress', 'Weekly Progress', channelDescription: 'Your weekly 5-question reminder', icon: 'ic_stat_mindpulse', color: _brand),
      iOS: DarwinNotificationDetails(),
    );
    for (final (id, note) in [(wpReminderId, reminder), (wpNudgeId, nudge)]) {
      if (note == null) continue;
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: tz.TZDateTime.from(note.at, tz.UTC),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: note.title,
        body: note.body,
        payload: wpPayload,
      );
    }
  }

  @override
  Future<void> cancelWeekly() async {
    if (!_ready) return;
    await _plugin.cancel(id: wpReminderId);
    await _plugin.cancel(id: wpNudgeId);
  }
}

/// Stable 31-bit id per (prescription, time), so re-syncing replaces rather than duplicates.
int notificationId(String prescriptionId, String time) {
  var h = 17;
  for (final c in '$prescriptionId|$time'.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return h == wpReminderId || h == wpNudgeId ? h + 3 : h; // never collide with Weekly Progress
}

final doseNotifierProvider = Provider<DoseNotifier>((_) => kIsWeb ? NoopDoseNotifier() : LocalDoseNotifier());
