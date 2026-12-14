// The Games hub on the phone: the current games, and old links to retired games.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse/core/i18n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindpulse/features/games/games_api.dart';
import 'package:mindpulse/features/games/games_screen.dart';
import 'package:mindpulse_games/mindpulse_games.dart';

import 'phase4_test.dart' as h;

h.FakeApi gamesApi() {
  final f = h.FakeApi();
  f.routes['GET /games/settings'] = (_) => {'soundOn': true, 'effectsVolume': 0.6, 'musicVolume': 0.4, 'hapticsOn': true, 'options': {'tapToSlice': false, 'canvasSync': false}, 'feelingPromptsLeftToday': 2};
  f.routes['PUT /games/settings'] = (r) => {...(jsonDecode(r.body) as Map<String, dynamic>), 'feelingPromptsLeftToday': 2};
  f.routes['GET /games/progress'] = (_) => [];
  f.routes['POST /games/sessions'] = (r) {
    final items = (jsonDecode(r.body) as Map<String, dynamic>)['sessions'] as List;
    return {'results': [for (final i in items) {'clientId': i['clientId'], 'status': 'created', 'riskLevel': 'none', 'supportEvent': null}], 'support': null};
  };
  f.routes['GET /games'] = (_) => [
        {'id': 'echoes_of_joy', 'title': 'Echoes of Joy', 'titleBn': 'আনন্দের প্রতিধ্বনি', 'config': {'cards': ['sunrise', 'tea']}, 'updatedAt': '2026-12-14T00:00:00.000Z'},
      ];
  return f;
}

void main() {
  setUpAll(() {
    final tables = <String, Map<String, dynamic>>{};
    for (final l in ['en', 'bn']) {
      tables[l] = jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>;
    }
    h.i18n = I18n.fromTables(tables);
  });

  final routes = [
    // Inside a Scaffold, as in the app's tab shell (the note is a SnackBar).
    GoRoute(path: '/games', builder: (_, s) => Scaffold(body: GamesScreen(key: ValueKey(s.uri.query), retired: s.uri.queryParameters['retired'] == '1'))),
    GoRoute(path: '/games/:id', builder: (_, s) => PlayGameScreen(gameId: s.pathParameters['id']!)),
  ];

  testWidgets('the hub lists Echoes of Joy', (tester) async {
    await h.pumpScreen(tester, gamesApi(), const GamesScreen(), size: const Size(420, 900));
    expect(find.text('Echoes of Joy'), findsOneWidget);
  });

  testWidgets('an old link to a retired game lands on the hub with a gentle note, never an error', (tester) async {
    await h.pumpScreen(tester, gamesApi(), const SizedBox(), size: const Size(420, 900), routes: routes);
    GoRouter.of(tester.element(find.byType(SizedBox).first)).go('/games/a_retired_game');
    await tester.pumpAndSettle();
    expect(find.text('This game has been retired. Try one of our new ones!'), findsOneWidget);
    expect(find.text('Echoes of Joy'), findsOneWidget); // the hub
    expect(find.text('Something went wrong'), findsNothing);
  });

  testWidgets('playing: leaving early logs one unfinished session (with a client id) and returns to the hub', (tester) async {
    GameSound.enabled = false;
    final api = gamesApi();
    await h.pumpScreen(tester, api, const SizedBox(), size: const Size(420, 900), routes: routes);
    GoRouter.of(tester.element(find.byType(SizedBox).first)).go('/games');
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.text('Echoes of Joy'))).push('/games/echoes_of_joy');
    await tester.pumpAndSettle();
    expect(find.byTooltip('Pause'), findsOneWidget); // the game shell
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exit'));
    await tester.pumpAndSettle();
    final body = jsonDecode(api.requests.lastWhere((r) => r.url.path.endsWith('/games/sessions')).body) as Map<String, dynamic>;
    final s = (body['sessions'] as List).single as Map<String, dynamic>;
    expect(s, containsPair('gameId', 'echoes_of_joy'));
    expect(s, containsPair('completed', false));
    expect(s['clientId'], matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    expect(find.text('Echoes of Joy'), findsOneWidget); // back on the hub
  });

  testWidgets('offline: sessions wait on the phone and go up later, once', (tester) async {
    final api = gamesApi();
    api.routes['POST /games/sessions'] = (_) => throw const SocketException('offline');
    await h.pumpScreen(tester, api, const SizedBox(), size: const Size(420, 900), routes: routes);
    final container = ProviderScope.containerOf(tester.element(find.byType(SizedBox).first));
    final repo = container.read(gamesRepoProvider);
    await repo.record('echoes_of_joy', DateTime.now(), const GameResult(completed: true, metrics: {'pairsFound': 6, 'mismatches': 2, 'pairsPerMinute': 2.0}));
    expect(repo.pending, hasLength(1));
    // Back online: it goes up and leaves the queue.
    api.routes['POST /games/sessions'] = gamesApi().routes['POST /games/sessions']!;
    await repo.flush();
    expect(repo.pending, isEmpty);
    expect(api.requests.where((r) => r.method == 'POST' && r.url.path.endsWith('/games/sessions')), hasLength(2));
  });

  testWidgets('settings are cached on the phone and sent to the server', (tester) async {
    final api = gamesApi();
    await h.pumpScreen(tester, api, const SizedBox(), size: const Size(420, 900));
    final repo = ProviderScope.containerOf(tester.element(find.byType(SizedBox).first)).read(gamesRepoProvider);
    await repo.saveSettings(const GameSettingsData(soundOn: false, musicVolume: 0.2));
    expect(api.lastBody('PUT', '/games/settings'), containsPair('soundOn', false));
    // Offline later: the cached settings are used, and no feeling question (the daily limit can't be checked).
    api.routes['GET /games/settings'] = (_) => throw const SocketException('offline');
    final s = await repo.settings();
    expect(s.settings.soundOn, isFalse);
    expect(s.feelingPromptsLeft, 0);
  });
}
