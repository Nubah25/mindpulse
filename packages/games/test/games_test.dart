import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/mindpulse_games.dart';

/// Seed content (apps/api/prisma/seed-data.ts) so the tests use what patients see.
const configs = <String, Map<String, dynamic>>{
  'breathsync': {'inhale': 1, 'hold': 1, 'exhale': 1, 'cycles': 2, 'sounds': ['rain', 'birds', 'stream']},
  'thought_cloud_sorter': {
    'negative': ['I always mess things up', 'Nobody cares about me'],
    'balanced': ['Small steps still count', 'Not everything is in my control'],
  },
  'echoes_of_joy': {'cards': ['sunrise', 'tea'], 'reflectionPrompt': 'Which card felt good today?'},
  'lantern_drift': {'prompt': 'Write or say one worry. Then let it float away.'},
  'tiny_steps_garden': {'quests': ['Drink a glass of water', 'Open a window for fresh air', 'Stretch for one minute'], 'perDay': 2},
  'perspective_lens': {'pastChallenges': ['A hard exam you got through']},
  'grounding_54321': {'scene': 'riverside', 'steps': [3, 2]},
  'gratitude_constellation': {'tags': ['family', 'friends', 'food'], 'maxPicks': 2},
  'echo_dialogue': {
    'story': [
      {'scene': 'A friend did not reply to your message.', 'harsh': 'They must hate me.', 'kind': 'They might just be busy.'},
    ],
  },
  'soundscape_weaver': {
    'orbs': [
      {'id': 'rain', 'tone': 'dark', 'social': 'solitary'},
      {'id': 'cafe', 'tone': 'bright', 'social': 'social'},
    ],
  },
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

  testWidgets('BreathSync: holding and releasing with the breath logs holdErrorStd', (tester) async {
    GameResult? r;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('breathsync', config: configs['breathsync']!, lang: 'en', onDone: (x) => r = x)!)));
    await tester.tap(find.text('Start'));
    await tester.pump();
    for (var cycle = 0; cycle < 2; cycle++) {
      final g = await tester.startGesture(tester.getCenter(find.textContaining('Press and hold')));
      await tester.pump(const Duration(milliseconds: 2100)); // in + hold
      await g.up();
      await tester.pump(const Duration(milliseconds: 1000)); // out
    }
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Finish'));
    expect(r!.completed, isTrue);
    expect(r!.metrics['holdErrorStd'], isA<double>());
    expect(r!.metrics['holdErrorStd'] as double, lessThan(0.5));
  });

  testWidgets('Thought Cloud Sorter: sorting every thought logs accuracy and negativeBiasRatio', (tester) async {
    GameResult? r;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('thought_cloud_sorter', config: configs['thought_cloud_sorter']!, lang: 'en', onDone: (x) => r = x)!)));
    const negatives = {'I always mess things up', 'Nobody cares about me'};
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
      final shown = negatives.any((n) => find.text('“$n”').evaluate().isNotEmpty);
      await tester.tap(find.text(shown ? 'Let it float away' : 'Keep it'));
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.tap(find.text('Finish'));
    expect(r!.completed, isTrue);
    expect(r!.metrics['accuracyNegative'], 1.0);
    expect(r!.metrics['accuracyBalanced'], 1.0);
    expect(r!.metrics['negativeBiasRatio'], isA<double>());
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

  testWidgets('Lantern Drift: released worries are counted and sent for the crisis check', (tester) async {
    GameResult? r;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('lantern_drift', config: configs['lantern_drift']!, lang: 'en', onDone: (x) => r = x)!)));
    await tester.enterText(find.byType(TextField), 'Exams next week');
    await tester.tap(find.text('Let it float away'));
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), 'Money');
    await tester.tap(find.text('Let it float away'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('I feel lighter'));
    expect(r!.completed, isTrue);
    expect(r!.metrics['lanterns'], 2);
    expect(r!.freeText, 'Exams next week\nMoney');
  });

  testWidgets('Tiny Steps Garden: completing today\'s steps logs questsDone and minutesToComplete', (tester) async {
    GameResult? r;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('tiny_steps_garden', config: configs['tiny_steps_garden']!, lang: 'en', onDone: (x) => r = x)!)));
    await tester.tap(find.text('Drink a glass of water'));
    await tester.tap(find.text('Stretch for one minute'));
    await tester.pump();
    await tester.tap(find.text('Plant my steps'));
    await tester.pump();
    await tester.tap(find.text('Drink a glass of water'));
    await tester.tap(find.text('Stretch for one minute'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('My garden is blooming'));
    expect(r!.completed, isTrue);
    expect(r!.metrics['questsDone'], 2);
    expect(r!.metrics['minutesToComplete'], isA<int>());
  });

  testWidgets('Perspective Lens: before/after ratings give a delta', (tester) async {
    GameResult? r;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('perspective_lens', config: configs['perspective_lens']!, lang: 'en', onDone: (x) => r = x)!)));
    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.tap(find.text('A hard exam you got through'));
    await tester.enterText(find.byType(TextField), 'I studied a bit every day');
    await tester.tap(find.text('Look through the lens'));
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.drag(find.byType(Slider), const Offset(-200, 0));
    await tester.pump();
    await tester.tap(find.text('Finish'));
    expect(r!.completed, isTrue);
    expect(r!.metrics['delta'] as int, lessThan(0));
    expect(r!.freeText, 'I studied a bit every day');
  });

  testWidgets('Grounding 5-4-3-2-1: taps through every step log inter-tap timing', (tester) async {
    GameResult? r;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('grounding_54321', config: configs['grounding_54321']!, lang: 'en', onDone: (x) => r = x)!)));
    final river = find.bySemanticsLabel('Tap when you notice one');
    for (var i = 0; i < 5; i++) {
      await tester.tap(river);
      await tester.pump(const Duration(milliseconds: 1200));
    }
    await tester.tap(find.text('Finish'));
    expect(r!.completed, isTrue);
    expect(r!.metrics['stepsDone'], 2);
    expect(r!.metrics['interTapStdMs'], isA<int>());
  });

  testWidgets('Gratitude Constellation: picks are limited and timed', (tester) async {
    GameResult? r;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('gratitude_constellation', config: configs['gratitude_constellation']!, lang: 'en', onDone: (x) => r = x)!)));
    await tester.pump(const Duration(milliseconds: 600));
    for (final t in ['Family', 'Food', 'Friends']) {
      await tester.tap(find.text(t));
      await tester.pump();
    }
    await tester.tap(find.text('Done'));
    await tester.pump();
    await tester.tap(find.text('Finish'));
    expect(r!.metrics['tagsChosen'], 2); // maxPicks
    expect(r!.metrics['firstTagLatencyMs'], isA<int>());
  });

  testWidgets('Echo Dialogue: choosing the harsh voice shows the kind echo and counts self-blame', (tester) async {
    GameResult? r;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('echo_dialogue', config: configs['echo_dialogue']!, lang: 'en', onDone: (x) => r = x)!)));
    await tester.tap(find.text('“They must hate me.”'));
    await tester.pump();
    expect(find.textContaining('Here is a kinder echo'), findsOneWidget);
    await tester.ensureVisible(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.tap(find.text('Finish'));
    expect(r!.completed, isTrue);
    expect(r!.metrics['selfBlameShare'], 1.0);
  });

  testWidgets('Soundscape Weaver: chosen orbs are counted by tone and social feel', (tester) async {
    GameResult? r;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('soundscape_weaver', config: configs['soundscape_weaver']!, lang: 'en', onDone: (x) => r = x)!)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Rain'));
    await tester.tap(find.text('Cafe'));
    await tester.pump();
    await tester.tap(find.text('Finish'));
    expect(r!.metrics, containsPair('dark', 1));
    expect(r!.metrics, containsPair('bright', 1));
    expect(r!.metrics, containsPair('social', 1));
    expect(r!.metrics['mix'], ['rain', 'cafe']);
  });

  testWidgets('Bangla labels are used when lang is bn', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('breathsync', config: configs['breathsync']!, lang: 'bn', onDone: (_) {})!)));
    expect(find.text('শুরু করুন'), findsOneWidget);
  });
}
