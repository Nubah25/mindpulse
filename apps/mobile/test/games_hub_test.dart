// The Games hub on the phone: the current games, and old links to retired games.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/features/games/games_screen.dart';

import 'phase4_test.dart' as h;

h.FakeApi gamesApi() {
  final f = h.FakeApi();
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
}
