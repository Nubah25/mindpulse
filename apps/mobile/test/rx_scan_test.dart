// Prescription scanning on the phone: the schedule rules match the server and the web, photos are checked and
// shrunk on the phone, and the review never lets a medicine be saved before the patient confirms it.

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mindpulse/core/i18n.dart' show LocaleNotifier, localeProvider;
import 'package:mindpulse_api/api.dart' show RxPhase;
import 'package:mindpulse/features/medicine/rx/image_prep.dart';
import 'package:mindpulse/features/medicine/rx/medicine_fields.dart';
import 'package:mindpulse/features/medicine/rx/prescription_screen.dart';
import 'package:mindpulse/features/medicine/rx/scan_screen.dart';
import 'package:mindpulse/features/medicine/rx/schedule.dart';
import 'package:mindpulse/features/medicine/rx/schedule_editor.dart';

import 'phase4_test.dart' as h;

const D = DailyTimes.defaults;
const O = MealOffsets.defaults;
const start = '2026-12-20'; // a Sunday

Map<String, Object?> settingsJson({String? consent = '2026-12-01T10:00:00.000Z', String? timesChecked = '2026-12-01T10:00:00.000Z'}) => {
      'dailyTimes': D.toJson(),
      'mealOffsets': O.toJson(),
      'keepPrescriptionPhotos': true,
      'scanConsentAt': consent,
      'timesCheckedAt': timesChecked,
    };

Map<String, Object?> phaseJson(Map<String, String> slots, {String meal = 'none', Map<String, Object>? duration}) =>
    {'slots': slots, 'slotTimes': <String, String>{}, 'times': <String>[], 'meal': meal, 'repeat': 'daily', 'weekday': null, 'duration': duration, 'asNeeded': false};

Map<String, Object?> scanJson(String status, {List<Map<String, Object?>> medicines = const []}) => {
      'id': 's1',
      'status': status,
      'errorCode': null,
      'pages': 1,
      'photosDeleted': true, // no photo to fetch in these tests
      'doctorName': 'Dr. A. Rahman',
      'prescribedOn': null,
      'createdAt': '2026-12-19T08:00:00.000Z',
      'photoExpiresAt': null,
      'confirmedAt': status == 'confirmed' ? '2026-12-19T08:05:00.000Z' : null,
      'draft': status == 'needs_review' ? {'doctorName': 'Dr. A. Rahman', 'dateWritten': '', 'prescribedOn': null, 'unreadableLines': 0, 'medicines': medicines} : null,
    };

Map<String, Object?> draftMed(String id, String name, String dose, Map<String, String> slots, {List<String> flags = const []}) => {
      'id': id,
      'name': name,
      'form': 'tablet',
      'strengthText': '',
      'doseText': dose,
      'instructionsText': '',
      'phases': [phaseJson(slots, meal: 'after', duration: {'n': 7, 'unit': 'day'})],
      'flags': flags,
      'confidence': <String, Object>{},
      'region': null,
    };

Uint8List jpeg(int w, int h, {int grey = 200, bool pattern = true}) {
  final im = img.Image(width: w, height: h);
  final r = Random(1);
  for (final p in im) {
    final v = pattern ? (r.nextInt(2) == 0 ? grey : (grey - 120).clamp(0, 255)) : grey;
    p
      ..r = v
      ..g = v
      ..b = v;
  }
  return Uint8List.fromList(img.encodeJpg(im, quality: 95));
}

