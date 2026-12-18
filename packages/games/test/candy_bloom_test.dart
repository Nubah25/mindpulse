import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/mindpulse_games.dart';
import 'package:mindpulse_games/src/games/candy_bloom/engine.dart';

import 'games_test.dart' show FakeHost;

/// Small gardens for the tests: a score of 1 finishes on the first move; 999 roses never finish.
Level easy(int id) => Level(id: id, moves: 10, seed: 40 + id, goals: const [Goal(GoalKind.score, count: 1)], stars: const [10, 20, 30]);
Level never(int id, {int moves = 1}) => Level(id: id, moves: moves, seed: 40 + id, goals: const [Goal(GoalKind.collect, piece: 0, count: 999)], stars: const [10, 20, 30]);

Map<String, dynamic> config(List<Level> levels) => jsonDecode(jsonEncode({'levels': [for (final l in levels) l.toJson()]})) as Map<String, dynamic>;

Future<void> pumpCandy(WidgetTester tester, GameHost host, {String? mode, List<Level>? levels, double width = 420, String lang = 'en'}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(const SizedBox()); // a fresh game each time, never the last one's state
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('candy_bloom', config: levels == null ? const {} : config(levels), lang: lang, host: host, mode: mode)!)));
  await tester.pump(const Duration(milliseconds: 50));
}

/// The garden in play, rebuilt from the progress the game saved.
Garden saved(FakeHost f, List<Level> levels) {
  final current = f.progress.last['current'] as Map;
  final l = levels.firstWhere((l) => l.id == current['level']);
  return Garden.fromJson(current['narrow'] == true ? l.narrowed(7) : l, current['garden'])!;
}

Finder cell(Garden g, int c) => find.bySemanticsLabel(RegExp(', row ${g.y(c) + 1}, column ${g.x(c) + 1}(,|\$)'));

