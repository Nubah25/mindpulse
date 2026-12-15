import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/src/games/mindword/logic.dart';

WordBank bank([Map<String, dynamic> config = const {}]) => WordBank.parse(
      File('assets/mindword/words.json').readAsStringSync(),
      File('assets/mindword/guesses.txt').readAsStringSync(),
      config: config,
    );

const _entry = WordEntry(word: 'breeze', category: 'relaxing', difficulty: 'easy', pos: 'noun', clue: 'A light, cool wind', definition: 'A gentle wind.', example: 'A soft breeze.', synonym: 'wind');

void main() {
  group('word bank', () {
    test('loads all five categories, 300 words, the Daily Word answers and the guesses', () {
      final b = bank();
      expect(b.words.length, 300);
      for (final c in mindwordCategories) {
        expect(b.inCategory(c).length, 60, reason: c);
        for (final d in mindwordDifficulties) {
          expect(b.inCategory(c, d).length, 20, reason: '$c $d');
        }
      }
      expect(b.daily.length, greaterThan(365));
      expect(b.isGuess('crane'), isTrue);
      expect(b.isGuess('xqzvb'), isFalse);
      expect(b.lookup('serene')!.affirmation, isNotEmpty);
    });

    test('admin words are added (replacing a built-in one with the same word) and hidden words are left out', () {
      final b = bank({
        'words': [
          {'word': 'Lantern', 'category': 'relaxing', 'difficulty': 'medium', 'pos': 'noun', 'clue': 'A light you can carry', 'definition': 'A lamp with a handle.', 'example': 'We hung a lantern.'},
          {'word': 'breeze', 'category': 'relaxing', 'difficulty': 'easy', 'pos': 'noun', 'clue': 'A new clue', 'definition': 'A gentle wind.', 'example': 'Hi.'},
          {'word': 'not ok', 'category': 'relaxing'},
        ],
        'hide': ['meadow', 'cloud'],
      });
      expect(b.lookup('lantern')!.difficulty, 'medium');
      expect(b.lookup('breeze')!.clue, 'A new clue');
      expect(b.lookup('meadow'), isNull);
      expect(b.daily, isNot(contains('cloud')));
      expect(b.words.length, 300 + 1 - 2);
    });
  });

  group('Daily Word answer', () {
    test('mulberry32 matches the reference numbers (so phones and browsers agree)', () {
      List<int> four(int seed) {
        final r = Mulberry32(seed);
        return [r.nextUint32(), r.nextUint32(), r.nextUint32(), r.nextUint32()];
      }

      expect(four(1), [2693262067, 11749833, 2265367787, 4213581821]);
      expect(four(20261), [2414899754, 349179620, 4185003846, 536376293]);
      expect(four(4294967295), [3850105811, 813802916, 3073704848, 4054706436]);
    });

    test('is the same all day, changes the next day, and does not repeat until the list has gone round', () {
      final b = bank();
      final day = DateTime(2026, 12, 15);
      expect(b.dailyAnswer(DateTime(2026, 12, 15, 0, 1)), b.dailyAnswer(DateTime(2026, 12, 15, 23, 59)));
      final year = {for (var i = 0; i < b.daily.length; i++) b.dailyAnswer(day.add(Duration(days: i)))};
      expect(year.length, b.daily.length);
      expect(b.dailyAnswer(day), b.dailyAnswer(day.add(Duration(days: b.daily.length))));
      expect(b.daily, contains(b.dailyAnswer(day)));
    });

    test('dayKey pads the date', () => expect(dayKey(DateTime(2027, 3, 4)), '2027-03-04'));
  });

  group('scoring a guess', () {
    String show(List<Mark> m) => m.map((x) => switch (x) { Mark.correct => 'G', Mark.present => 'Y', Mark.absent => '.' }).join();

    test('greens, yellows and greys', () {
      expect(show(scoreGuess('crane', 'cocoa')), 'G.Y..');
      expect(show(scoreGuess('cocoa', 'cocoa')), 'GGGGG');
    });

    test('a repeated letter is marked only as often as the answer has it', () {
      // sheep has two e's: one green (3rd), so only one more e is yellow; s is yellow once.
      expect(show(scoreGuess('geese', 'sheep')), '.YGY.');
      expect(show(scoreGuess('llama', 'lilac')), 'GYY..');
      expect(show(scoreGuess('eerie', 'geese')), 'YG..G');
      expect(show(scoreGuess('apple', 'paper')), 'YYG.Y');
    });

    test('the keyboard keeps the best mark for each letter', () {
      final k = keyboardMarks(['crane', 'cocoa'], 'cocoa');
      expect(k['c'], Mark.correct);
      expect(k['a'], Mark.correct);
      expect(k['r'], Mark.absent);
    });

    test('a guess that is not a word shakes and does not use a try; six tries at most', () {
      final b = bank();
      final g = DailyGame(answer: 'cocoa', date: '2026-12-15');
      expect(g.submit('xqzvb', b), DailyEntry.notAWord);
      expect(g.submit('cra', b), DailyEntry.tooShort);
      expect(g.guesses, isEmpty);
      expect(g.submit('crane', b), DailyEntry.added);
      expect(g.submit('crane', b), DailyEntry.alreadyTried);
      for (final w in ['bread', 'house', 'mango', 'tiger', 'plant']) {
        expect(g.submit(w, b), DailyEntry.added);
      }
      expect(g.finished, isTrue);
      expect(g.solved, isFalse);
      expect(g.submit('cocoa', b), DailyEntry.finished);
    });

    test('days played only counts up, once per day', () {
      var d = countDay(days: 0, last: null, today: '2026-12-15');
      expect(d.days, 1);
      d = countDay(days: d.days, last: d.last, today: '2026-12-15');
      expect(d.days, 1);
      d = countDay(days: d.days, last: d.last, today: '2026-12-20');
      expect(d.days, 2);
    });
  });

  group('Clue Mode', () {
    test('a right letter fills every tile it belongs to; a wrong one is just counted', () {
      final p = CluePuzzle(_entry);
      expect(p.guess('e'), LetterResult.correct);
      expect(p.tiles, [null, null, 'e', 'e', null, 'e']);
      expect(p.guess('E'), LetterResult.again);
      expect(p.guess('q'), LetterResult.wrong);
      expect(p.wrongLetters, 1);
      for (final l in 'brz'.split('')) {
        p.guess(l);
      }
      expect(p.solved, isTrue);
      expect(p.guess('a'), LetterResult.again);
    });

    test('after 5 wrong letters, help is offered once', () {
      final p = CluePuzzle(_entry);
      for (final l in 'aciou'.split('')) {
        expect(p.shouldOfferHelp, isFalse);
        p.guess(l);
      }
      expect(p.shouldOfferHelp, isTrue);
      p.helpOffered = true;
      p.guess('t');
      expect(p.shouldOfferHelp, isFalse);
    });

    test('hints are unlimited and each is counted', () {
      final p = CluePuzzle(_entry);
      expect(p.showFirstLetter(), isTrue);
      expect(p.tiles.first, 'b');
      expect(p.showFirstLetter(), isFalse); // already showing
      expect(p.show(HintKind.definition), isTrue);
      expect(p.show(HintKind.definition), isFalse);
      expect(p.show(HintKind.synonym), isTrue);
      expect(p.show(HintKind.shape), isTrue);
      expect(p.revealLetter((n) => 0), 'e');
      expect(p.revealLetter((n) => 0), 'r');
      expect(p.revealLetter((n) => 0), 'z');
      expect(p.solved, isTrue);
      expect(p.revealLetter((n) => 0), isNull);
      expect(p.hintsUsed, 7);
      final noSyn = CluePuzzle(const WordEntry(word: 'calm', category: 'peaceful', difficulty: 'easy', pos: 'adjective', clue: 'x', definition: 'y', example: 'z'));
      expect(noSyn.show(HintKind.synonym), isFalse);
    });

    test('"Show me the word" fills it in and is never a solve or a loss', () {
      final p = CluePuzzle(_entry)..reveal();
      expect(p.tiles.join(), 'breeze');
      expect(p.done, isTrue);
      expect(p.solved, isFalse);
    });

    test('saves and restores', () {
      final b = bank();
      final p = CluePuzzle(b.lookup('breeze')!)
        ..guess('e')
        ..guess('q')
        ..show(HintKind.definition);
      final back = CluePuzzle.fromJson(p.toJson(), b)!;
      expect(back.tiles, p.tiles);
      expect(back.wrongLetters, 1);
      expect(back.shown, {HintKind.definition});
      expect(back.hintsUsed, 1);
      expect(CluePuzzle.fromJson({'word': 'nope'}, b), isNull);
    });

    test('word picking keeps to the category and level, avoids recent words, and always finds one', () {
      final b = bank();
      final w = pickWord(b, 'peaceful', 'medium', const [], (n) => 0);
      expect((w.category, w.difficulty), ('peaceful', 'medium'));
      final recent = b.inCategory('peaceful', 'medium').map((e) => e.word).toList();
      final other = pickWord(b, 'peaceful', 'medium', recent, (n) => 0);
      expect(other.category, 'peaceful');
      expect(recent, isNot(contains(other.word)));
      final all = b.inCategory('peaceful').map((e) => e.word).toList();
      expect(pickWord(b, 'peaceful', 'medium', all, (n) => 0).category, 'peaceful');
    });
  });

  group('adaptive difficulty', () {
    test('starts easy; up after 5 solved words with ≤ 1 hint on average', () {
      final a = Adaptive();
      expect(a.level, 'easy');
      for (final h in [0, 2, 1, 1]) {
        a.record(revealed: false, hints: h);
      }
      expect(a.level, 'easy');
      a.record(revealed: false, hints: 1); // 5 words, 5 hints
      expect(a.level, 'medium');
    });

    test('stays when more help was needed, judged on the last 5 words', () {
      final a = Adaptive();
      for (final h in [3, 3, 0, 0, 0]) {
        a.record(revealed: false, hints: h);
      }
      expect(a.level, 'easy'); // 6 hints
      a.record(revealed: false, hints: 0); // last five: 3,0,0,0,0
      expect(a.level, 'medium');
    });

    test('down after 3 reveals in a row; a solved word in between resets the count', () {
      final a = Adaptive(level: 'challenging');
      a.record(revealed: true, hints: 0);
      a.record(revealed: true, hints: 0);
      a.record(revealed: false, hints: 4);
      a.record(revealed: true, hints: 0);
      expect(a.level, 'challenging');
      a.record(revealed: true, hints: 0);
      a.record(revealed: true, hints: 0);
      expect(a.level, 'medium');
      for (var i = 0; i < 6; i++) {
        a.record(revealed: true, hints: 0);
      }
      expect(a.level, 'easy'); // never below easy
    });

    test('saves and restores', () {
      final a = Adaptive()..record(revealed: false, hints: 1)..record(revealed: true, hints: 0);
      final back = Adaptive.fromJson(a.toJson());
      expect(back.toJson(), a.toJson());
      expect(Adaptive.fromJson({'level': 'nonsense'}).level, 'easy');
    });
  });
}
