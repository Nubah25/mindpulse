import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/mindpulse_games.dart';
import 'package:mindpulse_games/src/games/fresh_slash/fresh_slash.dart';

class SlashHost {
  final sessions = <GameResult>[];
  final progress = <Map<String, dynamic>>[];
  final settings = <GameSettingsData>[];
  final support = <String>[];
  int exits = 0;

  GameHost host({Map<String, dynamic>? saved, GameSettingsData s = const GameSettingsData(), bool withSupport = true}) => GameHost(
        settings: s,
        progress: saved,
        feelingPromptsLeft: 0,
        onSession: sessions.add,
        onExit: () => exits++,
        onSettingsChanged: settings.add,
        onProgress: progress.add,
        onSupport: withSupport ? support.add : null,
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

String today() {
  final d = DateTime.now();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

void main() {
  setUpAll(() {
    GameSound.enabled = false;
    FreshSlashGame.debugSeed = 3;
  });
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.resetPhysicalSize());

  test('the support card rule: a 5 after that is higher than before, or a second 5 today', () {
    expect(needsSupportCard(before: 2, after: 5, fivesToday: 1), isTrue);
    expect(needsSupportCard(before: null, after: 5, fivesToday: 1), isTrue);
    expect(needsSupportCard(before: 5, after: 5, fivesToday: 1), isFalse, reason: 'not higher than before (and only one 5 counted)');
    expect(needsSupportCard(before: 5, after: 5, fivesToday: 2), isTrue);
    expect(needsSupportCard(before: 3, after: 4, fivesToday: 0), isFalse);
    expect(needsSupportCard(before: null, after: null, fivesToday: 2), isTrue);
  });

  testWidgets('Frenzy: 60 seconds of slicing with a timer and points, then the end sheet and the session numbers', (tester) async {
    final h = SlashHost();
    final played = <String>[];
    GameSound.debugOnPlay = played.add;
    addTearDown(() => GameSound.debugOnPlay = null);
    await pumpSlash(tester, h.host(), mode: 'frenzy');
    expect(find.bySemanticsLabel('60 seconds left'), findsOneWidget);
    expect(find.bySemanticsLabel('0 points'), findsOneWidget);

    await swipeFor(tester, 30);
    expect(played.where((s) => s.startsWith('fx_slice')), isNotEmpty);
    expect(played, contains('fx_whoosh'));
    expect(find.bySemanticsLabel('0 points'), findsNothing);
    expect(h.sessions, isEmpty);

    await swipeFor(tester, 31);
    expect(find.text('What a burst of energy!'), findsOneWidget);
    expect(played, contains('fx_round'));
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

  testWidgets('Release: how tense before, a 90-second round, how tense after, the support card, breathing, a kind message', (tester) async {
    final h = SlashHost();
    await pumpSlash(tester, h.host());
    expect(find.text('How frustrated or tense do you feel?'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('2'));
    await tester.pump();
    expect(find.bySemanticsLabel('90 seconds left'), findsOneWidget);

    await wait(tester, 91);
    expect(find.text('And now — how frustrated or tense do you feel?'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('5, a lot'));
    await tester.pump();
    expect(h.progress.last['fives'], {'day': today(), 'n': 1});

    expect(find.text('Still feeling a lot? Would you like to talk to MindPulse or open your Safe Box?'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('Safe Box'), findsOneWidget);
    expect(find.text('Get support now'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pump();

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
    expect(s.mode, 'release');
    expect(s.completed, isTrue);
    expect(s.metrics['frustrationBefore'], 2);
    expect(s.metrics['frustrationAfter'], 5);
    expect(s.metrics['frustrationDelta'], 3);
    expect(h.support, isEmpty);
  });

  testWidgets('the support card\'s Chat logs the round first, then asks the host to open the chat', (tester) async {
    final h = SlashHost();
    // A 5 already today: a 5 before this round is the second one.
    await pumpSlash(tester, h.host(saved: {'fives': {'day': today(), 'n': 1}}));
    await tester.tap(find.bySemanticsLabel('5, a lot'));
    await tester.pump();
    await wait(tester, 91);
    await tester.tap(find.bySemanticsLabel('3'));
    await tester.pump();
    expect(find.text('Chat'), findsOneWidget);
    await tester.tap(find.text('Chat'));
    await tester.pump();
    expect(h.support, ['chat']);
    final s = h.sessions.single;
    expect(s.metrics['frustrationBefore'], 5);
    expect(s.metrics['frustrationAfter'], 3);
    expect(s.metrics['frustrationDelta'], -2);
  });

  testWidgets('Release with the questions skipped: no support card, the breaths finish by themselves', (tester) async {
    final h = SlashHost();
    await pumpSlash(tester, h.host(withSupport: false));
    await tester.tap(find.text('Skip'));
    await tester.pump();
    await wait(tester, 91);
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

  testWidgets('Zen Orchard: no timer and no points; leaving logs the visit', (tester) async {
    final h = SlashHost();
    await pumpSlash(tester, h.host(), mode: 'zen');
    expect(find.text('How frustrated or tense do you feel?'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('seconds left')), findsNothing);
    expect(find.bySemanticsLabel(RegExp('points')), findsNothing);
    await swipeFor(tester, 20);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    await tester.tap(find.text('Exit'));
    await tester.pump();
    // Under 30 s: it closes straight away and logs the visit.
    final s = h.sessions.single;
    expect(s.mode, 'zen');
    expect(s.completed, s.metrics['fruitsSliced'] as int > 0);
    expect(h.exits, 1);
  });

  testWidgets('"Tap to slice" is a switch in the pause sheet, saved with the settings', (tester) async {
    final h = SlashHost();
    await pumpSlash(tester, h.host(), mode: 'frenzy');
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
    expect(find.bySemanticsLabel('90 seconds left'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('Bangla', (tester) async {
    final h = SlashHost();
    await pumpSlash(tester, h.host(), lang: 'bn');
    expect(find.text('আপনি কতটা বিরক্ত বা চাপে আছেন?'), findsOneWidget);
    expect(find.text('ফ্রেশ স্ল্যাশ'), findsOneWidget);
  });
}
