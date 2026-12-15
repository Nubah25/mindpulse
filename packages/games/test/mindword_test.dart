import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/mindpulse_games.dart';
import 'package:mindpulse_games/src/games/mindword/logic.dart';
import 'package:mindpulse_games/src/games/mindword/mindword.dart' show plantStage;

import 'games_test.dart' show FakeHost;

final _bank = WordBank.parse(File('assets/mindword/words.json').readAsStringSync(), File('assets/mindword/guesses.txt').readAsStringSync());
final _day = DateTime(2026, 12, 15, 10);

Future<void> pumpMindWord(WidgetTester tester, GameHost host, {String? mode, double width = 420, String lang = 'en'}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('mindword', config: const {}, lang: lang, host: host, mode: mode)!)));
  // The word list loads from the package's assets.
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
  await tester.pump(const Duration(milliseconds: 50));
}

/// The word in play, from the progress the game saved.
String currentWord(FakeHost f) => ((f.progress.last['current'] as Map)['puzzle'] as Map)['word'] as String;

Future<void> tapKey(WidgetTester tester, String letter) async {
  await tester.tap(find.bySemanticsLabel(letter.toUpperCase()));
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> type(WidgetTester tester, String text) async {
  for (final ch in text.split('')) {
    await tester.sendKeyEvent(LogicalKeyboardKey(LogicalKeyboardKey.keyA.keyId + ch.codeUnitAt(0) - 'a'.codeUnitAt(0)));
  }
  await tester.pump();
}

/// Plays one Clue Mode word to the end by tapping its letters.
Future<String> solveCurrent(WidgetTester tester, FakeHost f) async {
  final word = currentWord(f);
  for (final l in word.split('').toSet()) {
    await tapKey(tester, l);
  }
  await tester.pump(const Duration(milliseconds: 700));
  return word;
}

void main() {
  setUpAll(() => GameSound.enabled = false);
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.resetPhysicalSize());

  testWidgets('Clue Mode: pick a category, fill the word letter by letter, see its Word Card, and log the session', (tester) async {
    final f = FakeHost();
    final played = <String>[];
    GameSound.debugOnPlay = played.add;
    addTearDown(() => GameSound.debugOnPlay = null);
    await pumpMindWord(tester, f.host(), mode: 'clue');
    expect(find.text('Pick a category'), findsOneWidget);
    for (final c in ['Educational', 'Relaxing', 'Motivational', 'Peaceful', 'Vocabulary']) {
      expect(find.text(c), findsOneWidget, reason: c);
    }
    expect(find.text('0 of 60 words learned'), findsNWidgets(5));

    await tester.tap(find.text('Peaceful'));
    await tester.pump(const Duration(milliseconds: 300));
    final word = currentWord(f);
    final entry = _bank.lookup(word)!;
    expect(entry.category, 'peaceful');
    expect(entry.difficulty, 'easy'); // everyone starts at easy
    expect(find.text(entry.clue), findsOneWidget);
    expect(f.progress.last['resume'], {'label': 'Peaceful word', 'labelBn': 'শান্তিময় শব্দ'});

    // A wrong letter just fades: its key is greyed out, nothing else happens.
    final wrong = 'qxjzvkwy'.split('').firstWhere((l) => !word.contains(l));
    await tapKey(tester, wrong);
    expect(find.bySemanticsLabel('${wrong.toUpperCase()}, not in the word'), findsOneWidget);
    expect(played, contains('fx_soft'));

    await solveCurrent(tester, f);
    expect(played, contains('fx_pop'));
    expect(played, contains('fx_solve'));
    expect(find.text('You found it!'), findsOneWidget);
    expect(find.text(word), findsOneWidget);
    expect(find.text(entry.definition), findsOneWidget);
    expect(find.text(entry.affirmation), findsOneWidget); // peaceful words carry one
    expect(find.byTooltip('Hear "$word"'), findsOneWidget);
    expect(f.progress.last['current'], isNull); // nothing left to continue
    expect(f.progress.last['learned']['peaceful'], [word]);

    await tester.tap(find.text('Done for now'));
    await tester.pumpAndSettle();
    expect(find.text('Lovely — thanks for playing with words.'), findsOneWidget);
    expect(find.text('1 word met'), findsOneWidget);
    await tester.tap(find.text('Back to games'));
    await tester.pumpAndSettle();
    final m = f.sessions.single.metrics;
    expect(f.sessions.single.mode, 'clue');
    expect(m, containsPair('mode', 'clue'));
    expect(m, containsPair('category', 'peaceful'));
    expect(m, containsPair('difficulty', 'easy'));
    expect(m, containsPair('wordsAttempted', 1));
    expect(m, containsPair('wordsSolved', 1));
    expect(m, containsPair('hintsUsed', 0));
    expect(m, containsPair('revealsUsed', 0));
    expect(m, containsPair('wrongLettersMean', 1.0));
    expect(m, containsPair('wordsSaved', 0));
    expect(m.keys, containsAll(['timePerWordMsMean', 'timePerWordMsStd', 'sessionLengthS']));
    expect(m.keys.toSet().difference({
      'mode', 'category', 'difficulty', 'wordsAttempted', 'wordsSolved', 'hintsUsed', 'revealsUsed', 'wrongLettersMean',
      'timePerWordMsMean', 'timePerWordMsStd', 'dailyWordSolved', 'dailyWordTries', 'wordsSaved', 'sessionLengthS',
    }), isEmpty);
  });

  testWidgets('hints are free and counted; after 5 wrong letters help is offered; "Show me the word" is never a loss', (tester) async {
    final f = FakeHost();
    await pumpMindWord(tester, f.host(), mode: 'clue');
    await tester.tap(find.text('Relaxing'));
    await tester.pump(const Duration(milliseconds: 300));
    final word = currentWord(f);
    final entry = _bank.lookup(word)!;

    await tester.tap(find.text('Meaning'));
    await tester.pump();
    expect(find.text('Meaning: ${entry.definition}'), findsOneWidget);
    await tester.tap(find.text('Word shape'));
    await tester.pump();
    expect(find.text('A ${entry.pos} with ${word.length} letters'), findsOneWidget);

    expect(find.text('Want a little help?'), findsNothing);
    final wrongs = 'qxjzvkwyfgbpmh'.split('').where((l) => !word.contains(l)).take(5);
    for (final l in wrongs) {
      await tapKey(tester, l);
    }
    expect(find.text('Want a little help?'), findsOneWidget);
    await tester.tap(find.text('No thanks'));
    await tester.pump();
    expect(find.text('Want a little help?'), findsNothing);

    await tester.ensureVisible(find.text('Show me the word'));
    await tester.tap(find.text('Show me the word'));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Learned a new word!'), findsOneWidget);
    expect(f.progress.last['learned']['relaxing'], [word]); // a shown word still grows the plant

    await tester.tap(find.text('Next word'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(currentWord(f), isNot(word));
    expect(f.sessions, isEmpty); // a session is logged only when the person leaves
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exit'));
    await tester.pumpAndSettle();
    final metrics = f.sessions.single.metrics;
    expect(f.sessions.single.completed, isFalse);
    expect(metrics, containsPair('wordsAttempted', 2));
    expect(metrics, containsPair('wordsSolved', 0));
    expect(metrics, containsPair('hintsUsed', 2));
    expect(metrics, containsPair('revealsUsed', 1));
  });

  testWidgets('a word left part-way continues where it was, with a Continue label for the hub', (tester) async {
    final f = FakeHost();
    final p = CluePuzzle(_bank.lookup('tranquil')!)..guess('t')..guess('q');
    await pumpMindWord(tester, f.host(saved: {
      'current': {'mode': 'clue', 'category': 'relaxing', 'puzzle': p.toJson()},
      'learned': {'relaxing': List.generate(16, (i) => 'w$i')},
    }));
    expect(find.text(_bank.lookup('tranquil')!.clue), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Word, 8 letters: t _ _ _ q _ _ _')), findsOneWidget);
    await tapKey(tester, 'r');
    expect(currentWord(f), 'tranquil');
    expect(f.progress.last['resume'], isNotNull);
    expect(f.progress.last['learned']['relaxing'], hasLength(16)); // progress is kept, never reset
  });

  testWidgets('Word Card: save to My Words, filter by category, and review', (tester) async {
    final f = FakeHost();
    await pumpMindWord(tester, f.host(), mode: 'clue');
    await tester.tap(find.text('Vocabulary'));
    await tester.pump(const Duration(milliseconds: 300));
    final word = await solveCurrent(tester, f);
    await tester.tap(find.text('Save to My Words'));
    await tester.pump();
    expect(find.text('Saved to My Words'), findsOneWidget);
    expect(f.progress.last['saved'], [word]);

    // Back to the categories, then My Words.
    await tester.tap(find.text('Next word'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Change'));
    await tester.pump();
    await tester.ensureVisible(find.text('My Words (1)'));
    await tester.tap(find.text('My Words (1)'));
    await tester.pump();
    expect(find.text(word), findsOneWidget);
    await tester.tap(find.text('Peaceful'));
    await tester.pump();
    expect(find.text(word), findsNothing);
    expect(find.text('No saved words in this category yet.'), findsOneWidget);
    await tester.tap(find.text('Vocabulary'));
    await tester.pump();
    await tester.tap(find.text('Review these words'));
    await tester.pump();
    expect(find.text(_bank.lookup(word)!.clue), findsOneWidget);
    expect(find.text(word), findsNothing);
    await tester.tap(find.text('Show the word'));
    await tester.pump();
    expect(find.text(word), findsOneWidget);
  });

  testWidgets('Daily Word: the physical keyboard types; a non-word shakes and keeps the try; solving counts the day', (tester) async {
    await withClock(Clock.fixed(_day), () async {
      final answer = _bank.dailyAnswer(_day);
      final f = FakeHost();
      final played = <String>[];
      GameSound.debugOnPlay = played.add;
      addTearDown(() => GameSound.debugOnPlay = null);
      await pumpMindWord(tester, f.host(), mode: 'daily');
      expect(find.text('Daily Word'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Guess \d, empty$')), findsNWidgets(5));

      await type(tester, 'xqzvb');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text("That word isn't in our list — try another. It didn't use a try."), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Guess 1, typing: XQZVB')), findsOneWidget);

      for (var i = 0; i < 5; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      }
      final miss = ['crane', 'plant', 'house'].firstWhere((w) => w != answer);
      await type(tester, miss);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      // A scored row reads its marks out (colour is never the only signal).
      expect(find.bySemanticsLabel(RegExp('^Guess 1: ${miss.toUpperCase()}\\. ${miss[0].toUpperCase()} (right place|in the word, another place|not in the word)')), findsOneWidget);

      await type(tester, answer);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(played, contains('fx_solve'));
      expect(find.text("Lovely — you found today's word."), findsOneWidget);
      expect(f.progress.last['days'], 1);
      expect(f.progress.last['daily'], {'date': '2026-12-15', 'guesses': [miss, answer]});

      await tester.tap(find.text('See the word'));
      await tester.pump();
      expect(find.text("You found today's word!"), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to games'));
      await tester.pumpAndSettle();
      final m = f.sessions.single.metrics;
      expect(m, containsPair('mode', 'daily'));
      expect(m, containsPair('dailyWordSolved', true));
      expect(m, containsPair('dailyWordTries', 2));
      expect(m, containsPair('wordsSolved', 1));
      expect(m.containsKey('category'), isFalse);
    });
  });

  testWidgets('Daily Word: today\'s finished word stays finished; six misses reveal it kindly', (tester) async {
    await withClock(Clock.fixed(_day), () async {
      final answer = _bank.dailyAnswer(_day);
      final misses = ['crane', 'plant', 'house', 'tiger', 'bread', 'mango', 'river'].where((w) => w != answer).take(6).toList();
      final f = FakeHost();
      await pumpMindWord(tester, f.host(saved: {'daily': {'date': '2026-12-15', 'guesses': misses}, 'days': 3, 'lastDay': '2026-12-14'}), mode: 'daily');
      expect(find.text("Today's word was ${answer.toUpperCase()}. A new one comes tomorrow."), findsOneWidget);
      expect(find.text('3 days played'), findsOneWidget);
      expect(find.bySemanticsLabel('Enter'), findsNothing); // no keyboard once it's done
    });
  });

  testWidgets('Relax Mode: no counts anywhere, and nothing on the end sheet but a warm line', (tester) async {
    final f = FakeHost();
    await pumpMindWord(tester, f.host(), mode: 'relax');
    expect(find.text('Relax Mode'), findsOneWidget);
    expect(find.textContaining('words learned'), findsNothing);
    await tester.tap(find.text('Motivational'));
    await tester.pump(const Duration(milliseconds: 300));
    await solveCurrent(tester, f);
    await tester.tap(find.text('Done for now'));
    await tester.pumpAndSettle();
    expect(find.text('Lovely — thanks for playing with words.'), findsOneWidget);
    expect(find.textContaining('word met'), findsNothing);
    expect(find.textContaining('min of calm'), findsNothing);
  });

  testWidgets('the longest word and the keyboard fit a 360-wide phone with large touch targets', (tester) async {
    final f = FakeHost();
    final long = _bank.words.map((w) => w.word).reduce((a, b) => a.length >= b.length ? a : b);
    await pumpMindWord(tester, f.host(saved: {'current': {'mode': 'clue', 'category': _bank.lookup(long)!.category, 'puzzle': CluePuzzle(_bank.lookup(long)!).toJson()}}), width: 360);
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel(RegExp('^Word, ${long.length} letters')), findsOneWidget);
    // Ten keys across a 360 dp phone can't each be 48 dp wide: they are 52 dp tall and about 28 dp wide, well
    // above the 24 px WCAG 2.2 minimum (2.5.8). Everything else meets the 48 dp Android guideline (below).
    for (final k in ['Q', 'P', 'A', 'M']) {
      final r = tester.getSemantics(find.bySemanticsLabel(k)).rect;
      expect(r.width, greaterThanOrEqualTo(28), reason: k);
      expect(r.height, greaterThanOrEqualTo(48), reason: k);
    }
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets('the category picker and the Word Card meet the 48 dp tap-target guideline at 360 dp', (tester) async {
    final f = FakeHost();
    await pumpMindWord(tester, f.host(), mode: 'clue', width: 360);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await tester.tap(find.text('Peaceful'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.text('Show me the word'));
    await tester.tap(find.text('Show me the word'));
    await tester.pump(const Duration(milliseconds: 700));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets('screen readers can press the category cards and the keyboard keys', (tester) async {
    final handle = tester.ensureSemantics();
    final f = FakeHost();
    await pumpMindWord(tester, f.host(), mode: 'clue');
    final peaceful = find.bySemanticsLabel('Peaceful. 0 of 60 words learned');
    expect(tester.getSemantics(peaceful), containsSemantics(isButton: true, hasTapAction: true));
    tester.semantics.tap(find.semantics.byLabel('Peaceful. 0 of 60 words learned'));
    await tester.pump(const Duration(milliseconds: 300));
    final word = currentWord(f);
    final l = word[0].toUpperCase();
    expect(tester.getSemantics(find.bySemanticsLabel(l)), containsSemantics(isButton: true, hasTapAction: true));
    tester.semantics.tap(find.semantics.byLabel(l));
    await tester.pump();
    expect(find.bySemanticsLabel('$l, in the word'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('Bangla labels', (tester) async {
    final f = FakeHost();
    await pumpMindWord(tester, f.host(), mode: 'clue', lang: 'bn');
    expect(find.text('একটি বিষয় বেছে নিন'), findsOneWidget);
    expect(find.text('শান্তিময়'), findsOneWidget);
  });

  test('the plant only grows', () {
    final stages = [for (var n = 0; n <= 70; n++) plantStage(n)];
    for (var i = 1; i < stages.length; i++) {
      expect(stages[i], greaterThanOrEqualTo(stages[i - 1]));
    }
    expect(stages.first, 0);
    expect(stages.last, 5);
  });
}
