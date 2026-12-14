import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/mindpulse_games.dart';

/// Seed content (apps/api/prisma/seed-data.ts) so the tests use what patients see.
const configs = <String, Map<String, dynamic>>{
  'echoes_of_joy': {'cards': ['sunrise', 'tea'], 'reflectionPrompt': 'Which card felt good today?'},
};

void main() {
  setUpAll(() => AmbientSound.enabled = false);
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.resetPhysicalSize());

  test('every catalogue id has a game, unknown ids do not', () {
    for (final id in gameIds) {
      expect(buildGame(id, config: const {}, lang: 'en', onDone: (_) {}), isNotNull, reason: id);
    }
    expect(buildGame('nope', config: const {}, lang: 'en', onDone: (_) {}), isNull);
  });

  testWidgets('every game opens with empty config and closing reports an unfinished session', (tester) async {
    for (final id in gameIds) {
      GameResult? r;
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame(id, config: const {}, lang: 'en', onDone: (x) => r = x)!)));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byTooltip('Close'));
      expect(r, isNotNull, reason: id);
      expect(r!.completed, isFalse, reason: id);
    }
  });

  testWidgets('Echoes of Joy: matching all pairs then reflecting returns free text', (tester) async {
    GameResult? r;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('echoes_of_joy', config: configs['echoes_of_joy']!, lang: 'en', onDone: (x) => r = x)!)));
    // Open the first hidden card, then try each other hidden card until it matches.
    Finder hidden() => find.bySemanticsLabel(RegExp(r'^Hidden card'));
    var k = 0;
    for (var guard = 0; guard < 30 && hidden().evaluate().length >= 2; guard++) {
      final before = hidden().evaluate().length;
      await tester.tap(hidden().at(0));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(hidden().at(k));
      await tester.pump(const Duration(milliseconds: 1000));
      k = hidden().evaluate().length < before ? 0 : k + 1;
    }
    await tester.pumpAndSettle();
    expect(find.text('Which card felt good today?'), findsOneWidget);
    await tester.tap(find.textContaining('Tea'));
    await tester.enterText(find.byType(TextField), 'Morning tea with my sister');
    await tester.tap(find.text('Finish'));
    expect(r!.completed, isTrue);
    expect(r!.metrics['pairsFound'], 2);
    expect(r!.freeText, 'Tea — Morning tea with my sister');
  });

  testWidgets('Bangla labels are used when lang is bn', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('echoes_of_joy', config: configs['echoes_of_joy']!, lang: 'bn', onDone: (_) {})!)));
    expect(find.text('আনন্দের প্রতিধ্বনি'), findsOneWidget);
  });

  test('only the Games section\'s games are buildable; retired ids return null', () {
    expect(gameIds, ['echoes_of_joy']);
    expect(buildGame('a_retired_game', config: const {}, lang: 'en', onDone: (_) {}), isNull);
  });

}
