import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/mindpulse_games.dart';
import 'package:mindpulse_games/src/games/fresh_slash/fresh_slash.dart';

class SlashHost {
  final sessions = <GameResult>[];
  final progress = <Map<String, dynamic>>[];
  final settings = <GameSettingsData>[];
  int exits = 0;

  GameHost host({Map<String, dynamic>? saved, GameSettingsData s = const GameSettingsData()}) => GameHost(
        settings: s,
        progress: saved,
        feelingPromptsLeft: 0,
        onSession: sessions.add,
        onExit: () => exits++,
        onSettingsChanged: settings.add,
        onProgress: progress.add,
      );
}

Future<void> pumpSlash(WidgetTester tester, GameHost host, {String? mode, String lang = 'en'}) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('fresh_slash', config: const {}, lang: lang, host: host, mode: mode)!)));
  await tester.pump(const Duration(milliseconds: 50));
}

/// Let [seconds] of game time pass (frames of 100 ms).
Future<void> wait(WidgetTester tester, double seconds) async {
  for (var i = 0; i < (seconds * 10).round(); i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Play for [seconds], swiping straight across the orchard at a few heights every quarter second.
Future<void> swipeFor(WidgetTester tester, double seconds) async {
  final field = tester.getRect(find.bySemanticsLabel(RegExp('^Orchard')));
  var stamp = Duration.zero;
  final heights = [0.2, 0.3, 0.4];
  for (var i = 0; i < (seconds * 4).round(); i++) {
    // (A frame counts at most 100 ms of game time.)
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 50));
    final y = field.top + field.height * heights[i % 3];
    stamp += const Duration(milliseconds: 250);
    final g = await tester.createGesture();
    await g.down(Offset(field.left + 2, y), timeStamp: stamp);
    for (var k = 1; k <= 6; k++) {
      stamp += const Duration(milliseconds: 15);
      await g.moveTo(Offset(field.left + 2 + k * (field.width - 4) / 6, y), timeStamp: stamp);
    }
    await g.up();
  }
}

