import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindpulse_api/api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// A tap on Taken / Skipped in a dose notification. `time` is the dose's local HH:mm.
typedef DoseAction = Future<void> Function(String prescriptionId, String time, String status);

/// Dose reminders scheduled on the phone itself (spec §7.6). They repeat daily at each reminder
/// time, work offline and on any hosting, and carry Taken / Skipped buttons that are logged to the
/// API. Server push (FCM) is a second channel when it's configured.
abstract class DoseNotifier {
  Future<void> init(DoseAction onAction);
  /// Replace every scheduled reminder with these prescriptions' times, in the person's time zone.
  Future<void> sync(List<Prescription> prescriptions, String timezone, {required String takenLabel, required String skipLabel});
  /// Cancel every scheduled reminder (sign-out / delete my data).
  Future<void> clear();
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
        android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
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
      onDidReceiveNotificationResponse: (r) {
        final parts = (r.payload ?? '').split('|');
        final status = r.actionId;
        if (parts.length == 2 && (status == 'taken' || status == 'skipped')) onAction(parts[0], parts[1], status!);
      },
    );
    _ready = true;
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
    await _plugin.cancelAll();
    final location = _location(timezone);
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channel, 'Medicine reminders',
        channelDescription: 'Reminders for the medicines you added',
        importance: Importance.high,
        priority: Priority.high,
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

  tz.Location _location(String name) {
    try {
      return tz.getLocation(name);
    } catch (_) {
      return tz.getLocation('Asia/Dhaka');
    }
  }
}

/// Stable 31-bit id per (prescription, time), so re-syncing replaces rather than duplicates.
int notificationId(String prescriptionId, String time) {
  var h = 17;
  for (final c in '$prescriptionId|$time'.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return h;
}

final doseNotifierProvider = Provider<DoseNotifier>((_) => kIsWeb ? NoopDoseNotifier() : LocalDoseNotifier());
