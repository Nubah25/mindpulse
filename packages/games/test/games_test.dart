import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/mindpulse_games.dart';
import 'package:mindpulse_games/src/games/echoes_of_joy.dart' show nextEchoesLevel;

/// Seed content (apps/api/prisma/seed-data.ts) so the tests use what patients see.
const configs = <String, Map<String, dynamic>>{
  'echoes_of_joy': {'cards': ['sunrise', 'tea'], 'reflectionPrompt': 'Which card felt good today?'},
};

/// Records what a game sends back to its host.
class FakeHost {
  final sessions = <GameResult>[];
  final settings = <GameSettingsData>[];
  final progress = <Map<String, dynamic>>[];
  final checkpoints = <GameResult>[];
  int exits = 0;

  GameHost host({int feelingPromptsLeft = 2, GameSettingsData s = const GameSettingsData(), Map<String, dynamic>? saved, bool withCheckpoints = false}) => GameHost(
        settings: s,
        feelingPromptsLeft: feelingPromptsLeft,
        progress: saved,
        onSession: sessions.add,
        onExit: () => exits++,
        onSettingsChanged: settings.add,
        onProgress: progress.add,
        onCheckpoint: withCheckpoints ? checkpoints.add : null,
      );
}

Future<void> pumpGame(WidgetTester tester, String id, GameHost host, {String lang = 'en'}) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame(id, config: configs[id] ?? const {}, lang: lang, host: host)!)));
  await tester.pump(const Duration(milliseconds: 50));
}

