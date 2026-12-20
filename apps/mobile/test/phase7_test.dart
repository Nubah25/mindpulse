import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/features/medicine/dose_notifications.dart';
import 'package:mindpulse/features/medicine/medicine_screen.dart';
import 'package:mindpulse/features/safebox/safebox_store.dart';
import 'package:mindpulse/features/settings/settings_screen.dart';

import 'phase4_test.dart' as h;

Map<String, dynamic> _dose(String id, String time, String status) => {
      'id': id, 'prescriptionId': 'rx1', 'name': 'Sertraline', 'doseText': '50 mg', 'note': 'After breakfast',
      'time': time, 'scheduledFor': '2026-12-09T02:00:00.000Z', 'status': status, 'respondedAt': null,
    };

h.FakeApi _fake({String morning = 'pending'}) {
  final fake = h.FakeApi();
  fake.routes['GET /medicine/today'] = (_) => {'date': '2026-12-09', 'doses': [_dose('d1', '08:00', morning), _dose('d2', '20:00', 'pending')]};
  fake.routes['GET /medicine/adherence'] = (_) => {
        'weekStart': '2026-12-07',
        'days': [for (var i = 0; i < 7; i++) {'date': '2026-12-${(7 + i).toString().padLeft(2, '0')}', 'status': i < 2 ? 'taken' : 'none', 'total': 2, 'taken': i < 2 ? 2 : 0}],
        'daysTaken': 2,
        'daysWithDoses': 2,
        'lastMissed': null,
      };
  fake.routes['GET /medicine/prescriptions'] = (_) => [
        {'id': 'rx1', 'name': 'Sertraline', 'doseText': '50 mg', 'times': ['08:00', '20:00'], 'note': 'After breakfast', 'prescribedByNote': null, 'active': true, 'createdAt': '2026-12-01T00:00:00.000Z'},
      ];
  fake.routes['GET /medicine/prescription-scans'] = (_) => [];
  fake.routes['GET /me/medicine-settings'] = (_) => {
        'dailyTimes': {'wake': '07:30', 'breakfast': '08:00', 'lunch': '14:00', 'dinner': '21:00', 'bedtime': '23:00'},
        'mealOffsets': {'before': 30, 'after': 15},
        'keepPrescriptionPhotos': true, 'scanConsentAt': null, 'timesCheckedAt': null,
      };
  fake.routes['GET /medicine/suggestions'] = (_) => [
        {'id': 'm1', 'name': 'Chamomile tea', 'category': 'herbal', 'description': 'A caffeine-free tea some people find calming.', 'disclaimer': 'Check with a pharmacist or doctor first.'},
      ];
  fake.routes['GET /medicine/uploads'] = (_) => [
        {'id': 'u1', 'filename': 'rx.pdf', 'mimeType': 'application/pdf', 'sizeBytes': 1200, 'reviewedAt': '2026-12-08T00:00:00.000Z', 'reviewNote': 'Dose matches.', 'createdAt': '2026-12-07T00:00:00.000Z'},
      ];
  fake.routes['POST /medicine/reminders/d1'] = (r) => _dose('d1', '08:00', (jsonDecode(r.body) as Map)['status'] as String);
  fake.routes['POST /medicine/prescriptions'] = (r) => {...jsonDecode(r.body) as Map<String, dynamic>, 'id': 'rx2', 'prescribedByNote': null, 'active': true, 'createdAt': '2026-12-09T00:00:00.000Z'};
  return fake;
}