/// Tap one flower, then its neighbour, and let the move play out.
Future<void> tapSwap(WidgetTester tester, Garden g, (int, int) m) async {
  await tester.tap(cell(g, m.$1));
  await tester.pump();
  await tester.tap(cell(g, m.$2));
  await tester.pump(const Duration(milliseconds: 160));
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  setUpAll(() => GameSound.enabled = false);
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.resetPhysicalSize());

  testWidgets('Garden Levels: the path, a garden finished with stars, the session logged, the next garden opens', (tester) async {
    final f = FakeHost();
    final played = <String>[];
    GameSound.debugOnPlay = played.add;
    addTearDown(() => GameSound.debugOnPlay = null);
    final levels = [easy(7), easy(8), easy(9)];
    await pumpCandy(tester, f.host(), mode: 'levels', levels: levels);
    expect(find.text('Garden Levels'), findsOneWidget);
    expect(find.bySemanticsLabel('Garden 1, ready to play'), findsOneWidget);
    expect(find.bySemanticsLabel('Garden 2, not open yet'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Garden 1, ready to play'));
    await tester.pump();
    expect(find.text('Level 1'), findsOneWidget);
    expect(find.bySemanticsLabel('10 moves left'), findsOneWidget);
    expect(f.progress.last['resume'], {'label': 'Level 1', 'labelBn': 'লেভেল ১'});

    final g = saved(f, levels);
    await tapSwap(tester, g, g.findMove()!);
    expect(find.text('Garden 1 is in bloom!'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^[123] of 3 stars$')), findsOneWidget);
    expect(played, containsAll(['fx_swish', 'fx_garden']));
    expect(played.any((s) => s.startsWith('fx_bloom') || s == 'fx_shimmer'), isTrue);

    expect(f.sessions, hasLength(1));
    final s = f.sessions.single;
    expect(s.completed, isTrue);
    expect(s.mode, 'levels');
    expect(s.metrics['levelId'], 7);
    expect(s.metrics['movesUsed'], 1);
    expect(s.metrics['stars'], greaterThanOrEqualTo(1));
    for (final k in ['score', 'matches', 'cascadesMax', 'specialsCreated', 'invalidSwaps', 'hintsShown', 'extraMovesUsed', 'timeBetweenMovesMsMean', 'timeBetweenMovesMsStd', 'bloomsGrown', 'sessionLengthS']) {
      expect(s.metrics.containsKey(k), isTrue, reason: k);
    }
    expect(f.progress.last['reached'], 1);
    expect((f.progress.last['stars'] as Map)['7'], greaterThanOrEqualTo(1));

    await tester.tap(find.text('Next garden'));
    await tester.pump();
    expect(find.text('Level 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Back').first, warnIfMissed: false);
  });

  testWidgets('out of moves: five more moves once, then a kind "try again" (logged as unfinished)', (tester) async {
    final f = FakeHost();
    final levels = [never(3)];
    await pumpCandy(tester, f.host(), mode: 'levels', levels: levels);
    await tester.tap(find.bySemanticsLabel('Garden 1, ready to play'));
    await tester.pump();
    var g = saved(f, levels);
    await tapSwap(tester, g, g.findMove()!);
    expect(find.text('So close! Here are 5 more moves 🌸'), findsOneWidget);
    expect(find.textContaining('lost'), findsNothing);
    await tester.tap(find.text('Keep going'));
    await tester.pump();
    expect(find.bySemanticsLabel('5 moves left'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      g = saved(f, levels);
      await tapSwap(tester, g, g.findMove()!);
    }
    expect(find.text("Let's try that garden again"), findsOneWidget);
    expect(find.text('Keep going'), findsNothing); // the extra moves are offered once per attempt
    expect(f.sessions, isEmpty);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(f.sessions, hasLength(1));
    expect(f.sessions.single.completed, isFalse);
    expect(f.sessions.single.metrics['extraMovesUsed'], 5);
    expect(f.sessions.single.metrics['movesUsed'], 6);
    expect(f.sessions.single.metrics['stars'], 0);
    expect(find.bySemanticsLabel('1 moves left'), findsOneWidget); // a fresh attempt
  });

  testWidgets('a swap that makes no line slips back: no move used, counted as an invalid swap', (tester) async {
    final f = FakeHost();
    final levels = [easy(5)];
    await pumpCandy(tester, f.host(), mode: 'levels', levels: levels);
    await tester.tap(find.bySemanticsLabel('Garden 1, ready to play'));
    await tester.pump();
    final g = saved(f, levels);
    final all = g.allMoves().toSet();
    late (int, int) bad;
    outer:
    for (var c = 0; c < g.cells.length; c++) {
      for (final n in [c + 1, c + g.w]) {
        if (n < g.cells.length && g.adjacent(c, n) && !all.contains((c, n)) && !all.contains((n, c))) {
          bad = (c, n);
          break outer;
        }
      }
    }
    await tapSwap(tester, g, bad);
    expect(find.bySemanticsLabel('10 moves left'), findsOneWidget);
    expect(saved(f, levels).invalidSwaps, 1);
  });

  testWidgets('a swipe swaps two flowers', (tester) async {
    final f = FakeHost();
    final levels = [easy(6)];
    await pumpCandy(tester, f.host(), mode: 'levels', levels: levels);
    await tester.tap(find.bySemanticsLabel('Garden 1, ready to play'));
    await tester.pump();
    final g = saved(f, levels);
    final (a, b) = g.findMove()!;
    final from = tester.getCenter(cell(g, a)), to = tester.getCenter(cell(g, b));
    await tester.dragFrom(from, (to - from) * 0.8);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(find.text('Garden 1 is in bloom!'), findsOneWidget);
  });

  testWidgets('after 6 quiet seconds two flowers wiggle as a hint, and the hint is counted', (tester) async {
    final f = FakeHost();
    final levels = [never(4, moves: 10)];
    await pumpCandy(tester, f.host(), mode: 'levels', levels: levels);
    await tester.tap(find.bySemanticsLabel('Garden 1, ready to play'));
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp('try this one')), findsNothing);
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp('try this one')), findsNWidgets(2));
    final g = saved(f, levels);
    await tapSwap(tester, g, g.findMove()!);
    expect(f.progress.last['current']['hints'], 1);
  });

  testWidgets('a garden left part-way continues where it was (Continue opens it straight away)', (tester) async {
    final f = FakeHost();
    final levels = [easy(1), never(2, moves: 12)];
    final l = levels[1];
    final g = Garden.start(l);
    final m = g.findMove()!;
    g.swap(m.$1, m.$2);
    await pumpCandy(tester, f.host(saved: {
      'mode': 'levels',
      'reached': 1,
      'stars': {'1': 2},
      'current': {'level': 2, 'narrow': false, 'garden': g.toJson(), 'extraOffered': false, 'hints': 0},
    }), levels: levels);
    expect(find.text('Level 2'), findsOneWidget);
    expect(find.bySemanticsLabel('11 moves left'), findsOneWidget);
  });

  testWidgets('leaving a garden part-way logs it as unfinished; leaving from the path logs nothing', (tester) async {
    final f = FakeHost();
    final levels = [never(2, moves: 12)];
    await pumpCandy(tester, f.host(), mode: 'levels', levels: levels);
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.tap(find.text('Exit'));
    await tester.pump();
    expect(f.sessions, isEmpty);
    expect(f.exits, 1);

    final f2 = FakeHost();
    await pumpCandy(tester, f2.host(), mode: 'levels', levels: levels);
    await tester.tap(find.bySemanticsLabel('Garden 1, ready to play'));
    await tester.pump();
    final g = saved(f2, levels);
    await tapSwap(tester, g, g.findMove()!);
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.tap(find.text('Exit'));
    await tester.pump();
    expect(f2.sessions, hasLength(1));
    expect(f2.sessions.single.completed, isFalse);
    expect(f2.sessions.single.metrics['levelId'], 2);
  });

  testWidgets('an old Zen Garden link or saved state opens the path of gardens, quietly', (tester) async {
    final f = FakeHost();
    final levels = [easy(1), never(2, moves: 12)];
    await pumpCandy(tester, f.host(saved: {'mode': 'zen', 'reached': 1, 'stars': {'1': 2}}), mode: 'zen', levels: levels);
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('Garden 2, ready to play'), findsOneWidget);
    expect(find.textContaining('Zen'), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.tap(find.text('Exit'));
    await tester.pump();
    expect(f.sessions, isEmpty); // nothing was played, so nothing is logged
  });

  testWidgets('Play from the intro sheet (?mode=levels) opens the path even with a garden left part-way', (tester) async {
    final f = FakeHost();
    final levels = [easy(1), never(2, moves: 12)];
    final g = Garden.start(levels[1]);
    await pumpCandy(tester, f.host(saved: {
      'mode': 'levels',
      'reached': 1,
      'stars': {'1': 2},
      'current': {'level': 2, 'narrow': false, 'garden': g.toJson(), 'extraOffered': false, 'hints': 0},
    }), mode: 'levels', levels: levels);
    expect(find.bySemanticsLabel(RegExp(r'^Garden 2, ')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r' moves left$')), findsNothing);
  });

  testWidgets('a phone under 360 dp gets a 7 × 7 board; at 360 dp the cells are still large', (tester) async {
    final f = FakeHost();
    final levels = [easy(1)];
    await pumpCandy(tester, f.host(), mode: 'levels', levels: levels, width: 340);
    await tester.tap(find.bySemanticsLabel('Garden 1, ready to play'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel(RegExp(r', row 7, column 7(,|$)')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r', column 8(,|$)')), findsNothing);
    expect(f.progress.last['current']['narrow'], isTrue);
    final r = tester.getSemantics(find.bySemanticsLabel(RegExp(r', row 1, column 1(,|$)'))).rect;
    expect(r.width, greaterThanOrEqualTo(44));

    final f2 = FakeHost();
    await pumpCandy(tester, f2.host(), mode: 'levels', levels: levels, width: 360);
    await tester.tap(find.bySemanticsLabel('Garden 1, ready to play'));
    await tester.pump();
    final r2 = tester.getSemantics(find.bySemanticsLabel(RegExp(r', row 1, column 1(,|$)'))).rect;
    expect(r2.width, greaterThanOrEqualTo(40)); // 8 across 360 dp, well above the 24 px WCAG 2.2 minimum
    expect(find.bySemanticsLabel(RegExp(r', row 8, column 8(,|$)')), findsOneWidget);
  });

  testWidgets('screen readers: every cell says what it holds and where, and can be pressed', (tester) async {
    final handle = tester.ensureSemantics();
    final f = FakeHost();
    final levels = [easy(2)];
    await pumpCandy(tester, f.host(), mode: 'levels', levels: levels);
    tester.semantics.tap(find.semantics.byLabel('Garden 1, ready to play'));
    await tester.pump();
    final g = saved(f, levels);
    final (a, b) = g.findMove()!;
    final node = tester.getSemantics(cell(g, a));
    expect(node.label, matches(RegExp(r'^(rose heart|lemon star|mint leaf|berry circle|sky diamond|peach swirl|seed pod)')));
    expect(node, containsSemantics(isButton: true, hasTapAction: true));
    expect(find.bySemanticsLabel(RegExp(r'^rose points|points: 0 of 1$')), findsOneWidget);
    tester.semantics.tap(find.semantics.byLabel(RegExp(', row ${g.y(a) + 1}, column ${g.x(a) + 1}(,|\$)')));
    await tester.pump();
    tester.semantics.tap(find.semantics.byLabel(RegExp(', row ${g.y(b) + 1}, column ${g.x(b) + 1}(,|\$)')));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(find.text('Garden 1 is in bloom!'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the path and the cards meet the tap-target and contrast guidelines', (tester) async {
    final f = FakeHost();
    final levels = [never(3)];
    await pumpCandy(tester, f.host(), mode: 'levels', levels: levels, width: 360);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await tester.tap(find.bySemanticsLabel('Garden 1, ready to play'));
    await tester.pump();
    final g = saved(f, levels);
    await tapSwap(tester, g, g.findMove()!);
    expect(find.text('Keep going'), findsOneWidget);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });

  testWidgets('Bangla labels', (tester) async {
    final f = FakeHost();
    final levels = [easy(1)];
    await pumpCandy(tester, f.host(), mode: 'levels', levels: levels, lang: 'bn');
    expect(find.text('বাগানের লেভেল'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('বাগান ১, খেলার জন্য প্রস্তুত'));
    await tester.pump();
    expect(find.text('লেভেল ১'), findsOneWidget);
  });

  test('the 60 built-in gardens: bundled in the game and the same file the API seeds from', () {
    final game = File('assets/candy_bloom/levels.json').readAsStringSync();
    final api = File('../../apps/api/prisma/candy-bloom-levels.json').readAsStringSync();
    expect(api, game);
    final levels = (jsonDecode(game)['levels'] as List).map(Level.fromJson).toList();
    expect(levels, hasLength(60));
    expect(levels.every((l) => l != null), isTrue);
    expect([for (final l in levels) l!.id], List.generate(60, (i) => i + 1));
  });
}
