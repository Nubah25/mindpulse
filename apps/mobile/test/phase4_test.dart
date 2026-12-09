import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/core/session.dart';
import 'package:mindpulse/core/theme.dart';
import 'package:mindpulse/features/checkin/checkin_screen.dart';
import 'package:mindpulse/features/journal/journal_screen.dart';
import 'package:mindpulse/features/safebox/safebox_screen.dart';
import 'package:mindpulse/features/safebox/safebox_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryTokens implements TokenStore {
  String? v; // no saved session: the screens call the API directly
  @override
  Future<String?> read() async => v;
  @override
  Future<void> write(String token) async => v = token;
  @override
  Future<void> clear() async => v = null;
}

/// A tiny fake of the MindPulse API: routes by method + path, records every request.
class FakeApi {
  final requests = <http.Request>[];
  final Map<String, Object? Function(http.Request)> routes = {};

  MockClient get client => MockClient((req) async {
        requests.add(req);
        final key = '${req.method} ${req.url.path.replaceFirst('/api/v1', '')}';
        final handler = routes[key];
        if (handler == null) return http.Response(jsonEncode({'error': {'code': 'not_found', 'message': key}}), 404);
        final body = handler(req);
        return http.Response.bytes(utf8.encode(jsonEncode(body)), key.startsWith('POST') ? 201 : 200, headers: {'content-type': 'application/json'});
      });

  Map<String, dynamic> lastBody(String method, String path) =>
      jsonDecode(requests.lastWhere((r) => r.method == method && r.url.path.endsWith(path)).body) as Map<String, dynamic>;
}

Map<String, dynamic> _q(String id, String key, String type, {Object? options, bool safety = false}) =>
    {'id': id, 'key': key, 'order': 1, 'text': 'Text for $key', 'textBn': null, 'answerType': type, 'options': options, 'isSafetyItem': safety};

const _ysn = [
  {'value': 'yes', 'label': 'Yes'}, {'value': 'some', 'label': 'Some'}, {'value': 'no', 'label': 'No'},
];
const _likert = [
  {'value': 0, 'label': 'Not at all'}, {'value': 1, 'label': 'Several days'}, {'value': 2, 'label': 'More than half the days'}, {'value': 3, 'label': 'Nearly every day'},
];

Map<String, dynamic> _next(String kind) => {
      'kind': kind,
      'due': true,
      'lastSubmittedAt': null,
      'set': {
        'id': 'set-$kind',
        'type': kind,
        'version': 2,
        'questions': kind == 'daily'
            ? [
                _q('d1', 'sleep_hours', 'slider', options: {'min': 0, 'max': 12, 'step': 0.5}),
                _q('d2', 'mood', 'faces', options: {'min': 1, 'max': 5, 'labels': ['Very low', 'Low', 'Okay', 'Good', 'Very good']}),
                _q('d3', 'meals', 'choice', options: _ysn),
                _q('d4', 'activity', 'choice', options: _ysn),
                _q('d5', 'contact', 'yes_no'),
              ]
            : [
                for (var i = 1; i <= 5; i++) _q('w$i', 'weekly_q$i', 'likert_0_3', options: _likert, safety: i == 5),
              ],
      },
    };

Map<String, dynamic> _result({String? emergencyId}) => {
      'checkin': {'id': 'c1', 'kind': 'daily', 'submittedAt': '2026-12-08T10:00:00.000Z', 'trend': null},
      'supportEvent': emergencyId == null ? null : {'id': emergencyId, 'trigger': 'weekly_q5', 'level': 'emergency', 'createdAt': '2026-12-08T10:00:00.000Z'},
    };

late I18n i18n;