/// Plays Echoes of Joy until every pair is matched (tries each hidden card against the first).
Future<void> matchAllPairs(WidgetTester tester) async {
  Finder hidden() => find.bySemanticsLabel(RegExp(r'^Hidden card'));
  var k = 0;
  for (var guard = 0; guard < 400 && hidden().evaluate().length >= 2; guard++) {
    final before = hidden().evaluate().length;
    await tester.tap(hidden().at(0));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(hidden().at(k));
    await tester.pump(const Duration(milliseconds: 1000));
    k = hidden().evaluate().length < before ? 0 : k + 1;
  }
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GameSound.enabled = false);
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.resetPhysicalSize());

  test('every catalogue id has a game, unknown ids do not', () {
    for (final id in gameIds) {
      expect(buildGame(id, config: const {}, lang: 'en', onDone: (_) {}), isNotNull, reason: id);
    }
    expect(buildGame('nope', config: const {}, lang: 'en', onDone: (_) {}), isNull);
  });

  test('only the Games section\'s games are buildable; retired ids return null', () {
    expect(gameIds, ['echoes_of_joy', 'mindword', 'candy_bloom', 'fresh_slash', 'mood_canvas']);
    expect(buildGame('a_retired_game', config: const {}, lang: 'en', onDone: (_) {}), isNull);
  });

  group('the game shell', () {
    testWidgets('top bar: back, title, sound and pause; back opens the pause sheet first', (tester) async {
      final f = FakeHost();
      await pumpGame(tester, 'echoes_of_joy', f.host());
      expect(find.text('Echoes of Joy'), findsOneWidget);
      expect(find.byTooltip('Sound on — turn off'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Paused'), findsOneWidget);
      for (final b in ['Resume', 'How to play', 'Restart', 'Exit']) {
        expect(find.text(b), findsOneWidget, reason: b);
      }
      await tester.tap(find.text('How to play'));
      await tester.pump();
      expect(find.textContaining('There is no timer'), findsOneWidget);
      await tester.tap(find.text('Resume'));
      await tester.pumpAndSettle();
      expect(find.text('Paused'), findsNothing);
      expect(f.exits, 0);
    });

    testWidgets('the sheets meet tap-target, label and contrast guidelines (no unlabelled backdrop button)', (tester) async {
      final semantics = tester.ensureSemantics();
      final f = FakeHost();
      await pumpGame(tester, 'echoes_of_joy', f.host());
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });

    testWidgets('leaving within 30 s logs an unfinished session and closes (no end sheet)', (tester) async {
      final f = FakeHost();
      await pumpGame(tester, 'echoes_of_joy', f.host());
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exit'));
      await tester.pumpAndSettle();
      expect(f.exits, 1);
      expect(f.sessions.single.completed, isFalse);
      expect(f.sessions.single.metrics, containsPair('sessionLengthS', isA<int>()));
      expect(f.sessions.single.mode, 'classic');
    });

    testWidgets('leaving after 30 s shows the end sheet first: a warm line, soft stats, never "you lost"', (tester) async {
      final f = FakeHost();
      final start = DateTime(2026, 12, 14, 10);
      var now = start;
      await withClock(Clock(() => now), () async {
        await pumpGame(tester, 'echoes_of_joy', f.host());
        now = start.add(const Duration(seconds: 45));
        await tester.tap(find.byTooltip('Pause'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Exit'));
        await tester.pumpAndSettle();
        expect(find.text('Thanks for taking a moment for yourself.'), findsOneWidget);
        expect(find.textContaining('pairs found'), findsOneWidget);
        expect(find.textContaining(RegExp('lost|fail|game over', caseSensitive: false)), findsNothing);
        expect(f.exits, 0);
        await tester.tap(find.text('Back to games'));
        await tester.pumpAndSettle();
        expect(f.exits, 1);
        expect(f.sessions.single.metrics['sessionLengthS'], 45);
      });
    });

    testWidgets('finishing: the end sheet with "How do you feel now?" (optional), then Play again logs it and starts fresh', (tester) async {
      final f = FakeHost();
      await pumpGame(tester, 'echoes_of_joy', f.host());
      await matchAllPairs(tester);
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      expect(find.text('Lovely — you found every pair.'), findsOneWidget);
      expect(find.text('6 pairs found'), findsOneWidget);
      expect(find.text('How do you feel now? (optional)'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Good'));
      await tester.pump();
      await tester.tap(find.text('Play again'));
      await tester.pumpAndSettle();
      expect(f.sessions.single.completed, isTrue);
      expect(f.sessions.single.feelingAfter, 4);
      expect(f.exits, 0);
      // A fresh deck, sized by how that round went (the shuffle decides how many tries the brute-force round took).
      final next = nextEchoesLevel(0, pairs: 6, mismatches: f.sessions.single.metrics['mismatches']! as int);
      expect(find.bySemanticsLabel(RegExp(r'^Hidden card')), findsNWidgets(const [12, 16, 20][next]));
    });

    testWidgets('no feeling question once the day\'s two are used', (tester) async {
      final f = FakeHost();
      await pumpGame(tester, 'echoes_of_joy', f.host(feelingPromptsLeft: 0));
      await matchAllPairs(tester);
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      expect(find.text('How do you feel now? (optional)'), findsNothing);
    });

    testWidgets('the sound toggle and volumes are saved through the host', (tester) async {
      final f = FakeHost();
      await pumpGame(tester, 'echoes_of_joy', f.host());
      await tester.tap(find.byTooltip('Sound on — turn off'));
      await tester.pump();
      expect(f.settings.last.soundOn, isFalse);
      expect(find.byTooltip('Sound off — turn on'), findsOneWidget);
      await tester.tap(find.byTooltip('Sound off — turn on'));
      await tester.pump();
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      expect(find.byType(Slider), findsOneWidget); // one sound setting: no music slider
      expect(find.text('Sound'), findsOneWidget);
      expect(find.text('Volume'), findsOneWidget);
      await tester.drag(find.byType(Slider).last, const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(f.settings.last.volume, lessThan(0.6));
    });

    testWidgets('the app going to the background pauses the game', (tester) async {
      final f = FakeHost();
      await pumpGame(tester, 'echoes_of_joy', f.host());
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pumpAndSettle();
      expect(find.text('Paused'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    testWidgets('the system back gesture opens the pause sheet; a second back leaves', (tester) async {
      final f = FakeHost();
      await pumpGame(tester, 'echoes_of_joy', f.host());
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Paused'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(f.exits, 1);
    });

    testWidgets('checkpoints: the session so far goes to the host as a draft, then the finished one until it is logged', (tester) async {
      final f = FakeHost();
      await pumpGame(tester, 'echoes_of_joy', f.host(withCheckpoints: true));
      await tester.pump(GameShell.checkpointEvery);
      expect(f.checkpoints, hasLength(1));
      expect(f.checkpoints.last.completed, isFalse);
      expect(f.checkpoints.last.metrics['sessionLengthS'], greaterThanOrEqualTo(15));
      // The tab is hidden (it may never come back): a checkpoint straight away.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pumpAndSettle();
      expect(f.checkpoints.length, greaterThan(1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resume'));
      await tester.pumpAndSettle();

      await matchAllPairs(tester);
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      await tester.pump(GameShell.checkpointEvery);
      expect(f.checkpoints.last.completed, isTrue); // on the end sheet: the finished result
      expect(f.sessions, isEmpty);
      await tester.tap(find.text('Back to games'));
      await tester.pumpAndSettle();
      expect(f.sessions.single.completed, isTrue);
      final n = f.checkpoints.length;
      await tester.pump(GameShell.checkpointEvery);
      expect(f.checkpoints, hasLength(n)); // logged: no more drafts of it
      expect(f.checkpoints.every((c) => c.feelingAfter == null), isTrue);
    });

    testWidgets('no checkpoints for a host that does not ask for them', (tester) async {
      final f = FakeHost();
      await pumpGame(tester, 'echoes_of_joy', f.host());
      await tester.pump(GameShell.checkpointEvery * 2);
      expect(f.checkpoints, isEmpty);
    });

    testWidgets('Escape on a keyboard does what back does; a dialog on top closes first', (tester) async {
      final f = FakeHost();
      await pumpGame(tester, 'echoes_of_joy', f.host());
      final ctx = tester.element(find.text('Echoes of Joy').first);
      showDialog<void>(context: ctx, builder: (_) => const AlertDialog(content: Text('A dialog')));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('A dialog'), findsNothing);
      expect(find.text('Paused'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Paused'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(f.exits, 1);
    });
  });

  testWidgets('Echoes of Joy: matching all pairs then reflecting returns free text (older hosts still work)', (tester) async {
    GameResult? r;
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('echoes_of_joy', config: configs['echoes_of_joy']!, lang: 'en', onDone: (x) => r = x)!)));
    await matchAllPairs(tester);
    expect(find.text('Which card felt good today?'), findsOneWidget);
    await tester.tap(find.textContaining('Tea'));
    await tester.enterText(find.byType(TextField), 'Morning tea with my sister');
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to games'));
    await tester.pumpAndSettle();
    expect(r!.completed, isTrue);
    expect(r!.metrics['pairsFound'], 6);
    expect(r!.metrics['gridSize'], '3x4');
    expect(r!.freeText, 'Tea — Morning tea with my sister');
  });

  testWidgets('Bangla labels are used when lang is bn', (tester) async {
    await pumpGame(tester, 'echoes_of_joy', FakeHost().host(), lang: 'bn');
    expect(find.text('আনন্দের প্রতিধ্বনি'), findsOneWidget);
    expect(find.byTooltip('ফিরে যান'), findsOneWidget);
  });

  group('Echoes of Joy', () {
    test('adaptive board: up after an easy round, down after a hard one, never past 3×4 or 4×5', () {
      expect(nextEchoesLevel(0, pairs: 6, mismatches: 4), 1); // easy → 4×4
      expect(nextEchoesLevel(1, pairs: 8, mismatches: 12), 1); // so-so → same
      expect(nextEchoesLevel(1, pairs: 8, mismatches: 20), 0); // hard → 3×4
      expect(nextEchoesLevel(2, pairs: 10, mismatches: 0), 2);
      expect(nextEchoesLevel(0, pairs: 6, mismatches: 30), 0);
    });

    for (final (level, cards) in [(0, 12), (1, 16), (2, 20)]) {
      testWidgets('saved level $level → $cards cards that fit a 360-wide phone, each at least 56 dp', (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('echoes_of_joy', config: configs['echoes_of_joy']!, lang: 'en', host: FakeHost().host(saved: {'level': level}))!)));
        await tester.pump(const Duration(milliseconds: 50));
        final hidden = find.bySemanticsLabel(RegExp(r'^Hidden card'));
        expect(hidden, findsNWidgets(cards));
        expect(tester.takeException(), isNull);
        final size = tester.getSize(hidden.first);
        expect(size.width, greaterThanOrEqualTo(56));
        expect(size.height, greaterThanOrEqualTo(56));
      });
    }

    testWidgets('finishing saves the next board size as progress', (tester) async {
      final f = FakeHost();
      await pumpGame(tester, 'echoes_of_joy', f.host());
      await matchAllPairs(tester);
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      expect(f.progress.single, containsPair('level', isA<int>()));
    });

    testWidgets('first launch: "How to play" shows by itself; "Let\'s play" starts the game', (tester) async {
      final f = FakeHost();
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('echoes_of_joy', config: configs['echoes_of_joy']!, lang: 'en', host: GameHost(firstLaunch: true, onSession: f.sessions.add, onExit: () {}))!)));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text("Let's play"), findsOneWidget);
      expect(find.textContaining('There is no timer'), findsOneWidget);
      await tester.tap(find.text("Let's play"));
      await tester.pumpAndSettle();
      expect(find.text("Let's play"), findsNothing);
    });
  });

  testWidgets('every game has a logo that renders, small sizes too, and the logos are decorative', (tester) async {
    for (final id in GameLogo.files.keys) {
      for (final size in const [96.0, 64.0, 28.0]) {
        await tester.pumpWidget(MaterialApp(home: Center(child: GameLogo(id, size: size))));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$id at $size');
        expect(tester.getSize(find.byType(GameLogo)), Size(size, size));
      }
    }
    // Below 32 dp, MindWord's sparkle and Fresh Slash's juice drops are left out.
    expect(GameLogo.assetFor('mindword', size: 28), endsWith('mindword-small.svg'));
    expect(GameLogo.assetFor('fresh_slash', size: 28), endsWith('fresh-slash-small.svg'));
    expect(GameLogo.assetFor('mindword', size: 64), endsWith('mindword.svg'));
    // A retired game: a neutral placeholder, never a broken image.
    await tester.pumpWidget(const MaterialApp(home: Center(child: GameLogo('a_retired_game', size: 40))));
    expect(find.byIcon(Icons.sports_esports_rounded), findsOneWidget);
    // Standing alone, a logo is labelled "<Game name> logo".
    await tester.pumpWidget(const MaterialApp(home: Center(child: GameLogo('echoes_of_joy', label: 'Echoes of Joy logo'))));
    expect(find.bySemanticsLabel('Echoes of Joy logo'), findsOneWidget);
  });

  testWidgets('the game top bar and end sheet show the game logo', (tester) async {
    final f = FakeHost();
    await pumpGame(tester, 'echoes_of_joy', f.host());
    expect(find.byWidgetPredicate((w) => w is GameLogo && w.id == 'echoes_of_joy' && w.size == 28), findsOneWidget);
    await matchAllPairs(tester);
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    expect(find.byWidgetPredicate((w) => w is GameLogo && w.size == 36), findsOneWidget);
  });
}
