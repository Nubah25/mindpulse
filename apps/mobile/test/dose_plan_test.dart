import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_api/api.dart';
import 'package:mindpulse/features/medicine/dose_notifications.dart';

/// The phone's medicine notifications, planned from the server's dose list (GET /medicine/schedule).
void main() {
  final labels = DoseLabels(
    taken: 'Taken',
    skip: 'Skip',
    group: 'Time for your medicines',
    lastDay: (n) => 'Last day of $n tomorrow',
    stillTaking: (n) => 'Still taking $n?',
    yes: 'Yes',
    stopped: 'Stopped',
    keepTitle: 'Keep your medicine reminders coming',
    keepBody: 'Open MindPulse so your reminders carry on.',
    meals: const {'before': 'before food', 'after': 'after food', 'with': 'with food', 'empty': 'on an empty stomach'},
  );

  Map<String, dynamic> dose(String id, String name, String doseText, {String meal = 'none', String? instructions}) =>
      {'prescriptionId': id, 'name': name, 'doseText': doseText, 'meal': meal, 'form': null, 'strengthText': null, 'instructionsText': instructions};

  final schedule = MedicineSchedule.fromJson({
    'timezone': 'Asia/Dhaka',
    'from': '2026-12-20',
    'to': '2026-12-21',
    'doseTimes': [
      {'at': '2026-12-20T02:15:00.000Z', 'date': '2026-12-20', 'time': '08:15', 'doses': [dose('rx-a', 'Tab. A', '1', meal: 'after')]},
      {
        'at': '2026-12-20T15:00:00.000Z', 'date': '2026-12-20', 'time': '21:00',
        'doses': [dose('rx-a', 'Tab. A', '1', instructions: 'শোবার আগে'), dose('rx-b', 'Tab. B', '½')],
      },
    ],
    'prompts': [
      {'kind': 'last_day_tomorrow', 'prescriptionId': 'rx-a', 'name': 'Tab. A', 'date': '2026-12-21', 'time': '10:00', 'at': '2026-12-21T04:00:00.000Z'},
      {'kind': 'still_taking', 'prescriptionId': 'rx-b', 'name': 'Tab. B', 'date': '2026-12-21', 'time': '10:00', 'at': '2026-12-21T04:00:00.000Z'},
    ],
  })!;

  test('one medicine: its name, the dose as written with the meal, and Taken / Skip', () {
    final n = planDoseNotes(schedule, labels).first;
    expect(n.title, 'Tab. A');
    expect(n.body, '1 · after food');
    expect(n.payload, 'rx-a|08:15'); // answered for that dose, as before
    expect(n.actions.map((a) => a.$1), ['taken', 'skipped']);
    expect(n.at, DateTime.utc(2026, 12, 20, 2, 15));
  });

  test('several at the same minute: one notification listing them, opening the Medicines screen', () {
    final n = planDoseNotes(schedule, labels)[1];
    expect(n.title, 'Time for your medicines');
    expect(n.body, 'Tab. A: 1 · শোবার আগে\nTab. B: ½');
    expect(n.payload, medicinePayload);
    expect(n.actions, isEmpty);
    expect(routeForNotification(n.payload), '/medicine');
  });

  test('“Last day … tomorrow”, “Still taking …?” with Yes / Stopped, and a last note to open the app', () {
    final notes = planDoseNotes(schedule, labels);
    expect(notes.map((n) => n.title).skip(2), [
      'Last day of Tab. A tomorrow',
      'Still taking Tab. B?',
      'Keep your medicine reminders coming',
    ]);
    expect(notes[3].actions.map((a) => a.$1), ['yes', 'stopped']);
    expect(notes.last.id, keepRemindersId);
    expect(notes.last.at, DateTime.utc(2026, 12, 20, 16));
    expect(notes.map((n) => n.id).toSet(), hasLength(notes.length)); // no two replace each other
    expect(notes.map((n) => n.id), isNot(contains(anyOf(wpReminderId, wpNudgeId))));
  });

  test('nothing ahead: nothing scheduled, not even the “open the app” note', () {
    expect(planDoseNotes(MedicineSchedule.fromJson({'timezone': 'Asia/Dhaka', 'from': '2026-12-20', 'to': '2026-12-21', 'doseTimes': [], 'prompts': []})!, labels), isEmpty);
  });

  group('answering from a notification', () {
    NotificationResponse tap(String payload, [String? action]) => NotificationResponse(
          notificationResponseType: action == null ? NotificationResponseType.selectedNotification : NotificationResponseType.selectedNotificationAction,
          actionId: action,
          payload: payload,
        );

    test('Stopped on “Still taking …?” stops that medicine; Yes changes nothing', () {
      final stopped = <String>[];
      final answered = <String>[];
      Future<void> onAction(String rx, String time, String status) async => answered.add('$rx $time $status');
      Future<void> onStop(String rx) async => stopped.add(rx);
      handleNotification(tap('still|rx-b', 'yes'), onAction, onStop: onStop);
      expect(stopped, isEmpty);
      handleNotification(tap('still|rx-b', 'stopped'), onAction, onStop: onStop);
      expect(stopped, ['rx-b']);
      handleNotification(tap('rx-a|08:15', 'taken'), onAction, onStop: onStop);
      expect(answered, ['rx-a 08:15 taken']);
    });

    test('tapping a prompt or a list opens the Medicines screen', () {
      final routes = <String>[];
      onNotificationRoute = routes.add;
      addTearDown(() => onNotificationRoute = null);
      Future<void> none(String a, String b, String c) async {}
      handleNotification(tap('still|rx-b'), none);
      handleNotification(tap(medicinePayload), none);
      expect(routes, ['/medicine', '/medicine']);
    });
  });
}