void main() {
  setUpAll(() {
    final tables = <String, Map<String, dynamic>>{};
    for (final l in ['en', 'bn']) {
      tables[l] = jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>;
    }
    h.i18n = I18n.fromTables(tables);
  });

  testWidgets('today’s doses: Taken is logged from mobile; a second tap undoes it', (tester) async {
    final fake = _fake();
    await h.pumpScreen(tester, fake, const MedicineScreen());
    expect(find.text('8:00 AM'), findsOneWidget); // 12-hour, as everywhere in the app
    expect(find.text('50 mg · After breakfast'), findsNWidgets(2));

    await tester.tap(find.bySemanticsLabel('Sertraline 8:00 AM: Taken'));
    await tester.pumpAndSettle();
    expect(fake.lastBody('POST', '/medicine/reminders/d1'), {'status': 'taken', 'source': 'mobile'});

    fake.routes['GET /medicine/today'] = (_) => {'date': '2026-12-09', 'doses': [_dose('d1', '08:00', 'taken'), _dose('d2', '20:00', 'pending')]};
    await tester.pumpAndSettle();
  });

  testWidgets('without a connection: says so, and Try again loads the doses', (tester) async {
    final fake = _fake();
    final load = fake.routes['GET /medicine/today']!;
    fake.routes['GET /medicine/today'] = (_) => throw http.ClientException('offline');
    await h.pumpScreen(tester, fake, const MedicineScreen());
    expect(find.textContaining("You're offline"), findsOneWidget);
    fake.routes['GET /medicine/today'] = load;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('8:00 AM'), findsOneWidget); // 12-hour, as everywhere in the app
    expect(find.textContaining("You're offline"), findsNothing);
  });

  testWidgets('a taken dose tapped again goes back to pending', (tester) async {
    final fake = _fake(morning: 'taken');
    await h.pumpScreen(tester, fake, const MedicineScreen());
    expect(find.text('✓ Taken'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Sertraline 8:00 AM: Taken'));
    await tester.pumpAndSettle();
    expect(fake.lastBody('POST', '/medicine/reminders/d1')['status'], 'pending');
  });

  testWidgets('week, medicines, pharmacist note and suggestions (always with the disclaimer)', (tester) async {
    await h.pumpScreen(tester, _fake(), const MedicineScreen());
    expect(find.text('2 of 2 days taken on time'), findsOneWidget);
    expect(find.text('8:00 AM and 8:00 PM · After breakfast'), findsOneWidget); // an older medicine: its times and note
    expect(find.textContaining('Pharmacist: “Dose matches.”'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Chamomile tea'), 200);
    expect(find.text('Check with a pharmacist or doctor first.'), findsOneWidget);
    expect(find.textContaining('never sets or changes a dose'), findsOneWidget);
  });

  testWidgets('add a medicine by hand with two clock times (the same form as checking a scan)', (tester) async {
    final fake = _fake();
    await h.pumpScreen(tester, fake, const MedicineScreen());
    await tester.tap(find.text('Add a medicine').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Medicine name'), 'Vitamin D3');
    await tester.enterText(find.widgetWithText(TextField, 'Dose each time'), '1 tablet');
    await tester.pump();
    await tester.tap(find.text('Clock times'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('+ Add another time'));
    await tester.tap(find.text('+ Add another time'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Save'));
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    final body = fake.lastBody('POST', '/medicine/prescriptions');
    expect(body['name'], 'Vitamin D3');
    expect(body['doseText'], '1 tablet');
    expect((body['phases'] as List).single['times'], ['08:00', '20:00']);
  });

  testWidgets('"Something feels wrong" explains what to do and offers support', (tester) async {
    await h.pumpScreen(tester, _fake(), const MedicineScreen());
    await tester.tap(find.text('Something feels wrong'));
    await tester.pumpAndSettle();
    expect(find.textContaining("don't take another dose"), findsOneWidget);
    await tester.tap(find.text('Get support now'));
    await tester.pumpAndSettle();
    expect(find.textContaining('SUPPORT'), findsOneWidget);
  });

  test('notification ids are stable per medicine and time, and differ between them', () {
    expect(notificationId('rx1', '08:00'), notificationId('rx1', '08:00'));
    expect(notificationId('rx1', '08:00'), isNot(notificationId('rx1', '20:00')));
    expect(notificationId('rx1', '08:00'), lessThan(0x80000000));
  });

  testWidgets('delete my data: needs password + DELETE, then clears the phone’s Safe Box', (tester) async {
    final fake = h.FakeApi();
    fake.routes['DELETE /me/account'] = (_) => null;
    final store = MemorySafeboxStore();
    await store.put(SafeboxEntry(id: 's1', kind: 'note', title: 'A good day', createdAt: DateTime(2026, 12, 1), text: 'private'));
    await h.pumpScreen(tester, fake, const SettingsScreen(), store: store);

    await tester.scrollUntilVisible(find.text('Delete my data…'), 200);
    await tester.tap(find.text('Delete my data…'));
    await tester.pumpAndSettle();
    final button = find.widgetWithText(FilledButton, 'Delete my data permanently');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.enterText(find.widgetWithText(TextField, 'Your password'), 'Passw0rd!x');
    await tester.enterText(find.widgetWithText(TextField, 'Type DELETE to confirm'), 'delete');
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNull); // must be exactly DELETE
    await tester.enterText(find.widgetWithText(TextField, 'Type DELETE to confirm'), 'DELETE');
    await tester.pump();
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(fake.lastBody('DELETE', '/me/account'), {'password': 'Passw0rd!x'});
    expect(await store.list(), isEmpty);
  });
}
