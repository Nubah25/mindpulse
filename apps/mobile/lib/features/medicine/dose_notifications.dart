import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindpulse_api/api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// A tap on Taken / Skipped in a dose notification. `time` is the dose's local HH:mm.
typedef DoseAction = Future<void> Function(String prescriptionId, String time, String status);

/// Opens a screen when a notification is tapped (set by the app once its router exists).
void Function(String route)? onNotificationRoute;

/// Weekly Progress notifications use fixed ids (one reminder + one nudge per cycle, never stacking).
/// Notification accent: the brand colour (assets/brand/brand.json "primary"). The small icon is
/// res/drawable*/ic_stat_mindpulse, the white MindPulse mark.
const _brand = Color(0xFF2F6F6A);

const wpReminderId = 7700001;
const wpNudgeId = 7700002;
const wpPayload = 'weekly_progress';

/// Where tapping a notification leads (null = stay put; dose buttons are handled separately).
/// A Weekly Progress reminder or nudge opens question 1 directly.
String? routeForNotification(String? payload) => payload == wpPayload ? '/weekly-progress/start' : null;

/// Tap (app running) or launch (app closed) from a notification: deep-link if it has a route.
void openFromNotification(String? payload) {
  final route = routeForNotification(payload);
  if (route != null) onNotificationRoute?.call(route);
}

/// One notification response, the same whether the app was running or was opened by it.
void handleNotification(NotificationResponse r, DoseAction onAction) {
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

/// One Weekly Progress notification to schedule on the phone.
class WeeklyNote {
  WeeklyNote(this.at, this.title, this.body);
  final DateTime at;
  final String title, body;
}

/// Dose reminders scheduled on the phone itself (spec §7.6). They repeat daily at each reminder
/// time, work offline and on any hosting, and carry Taken / Skipped buttons that are logged to the
/// API. Server push (FCM) is a second channel when it's configured.
abstract class DoseNotifier {
  Future<void> init(DoseAction onAction);
  /// Replace every scheduled reminder with these prescriptions' times, in the person's time zone.
  Future<void> sync(List<Prescription> prescriptions, String timezone, {required String takenLabel, required String skipLabel});
  /// Cancel every scheduled reminder (sign-out / delete my data).
  Future<void> clear();
  /// Replace the Weekly Progress reminder and nudge (null = none) for this cycle.
  Future<void> scheduleWeekly({WeeklyNote? reminder, WeeklyNote? nudge});
  /// Cancel the Weekly Progress reminder and nudge (done this week, or push turned off).
  Future<void> cancelWeekly();
}

/// Used on the web and in tests.
class NoopDoseNotifier implements DoseNotifier {
  final synced = <List<Prescription>>[];
  @override
  Future<void> init(DoseAction onAction) async {}
  @override
  Future<void> sync(List<Prescription> prescriptions, String timezone, {required String takenLabel, required String skipLabel}) async =>
      synced.add(prescriptions);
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

  @override
  Future<void> init(DoseAction onAction) async {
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
          ],
        ),
      ),
      onDidReceiveNotificationResponse: (r) => handleNotification(r, onAction),
    );
    _ready = true;
    // Opened by tapping a Weekly Progress notification while the app was closed. (Taken / Skipped that opened the
    // app arrive above: the plugin hands them over when it starts.)
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) openFromNotification(launch?.notificationResponse?.payload);
  }

  @override
  Future<void> sync(List<Prescription> prescriptions, String timezone, {required String takenLabel, required String skipLabel}) async {
    if (!_ready) return;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (prescriptions.isNotEmpty) {
      await android?.requestNotificationsPermission();
      await ios?.requestPermissions(alert: true, sound: true);
    }
    // Replace only the dose reminders — never the Weekly Progress ones.
    for (final p in await _plugin.pendingNotificationRequests()) {
      if (p.id != wpReminderId && p.id != wpNudgeId) await _plugin.cancel(id: p.id);
    }
    final location = locationFor(timezone);
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channel, 'Medicine reminders',
        channelDescription: 'Reminders for the medicines you added',
        importance: Importance.high,
        priority: Priority.high,
        icon: 'ic_stat_mindpulse',
        color: _brand,
        actions: [
          AndroidNotificationAction('taken', takenLabel, showsUserInterface: true),
          AndroidNotificationAction('skipped', skipLabel, showsUserInterface: true),
        ],
      ),
      iOS: const DarwinNotificationDetails(categoryIdentifier: _category),
    );
    for (final p in prescriptions) {
      for (final time in p.times) {
        final hm = time.split(':').map(int.parse).toList();
        final now = tz.TZDateTime.now(location);
        var at = tz.TZDateTime(location, now.year, now.month, now.day, hm[0], hm[1]);
        if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
        await _plugin.zonedSchedule(
          id: notificationId(p.id, time),
          scheduledDate: at,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: p.name,
          body: [if (p.doseText.isNotEmpty) p.doseText, if (p.note != null && p.note!.isNotEmpty) p.note!].join(' · '),
          payload: '${p.id}|$time',
          matchDateTimeComponents: DateTimeComponents.time, // every day at this time
        );
      }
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
