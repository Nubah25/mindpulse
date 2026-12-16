// MoodCanvas on the phone: opened from the Games hub with the catalogue entry exactly as the live server sends it
// (test/fixtures/mood_canvas_game.json, from GET /api/v1/games on 17 Dec 2026).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/features/games/games_screen.dart';
import 'package:mindpulse_games/mindpulse_games.dart';

import 'games_hub_test.dart' show gamesApi;
import 'phase4_test.dart' as h;

h.FakeApi canvasApi() {
  final f = gamesApi();
  final entry = jsonDecode(File('test/fixtures/mood_canvas_game.json').readAsStringSync()) as Map<String, dynamic>;
  f.routes['GET /games'] = (_) => [entry];
  return f;
}

void main() {
  setUpAll(() {
    final tables = <String, Map<String, dynamic>>{};
    for (final l in ['en', 'bn']) {
      tables[l] = jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>;
    }
    h.i18n = I18n.fromTables(tables);
    // The sound plugin's event stream (tests have no plugins; the phone does).
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global/events'), (_) async => null);
  });

  final routes = [
    GoRoute(path: '/games', builder: (_, s) => Scaffold(body: GamesScreen(key: ValueKey(s.uri.query), retired: s.uri.queryParameters['retired'] == '1'))),
    GoRoute(path: '/games/:id', builder: (_, s) => PlayGameScreen(gameId: s.pathParameters['id']!, mode: s.uri.queryParameters['mode'])),
  ];

  Future<void> openFromHub(WidgetTester tester, String modeLabel) async {
    GameSound.enabled = false;
    await h.pumpScreen(tester, canvasApi(), const SizedBox(), size: const Size(412, 915), routes: routes);
    GoRouter.of(tester.element(find.byType(SizedBox).first)).go('/games');
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp('^MoodCanvas')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(modeLabel));
    for (var i = 0; i < 50; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    // First launch: the how-to card comes first.
    if (find.text("Let's play").evaluate().isNotEmpty) {
      await tester.tap(find.text("Let's play"));
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
  }

  testWidgets('Mood Coloring opens from the hub and shows the pictures to choose from', (tester) async {
    await openFromHub(tester, 'Mood Coloring');
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(find.text('Mandalas'), findsWidgets);
  });

  testWidgets('Free Painting opens from the hub, ready to paint', (tester) async {
    await openFromHub(tester, 'Free Painting');
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(find.text('Free painting'), findsOneWidget);
  });
}