void main() {
  setUpAll(() {
    GameSound.enabled = false;
    FreshSlashGame.debugSeed = 3;
  });
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.resetPhysicalSize());

  testWidgets('Frenzy: 60 seconds of slicing with a timer and points, then the end sheet and the session numbers', (tester) async {
    final h = SlashHost();
    final played = <String>[];
    GameSound.debugOnPlay = played.add;
    addTearDown(() => GameSound.debugOnPlay = null);
    await pumpSlash(tester, h.host(), mode: 'frenzy');
    await tester.tap(find.text('Skip')); // the optional "how tense?" first
    await tester.pump();
    expect(find.bySemanticsLabel('60 seconds left'), findsOneWidget);
    expect(find.bySemanticsLabel('0 points'), findsOneWidget);

    await swipeFor(tester, 30);
    expect(played.where((s) => s.startsWith('fx_slice')), isNotEmpty);
    expect(played, contains('fx_whoosh'));
    expect(find.bySemanticsLabel('0 points'), findsNothing);
    expect(h.sessions, isEmpty);

    await swipeFor(tester, 29);
    await wait(tester, 2);
    expect(played, contains('fx_round'));
    expect(find.text('And now — how frustrated or tense do you feel?'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pump();
    await tester.tap(find.text('Skip')); // the breaths
    await tester.pump();
    expect(find.text('Feeling lighter? You let some of that out.'), findsOneWidget);
    await tester.tap(find.text('Back to games'));
    await tester.pump();
    final s = h.sessions.single;
    expect(s.completed, isTrue);
    expect(s.mode, 'frenzy');
    final m = s.metrics;
    expect(m.keys, containsAll(['mode', 'fruitsSliced', 'fruitsMissed', 'combos', 'maxCombo', 'swipes', 'meanSwipeSpeedPxS', 'swipeSpeedStd', 'sessionLengthS']));
    expect(m.containsKey('frustrationBefore'), isFalse);
    expect(m['fruitsSliced'] as int, greaterThan(10));
    expect(m['swipes'] as int, greaterThan(100));
    expect(m['meanSwipeSpeedPxS'] as int, greaterThan(1000));
    expect(h.exits, 1);
  });

  testWidgets('Frenzy: how tense before, a 60-second round, how tense after, breathing, a kind message (no support pop-up)', (tester) async {
    final h = SlashHost();
    await pumpSlash(tester, h.host());
    expect(find.text('How frustrated or tense do you feel?'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('2'));
    await tester.pump();
    expect(find.bySemanticsLabel('60 seconds left'), findsOneWidget);

    await wait(tester, 61);
    expect(find.text('And now — how frustrated or tense do you feel?'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('5, a lot'));
    await tester.pump();

    // Even "5, a lot" goes straight on to breathing: nothing pops up over the game.
    expect(find.textContaining('Still feeling a lot'), findsNothing);
    expect(find.text('Get support now'), findsNothing);
    expect(find.text('Not now'), findsNothing);
    expect(find.text('Breathe in…'), findsOneWidget);
    expect(find.text('Breath 1 of 3'), findsOneWidget);
    await wait(tester, 4.5);
    expect(find.text('… and out'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pump();

    expect(find.text('Feeling lighter? You let some of that out.'), findsOneWidget);
    await tester.tap(find.text('Back to games'));
    await tester.pump();
    final s = h.sessions.single;
    expect(s.mode, 'frenzy');
    expect(s.completed, isTrue);
    expect(s.metrics['frustrationBefore'], 2);
    expect(s.metrics['frustrationAfter'], 5);
    expect(s.metrics['frustrationDelta'], 3);
  });

  testWidgets('two very tense rounds in a row: still no support pop-up, both rounds are logged', (tester) async {
    final h = SlashHost();
    await pumpSlash(tester, h.host());
    for (var round = 0; round < 2; round++) {
      await tester.tap(find.bySemanticsLabel('5, a lot'));
      await tester.pump();
      await wait(tester, 61);
      await tester.tap(find.bySemanticsLabel('5, a lot'));
      await tester.pump();
      expect(find.textContaining('Still feeling a lot'), findsNothing);
      expect(find.text('Breathe in…'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await tester.pump();
      expect(find.text('Feeling lighter? You let some of that out.'), findsOneWidget);
      await tester.tap(find.text(round == 0 ? 'Play again' : 'Back to games'));
      await tester.pump();
    }
    expect(h.sessions, hasLength(2));
    expect(h.sessions.every((s) => s.metrics['frustrationAfter'] == 5), isTrue);
  });

  testWidgets('with the questions skipped: the breaths finish by themselves', (tester) async {
    final h = SlashHost();
    await pumpSlash(tester, h.host());
    await tester.tap(find.text('Skip'));
    await tester.pump();
    await wait(tester, 61);
    await tester.tap(find.text('Skip'));
    await tester.pump();
    expect(find.text('Breathe in…'), findsOneWidget);
    await wait(tester, breathCycles * breathSeconds + 0.5);
    expect(find.text('Feeling lighter? You let some of that out.'), findsOneWidget);
    await tester.tap(find.text('Back to games'));
    await tester.pump();
    final m = h.sessions.single.metrics;
    expect(m.containsKey('frustrationBefore'), isFalse);
    expect(m.containsKey('frustrationAfter'), isFalse);
    expect(m.containsKey('frustrationDelta'), isFalse);
  });

  for (final old in ['release', 'zen']) {
    testWidgets('an old $old link or saved state opens Frenzy, with no error', (tester) async {
      final h = SlashHost();
      await pumpSlash(tester, h.host(saved: {'mode': old}), mode: old);
      expect(tester.takeException(), isNull);
      expect(find.text('How frustrated or tense do you feel?'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await tester.pump();
      expect(find.bySemanticsLabel('60 seconds left'), findsOneWidget);
      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();
      await tester.tap(find.text('Exit'));
      await tester.pump();
      expect(h.sessions.single.mode, 'frenzy');
    });
  }

  testWidgets('"Tap to slice" is a switch in the pause sheet, saved with the settings', (tester) async {
    final h = SlashHost();
    await pumpSlash(tester, h.host(), mode: 'frenzy');
    await tester.tap(find.text('Skip'));
    await tester.pump();
    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    await tester.tap(find.text('Tap to slice (instead of swiping)'));
    await tester.pump();
    expect(h.settings.last.options['tapToSlice'], isTrue);
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp('Tap to slice is on')), findsOneWidget);

    // Tapping where fruit is slices it: tap all over the field for a while.
    final field = tester.getRect(find.bySemanticsLabel(RegExp('^Orchard')));
    final played = <String>[];
    GameSound.debugOnPlay = played.add;
    addTearDown(() => GameSound.debugOnPlay = null);
    for (var i = 0; i < 200 && !played.any((s) => s.startsWith('fx_slice')); i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tapAt(Offset(field.left + field.width * ((i * 0.37) % 1), field.top + field.height * (0.15 + (i * 0.23) % 0.4)));
    }
    expect(played.where((s) => s.startsWith('fx_slice')), isNotEmpty);
  });

  testWidgets('the 1–5 answers can be pressed by a screen reader, not only by touch', (tester) async {
    final semantics = tester.ensureSemantics();
    final h = SlashHost();
    await pumpSlash(tester, h.host());
    tester.semantics.tap(find.semantics.byLabel('3'));
    await tester.pump();
    expect(find.bySemanticsLabel('60 seconds left'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('Bangla', (tester) async {
    final h = SlashHost();
    await pumpSlash(tester, h.host(), lang: 'bn');
    expect(find.text('আপনি কতটা বিরক্ত বা চাপে আছেন?'), findsOneWidget);
    expect(find.text('ফ্রেশ স্ল্যাশ'), findsOneWidget);
  });
}