/// [themeMode] renders with the app's real light/dark theme (the accessibility tests need it).
Future<void> pumpScreen(WidgetTester tester, FakeApi fake, Widget screen, {SafeboxStore? store, ThemeMode? themeMode, Size size = const Size(900, 2400), List<Override> overrides = const []}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final api = Api(basePath: 'http://test/api/v1', store: _MemoryTokens(), inner: fake.client);
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, __) => Scaffold(body: screen)),
    GoRoute(path: '/support', builder: (_, s) => Scaffold(body: Text('SUPPORT ${s.uri.queryParameters['event']}'))),
  ]);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      i18nProvider.overrideWithValue(i18n),
      prefsProvider.overrideWithValue(prefs),
      apiProvider.overrideWithValue(api),
      if (store != null) safeboxStoreProvider.overrideWithValue(store),
      ...overrides,
    ],
    child: themeMode == null
        ? MaterialApp.router(routerConfig: router)
        : MaterialApp.router(routerConfig: router, theme: buildTheme(Brightness.light), darkTheme: buildTheme(Brightness.dark), themeMode: themeMode),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    final tables = <String, Map<String, dynamic>>{};
    for (final l in ['en', 'bn']) {
      tables[l] = jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>;
    }
    i18n = I18n.fromTables(tables);
  });

  group('Check-in', () {
    testWidgets('daily: answers every question and sends them with the sleep slider value', (tester) async {
      final fake = FakeApi();
      fake.routes['GET /checkins/next'] = (r) => _next(r.url.queryParameters['kind']!);
      fake.routes['POST /checkins'] = (_) => _result();
      await pumpScreen(tester, fake, const CheckinScreen());

      expect(find.text('Text for sleep_hours'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Okay'));
      await tester.tap(find.byKey(const Key('meals-some')));
      await tester.tap(find.byKey(const Key('activity-yes')));
      await tester.tap(find.byKey(const Key('contact-yes')));
      await tester.pump();
      await tester.tap(find.text('Submit check-in'));
      await tester.pumpAndSettle();

      final body = fake.lastBody('POST', '/checkins');
      expect(body['kind'], 'daily');
      expect(body['source'], 'mobile');
      final answers = {for (final a in body['answers'] as List) a['questionId']: a['value']};
      expect(answers, {'d1': 7, 'd2': 3, 'd3': 'some', 'd4': 'yes', 'd5': true});
      expect(find.text("Thanks — today's check-in is saved."), findsOneWidget);
    });

    testWidgets('weekly: missing answers are flagged and nothing is sent', (tester) async {
      final fake = FakeApi();
      fake.routes['GET /checkins/next'] = (r) => _next(r.url.queryParameters['kind']!);
      await pumpScreen(tester, fake, const CheckinScreen(initialKind: 'weekly'));
      await tester.tap(find.byKey(const Key('weekly_q1-1')));
      await tester.tap(find.text('Submit weekly check-in'));
      await tester.pump();
      expect(find.text('Please answer every question.'), findsOneWidget);
      expect(fake.requests.where((r) => r.method == 'POST'), isEmpty);
    });

    testWidgets('weekly: a safety answer above 0 opens Emergency Support straight away', (tester) async {
      final fake = FakeApi();
      fake.routes['GET /checkins/next'] = (r) => _next(r.url.queryParameters['kind']!);
      fake.routes['POST /checkins'] = (_) => _result(emergencyId: 'ev-42');
      await pumpScreen(tester, fake, const CheckinScreen(initialKind: 'weekly'));
      expect(find.text('Any answer above 0 opens Emergency Support right away.'), findsOneWidget);
      for (var i = 1; i <= 4; i++) {
        await tester.tap(find.byKey(Key('weekly_q$i-0')));
      }
      await tester.tap(find.byKey(const Key('weekly_q5-1')));
      await tester.tap(find.text('Submit weekly check-in'));
      await tester.pumpAndSettle();
      expect(fake.lastBody('POST', '/checkins')['kind'], 'weekly');
      expect(find.text('SUPPORT ev-42'), findsOneWidget);
    });
  });

  group('Journal', () {
    testWidgets('a text entry is saved, and past entries show their mood tag', (tester) async {
      final saved = <Map<String, dynamic>>[];
      final fake = FakeApi();
      fake.routes['GET /journal'] = (_) => saved;
      fake.routes['POST /journal/text'] = (r) {
          final e = {'id': 'j1', 'type': 'text', 'text': (jsonDecode(r.body) as Map)['text'], 'mood': 'calm', 'hasAudio': false, 'crisisFlag': false, 'createdAt': DateTime.now().toUtc().toIso8601String()};
          saved.add(e);
          return {'entry': e, 'riskLevel': 'none', 'supportEvent': null, 'support': null};
        };
      await pumpScreen(tester, fake, const JournalScreen());
      expect(find.text('Your entries will appear here.'), findsOneWidget);

      await tester.tap(find.text('Text'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Had a good walk after class.');
      await tester.pump();
      await tester.tap(find.text('Save entry'));
      await tester.pumpAndSettle();

      expect(fake.lastBody('POST', '/journal/text'), {'text': 'Had a good walk after class.', 'source': 'mobile'});
      expect(find.text('Saved.'), findsOneWidget);
      expect(find.text('“Had a good walk after class.”'), findsOneWidget);
      expect(find.text('Calm'), findsOneWidget);
    });
  });

  group('Safe Box', () {
    testWidgets('a note stays on the device; only its title and kind go to the server', (tester) async {
      final store = MemorySafeboxStore();
      final fake = FakeApi();
      fake.routes['POST /safebox/meta'] = (r) => {...(jsonDecode(r.body) as Map<String, dynamic>), 'id': 'm1', 'createdAt': '2026-12-08T10:00:00.000Z'};
      fake.routes['GET /safebox/meta'] = (_) => [];
      await pumpScreen(tester, fake, const SafeBoxScreen(), store: store);

      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();
      expect(find.text('Nothing here yet. Add something that makes you smile.'), findsOneWidget);
      await tester.tap(find.text('+ Add something comforting'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Note from a good day');
      await tester.enterText(find.widgetWithText(TextField, 'Note'), 'You got through exam season. You can do this too.');
      await tester.pump();
      await tester.tap(find.text('Save to Safe Box'));
      await tester.pumpAndSettle();

      final items = await store.list();
      expect(items.single.text, 'You got through exam season. You can do this too.');
      final meta = fake.lastBody('POST', '/safebox/meta');
      expect(meta, {'localItemId': items.single.id, 'kind': 'note', 'title': 'Note from a good day'});
      expect(jsonEncode(meta), isNot(contains('exam season')));
      expect(find.text('Note from a good day'), findsOneWidget);
    });

    test('the on-device store is really encrypted, and reads back intact', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final dir = await Directory.systemTemp.createTemp('mp-safebox-');
      addTearDown(() => dir.delete(recursive: true));
      final store = EncryptedFileStore(dir: dir);
      final photo = List<int>.generate(256, (i) => i);
      await store.put(SafeboxEntry(id: 'a1', kind: 'photo', title: 'Beach day, 2024', createdAt: DateTime(2026, 12, 8), bytes: Uint8List.fromList(photo), mime: 'image/jpeg'));

      final raw = await File('${dir.path}/a1.mpbox').readAsBytes();
      expect(utf8.decode(raw, allowMalformed: true), isNot(contains('Beach day')));

      final back = (await store.list()).single;
      expect(back.title, 'Beach day, 2024');
      expect(back.bytes, photo);

      // A different key (e.g. another install) can't read it.
      FlutterSecureStorage.setMockInitialValues({});
      expect(await EncryptedFileStore(dir: dir).list(), isEmpty);
    });
  });
}