void main() {
  setUpAll(() => h.i18n = h.loadI18n());

  group('schedule (same cases as the server and the web)', () {
    test('slot times', () {
      expect(slotTime('morning', 'before', D, O), '07:30');
      expect(slotTime('morning', 'after', D, O), '08:15');
      expect(slotTime('morning', 'none', D, O), '08:00');
      expect(slotTime('noon', 'before', D, O), '13:30');
      expect(slotTime('night', 'after', D, O), '21:15');
      expect(slotTime('morning', 'empty', D, O), '07:30');
      expect(slotTime('night', 'empty', D, O), '20:30');
      expect(slotTime('bedtime', 'after', D, O), '23:00');
      expect(slotTime('evening', 'none', D, O), '17:30');
      expect(slotTime('morning', 'before', D.copyWithKey('breakfast', '00:10'), const MealOffsets(before: 45, after: 20)), '00:00');
    });

    test('a time set for the medicine wins; clock times as they are; as needed has none', () {
      expect(phaseTimes(const Phase(slots: {'morning': '1', 'night': '1'}, slotTimes: {'night': '22:30'}), D, O), ['08:00', '22:30']);
      expect(phaseTimes(const Phase(times: ['20:00', '08:00']), D, O), ['08:00', '20:00']);
      expect(phaseTimes(const Phase(asNeeded: true), D, O), isEmpty);
    });

    test('counts and last days', () {
      const p = [Phase(slots: {'morning': '1', 'night': '1'}, duration: RxLength(7, 'day'))];
      expect(reminderCount(p, start, D, O), 14);
      expect(endOf(p, start), '2026-12-26');
      const c = [Phase(slots: {'night': '1'})];
      expect(reminderCount(c, start, D, O), isNull);
      expect(endOf(c, start), isNull);
      expect(reminderCount(const [Phase(slots: {'morning': '1'}, repeat: 'alternate', duration: RxLength(10, 'day'))], start, D, O), 5);
      expect(reminderCount(const [Phase(slots: {'morning': '1'}, repeat: 'weekly', weekday: 5, duration: RxLength(4, 'week'))], start, D, O), 4);
      const taper = [Phase(slots: {'morning': '1', 'night': '1'}, duration: RxLength(7, 'day')), Phase(slots: {'night': '1'}, duration: RxLength(7, 'day'))];
      expect(reminderCount(taper, start, D, O), 21);
      expect(endOf(taper, start), '2027-01-02');
      expect(endOf(const [Phase(slots: {'morning': '1'}, duration: RxLength(1, 'month'))], '2027-01-31'), '2027-02-27');
    });

    test('the dose must be copied; only the last part may continue; weekly needs a day', () {
      expect(doseMissing('', const [Phase(slots: {'night': ''})]), isTrue);
      expect(doseMissing('1 tablet', const [Phase(slots: {'night': ''})]), isFalse);
      expect(doseMissing('', const [Phase(slots: {'night': '½'})]), isFalse);
      expect(phasesReady(const [Phase()]), isFalse);
      expect(phasesReady(const [Phase(slots: {'night': ''}), Phase(slots: {'night': ''})]), isFalse);
      expect(phasesReady(const [Phase(repeat: 'weekly', slots: {'morning': ''})]), isFalse);
      expect(phasesReady(const [Phase(slots: {'morning': ''})]), isTrue);
    });

    test('a schedule from the API keeps only the parts of the day that are set, and sends no nulls for them', () {
      final p = Phase.fromApi(RxPhase.fromJson(phaseJson({'morning': '1', 'night': ''}))!);
      expect(p.slots, {'morning': '1', 'night': ''});
      final json = jsonEncode(p.toJson());
      expect(json, contains('"slots":{"morning":"1","night":""}'));
      expect(json, contains('"slotTimes":{}'));
    });

    test('words: 12-hour times, dates and lists in English and Bangla', () {
      expect(clock12('08:05', 'en'), '8:05 AM');
      expect(clock12('21:15', 'en'), '9:15 PM');
      expect(clock12('00:00', 'en'), '12:00 AM');
      expect(clock12('08:05', 'bn'), '৮:০৫ AM');
      expect(dayLabel('2026-12-20', 'en'), 'Sun, Dec 20');
      expect(dayLabel('2026-12-20', 'bn'), 'রবি ২০ ডিসে');
      expect(listWords(['a', 'b'], 'en'), 'a and b');
      expect(listWords(['a', 'b', 'c'], 'bn'), 'a, b ও c');
    });

    test('the preview in plain words', () {
      String t(String k, [Map<String, Object?> p = const {}]) => h.i18n.lookup('en', k, p);
      final (lines, summary) = previewLines(const [Phase(slots: {'morning': '1', 'night': '1'}, meal: 'after', duration: RxLength(7, 'day'))], start, D, O, t, 'en');
      expect(lines, ['Starts Sun, Dec 20 · 8:15 AM and 9:15 PM · for 7 days']);
      expect(summary, '14 reminders · last day Sat, Dec 26');
      expect(previewLines(const [Phase(slots: {'night': '1'})], start, D, O, t, 'en').$2, h.i18n.lookup('en', 'rx.noEnd'));
    });
  });

  test('plurals follow the web: _one / _other', () {
    expect(h.i18n.lookup('en', 'rx.reminders', {'count': 1}), '1 reminder');
    expect(h.i18n.lookup('en', 'rx.reminders', {'count': 14}), '14 reminders');
    expect(h.i18n.lookup('en', 'rx.toCheck', {'count': 2}), '2 details to check');
  });

  test('an unchecked scan warns about its photo only in the last 3 days', () {
    final now = DateTime.utc(2026, 12, 20, 12);
    expect(photoExpiresSoon(null, now), isNull);
    expect(photoExpiresSoon(now.add(const Duration(days: 10)), now), isNull);
    expect(photoExpiresSoon(now.add(const Duration(days: 3)), now), now.add(const Duration(days: 3)));
    expect(photoExpiresSoon(now.add(const Duration(hours: 5)), now), isNotNull);
  });

  test('scan ids are UUIDs the server accepts', () {
    expect(newUuid(), matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
  });

  group('photos on the phone', () {
    test('the kind comes from the bytes; HEIC, unknown files and big PDFs are refused', () {
      expect(checkFile(jpeg(10, 10)), 'image/jpeg');
      expect(checkFile(Uint8List.fromList(utf8.encode('%PDF-1.4 ...'))), 'application/pdf');
      expect(() => checkFile(Uint8List.fromList([0, 0, 0, 24, ...utf8.encode('ftypheic'), 0, 0])), throwsA(isA<PrepError>().having((e) => e.code, 'code', 'heic')));
      expect(() => checkFile(Uint8List.fromList(utf8.encode('hello'))), throwsA(isA<PrepError>().having((e) => e.code, 'code', 'unsupported')));
      final bigPdf = Uint8List(maxTotalBytes + 1)..setAll(0, utf8.encode('%PDF'));
      expect(() => checkFile(bigPdf), throwsA(isA<PrepError>().having((e) => e.code, 'code', 'pdf_too_big')));
    });

    test('too dark, too small and blurry photos are noticed', () {
      expect(qualityIssues(img.decodeJpg(jpeg(400, 500, grey: 30, pattern: false))!), containsAll(['small', 'dark', 'blurry']));
      expect(qualityIssues(img.decodeJpg(jpeg(800, 1000))!), isEmpty);
    });

    test('a photo that already fits goes as it is; a turned one is redrawn as JPEG within the limit', () async {
      final small = jpeg(800, 1000);
      final out = await prepareUpload([PrepPage(id: 'a', bytes: small, mime: 'image/jpeg')]);
      expect(identical(out.single.$1, small), isTrue);
      final turned = await prepareUpload([PrepPage(id: 'b', bytes: small, mime: 'image/jpeg', quarterTurns: 1)]);
      final back = img.decodeJpg(turned.single.$1)!;
      expect((back.width, back.height), (1000, 800));
      expect(shrinkToFit(jpeg(2000, 2600), 0, CropBox.full, 120 * 1024).length, lessThanOrEqualTo(120 * 1024));
    });
  });

  group('the review', () {
    testWidgets('nothing is saved until every medicine is confirmed, and a flagged field must be checked first', (tester) async {
      var status = 'needs_review';
      final fake = h.FakeApi();
      fake.routes['GET /me/medicine-settings'] = (_) => settingsJson();
      fake.routes['GET /medicine/prescription-scans/s1'] = (_) => scanJson(status, medicines: [
            draftMed('m1', 'Tab. Calmora', '1', {'morning': '', 'night': ''}),
            draftMed('m2', 'Tab. Restiva', '', {'night': '1'}, flags: ['dose']),
          ]);
      fake.routes['POST /medicine/prescription-scans/s1/confirm'] = (_) {
        status = 'confirmed';
        return {'scan': scanJson('confirmed'), 'medicines': [], 'today': '2026-12-19'};
      };
      fake.routes['GET /medicine/prescriptions'] = (_) => [];
      await h.pumpScreen(tester, fake, const PrescriptionScreen(id: 's1'), size: const Size(900, 6000));

      FilledButton button(String label) => tester.widget<FilledButton>(find.widgetWithText(FilledButton, label));
      expect(button('Save and set reminders').onPressed, isNull);
      expect(find.text('Please check this: Dose each time'), findsOneWidget);

      // The first card is ready; the second waits for its flagged dose.
      final looksRight = find.widgetWithText(FilledButton, 'Looks right ✓');
      expect(tester.widget<FilledButton>(looksRight.at(0)).onPressed, isNotNull);
      expect(tester.widget<FilledButton>(looksRight.at(1)).onPressed, isNull);
      await tester.tap(looksRight.at(0));
      await tester.pumpAndSettle();
      expect(button('Save and set reminders').onPressed, isNull);

      await tester.tap(find.widgetWithText(OutlinedButton, 'This is right'));
      await tester.pumpAndSettle();
      expect(find.text('Dose each time: checked'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Looks right ✓'));
      await tester.pumpAndSettle();

      expect(button('Save and set reminders').onPressed, isNotNull);
      await tester.tap(find.widgetWithText(FilledButton, 'Save and set reminders'));
      await tester.pumpAndSettle();

      final body = fake.lastBody('POST', '/confirm');
      final meds = (body['medicines'] as List).cast<Map<String, dynamic>>();
      expect(meds.map((m) => m['name']), ['Tab. Calmora', 'Tab. Restiva']);
      expect(meds.every((m) => m['confirmed'] == true), isTrue);
      expect(meds[1]['checked'], ['dose']);
      expect(meds[1]['doseText'], ''); // copied as written: nothing filled in
      expect((meds[0]['phases'] as List).single['slots'], {'morning': '', 'night': ''});
      expect(find.text('🌿 All set. We’ll remind you when it’s time.'), findsOneWidget);
      expect(find.text(h.i18n.lookup('en', 'rx.disclaimer')), findsOneWidget);
    });

    testWidgets('a medicine can be removed instead, and the plain-words preview shows on each card', (tester) async {
      final fake = h.FakeApi();
      fake.routes['GET /me/medicine-settings'] = (_) => settingsJson();
      fake.routes['GET /medicine/prescription-scans/s1'] = (_) => scanJson('needs_review', medicines: [draftMed('m1', 'Tab. Calmora', '1', {'morning': '', 'night': ''})]);
      await h.pumpScreen(tester, fake, const PrescriptionScreen(id: 's1'), size: const Size(900, 4000));
      expect(find.textContaining('8:15 AM and 9:15 PM · for 7 days'), findsOneWidget);
      expect(find.text('14 reminders · last day ${dayLabel(addDays(todayYmd(), 6), 'en')}'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(find.text('Removed: Tab. Calmora'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save and set reminders')).onPressed, isNull);
    });
  });

  testWidgets('entering a medicine by hand uses the same form and sends only the parts of the day that are set', (tester) async {
    final fake = h.FakeApi();
    fake.routes['GET /me/medicine-settings'] = (_) => settingsJson();
    fake.routes['POST /medicine/prescriptions'] = (_) => {'id': 'p1'};
    await h.pumpScreen(tester, fake, Builder(builder: (c) => TextButton(onPressed: () => showMedicineSheet(c), child: const Text('open'))), size: const Size(900, 3000));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Save');
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.enterText(find.widgetWithText(TextField, 'Medicine name'), 'Tab. Calmora');
    await tester.pump();
    expect(find.text(h.i18n.lookup('en', 'rx.needDose')), findsOneWidget); // no dose, nothing filled in
    await tester.enterText(find.widgetWithText(TextField, 'Dose each time'), '½ tablet');
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();
    final body = fake.lastBody('POST', '/medicine/prescriptions');
    expect(body['name'], 'Tab. Calmora');
    expect(body['doseText'], '½ tablet');
    expect((body['phases'] as List).single['slots'], {'morning': ''});
    expect(body['startDate'], todayYmd());
  });

  testWidgets('the first scan asks for agreement; "I agree" records it', (tester) async {
    var consent = false;
    final fake = h.FakeApi();
    fake.routes['GET /me/medicine-settings'] = (_) => settingsJson(consent: consent ? '2026-12-19T10:00:00.000Z' : null);
    fake.routes['PUT /me/medicine-settings'] = (r) {
      consent = (jsonDecode(r.body) as Map)['scanConsent'] == true;
      return settingsJson(consent: '2026-12-19T10:00:00.000Z');
    };
    await h.pumpScreen(tester, fake, const ScanScreen());
    expect(find.text(h.i18n.lookup('en', 'rx.consentBody')), findsOneWidget);
    expect(find.text('Enter manually instead'), findsOneWidget);
    await tester.tap(find.text('I agree'));
    await tester.pumpAndSettle();
    expect(fake.lastBody('PUT', '/me/medicine-settings'), {'scanConsent': true});
    expect(find.text('Take a photo'), findsOneWidget);
  });

  group('small phones and accessibility', () {
    h.FakeApi reviewFake() {
      final fake = h.FakeApi();
      fake.routes['GET /me/medicine-settings'] = (_) => settingsJson();
      fake.routes['GET /medicine/prescription-scans/s1'] = (_) => scanJson('needs_review', medicines: [
            draftMed('m1', 'Tab. Calmora', '1', {'morning': '', 'night': ''}),
            draftMed('m2', 'Tab. Restiva', '', {'night': '1'}, flags: ['dose']),
          ]);
      return fake;
    }

    for (final bangla in const [false, true]) {
      final lang = [if (bangla) localeProvider.overrideWith(_Bangla.new)];
      for (final scale in const [1.0, 2.0]) {
        testWidgets('the review and the scan screen fit 320×568 at ${(scale * 100).round()}% text${bangla ? ' in Bangla' : ''}', (tester) async {
          await h.pumpScreen(tester, reviewFake(), MediaQuery.withClampedTextScaling(minScaleFactor: scale, maxScaleFactor: scale, child: const PrescriptionScreen(id: 's1')), size: const Size(320, 568), overrides: lang);
          expect(tester.takeException(), isNull);
          if (bangla) expect(find.text('আপনার প্রেসক্রিপশন মিলিয়ে দেখুন'), findsOneWidget);
          final fake = h.FakeApi()..routes['GET /me/medicine-settings'] = (_) => settingsJson();
          await h.pumpScreen(tester, fake, MediaQuery.withClampedTextScaling(minScaleFactor: scale, maxScaleFactor: scale, child: const ScanScreen()), size: const Size(320, 568), overrides: lang);
          expect(tester.takeException(), isNull);
        });
      }
    }

    for (final (mode, bangla) in const [(ThemeMode.light, false), (ThemeMode.dark, false), (ThemeMode.light, true), (ThemeMode.dark, true)]) {
      testWidgets('the review meets tap-target, label and contrast guidelines (${mode.name}${bangla ? ', Bangla' : ''})', (tester) async {
        final handle = tester.ensureSemantics();
        await h.pumpScreen(tester, reviewFake(), const PrescriptionScreen(id: 's1'), themeMode: mode, size: const Size(412, 3000), overrides: [if (bangla) localeProvider.overrideWith(_Bangla.new)]);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  });
}

class _Bangla extends LocaleNotifier {
  @override
  String build() => 'bn';
}
