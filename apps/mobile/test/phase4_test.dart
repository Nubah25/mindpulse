import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/core/session.dart';
import 'package:mindpulse/core/theme.dart';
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
        // A key ending in * matches any path that starts with it (for ids made on the phone).
        final handler = routes[key] ?? [for (final r in routes.entries) if (r.key.endsWith('*') && key.startsWith(r.key.substring(0, r.key.length - 1))) r.value].firstOrNull;
        if (handler == null) return http.Response(jsonEncode({'error': {'code': 'not_found', 'message': key}}), 404);
        final body = await handler(req);
        if (body is http.Response) return body; // a custom status (e.g. 409)
        return http.Response.bytes(utf8.encode(jsonEncode(body)), key.startsWith('POST') ? 201 : 200, headers: {'content-type': 'application/json'});
      });

  Map<String, dynamic> lastBody(String method, String path) =>
      jsonDecode(requests.lastWhere((r) => r.method == method && r.url.path.endsWith(path)).body) as Map<String, dynamic>;
}

late I18n i18n;

I18n loadI18n() => I18n.fromTables({
      for (final l in ['en', 'bn']) l: jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>,
    });

/// [themeMode] renders with the app's real light/dark theme (the accessibility tests need it).
Future<void> pumpScreen(WidgetTester tester, FakeApi fake, Widget screen, {SafeboxStore? store, ThemeMode? themeMode, Size size = const Size(900, 2400), List<Override> overrides = const [], List<RouteBase> routes = const []}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final api = Api(basePath: 'http://test/api/v1', store: _MemoryTokens(), inner: fake.client);
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, __) => Scaffold(body: screen)),
    GoRoute(path: '/support', builder: (_, s) => Scaffold(body: Text('SUPPORT ${s.uri.queryParameters['event']}'))),
    ...routes,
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
        ? MaterialApp.router(routerConfig: router, debugShowCheckedModeBanner: false)
        : MaterialApp.router(routerConfig: router, debugShowCheckedModeBanner: false, theme: buildTheme(Brightness.light), darkTheme: buildTheme(Brightness.dark), themeMode: themeMode),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => i18n = loadI18n());

  // The daily / weekly check-in was replaced by Weekly Progress: see weekly_progress_test.dart.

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

      await tester.enterText(find.byType(TextField), 'Had a good walk after class.');
      await tester.pump();
      await tester.tap(find.text('Save entry'));
      await tester.pumpAndSettle();

      expect(fake.lastBody('POST', '/journal/text'), {'text': 'Had a good walk after class.', 'source': 'mobile'});
      expect(find.text('Saved.'), findsOneWidget);
      expect(find.text('“Had a good walk after class.”'), findsOneWidget);
      expect(find.text('Calm'), findsOneWidget);
    });

    testWidgets('a long entry opens in full; a delete that fails says so and keeps the entry', (tester) async {
      final long = 'First line.\n${'More of the day. ' * 30}The very end.';
      final fake = FakeApi();
      fake.routes['GET /journal'] = (_) => [
            {'id': 'j1', 'type': 'text', 'text': long, 'mood': 'calm', 'hasAudio': false, 'crisisFlag': false, 'createdAt': DateTime.now().toUtc().toIso8601String()},
          ];
      fake.routes['DELETE /journal/j1'] = (_) => throw http.ClientException('offline');
      await pumpScreen(tester, fake, const JournalScreen());
      await tester.tap(find.byIcon(Icons.edit_note_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(SelectableText), findsOneWidget);
      expect(tester.widget<SelectableText>(find.byType(SelectableText)).data, long);
      Navigator.of(tester.element(find.byType(SelectableText))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Delete entry'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining("You're offline"), findsOneWidget);
      expect(find.byIcon(Icons.edit_note_rounded), findsOneWidget);
    });
  });

  group('Safe Box', () {
    testWidgets('a note is saved to the account, and "Saved" shows only once the server has it', (tester) async {
      final store = MemorySafeboxStore();
      final fake = FakeApi();
      final server = <String, Map<String, dynamic>>{};
      fake.routes['GET /safebox/meta'] = (_) => [];
      fake.routes['GET /safebox/items'] = (_) => {'items': server.values.toList(), 'serverTime': '2026-12-08T10:00:00.000Z'};
      fake.routes['PUT /safebox/items/*'] = (r) {
        final id = r.url.pathSegments.last;
        return server[id] = {
          ...(jsonDecode(r.body) as Map<String, dynamic>), 'id': id, 'hasFile': false, 'deleted': false,
          'createdAt': '2026-12-08T10:00:00.000Z', 'updatedAt': '2026-12-08T10:00:00.000Z',
        };
      };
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
      expect(items.single.text, 'You got through exam season. You can do this too.', reason: 'kept on the phone too, for offline and Emergency Support');
      final sent = fake.lastBody('PUT', '/safebox/items/${items.single.id}');
      expect(sent['kind'], 'note');
      expect(sent['title'], 'Note from a good day');
      expect(sent['text'], 'You got through exam season. You can do this too.');
      expect(find.text('Saved to your Safe Box'), findsOneWidget);
      expect(find.text('Note from a good day'), findsOneWidget);
      expect(find.text('Not synced yet'), findsNothing);
    });
    // The on-device store itself: see safebox_test.dart.
  });
}
