import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/src/games/mindword/logic.dart';

WordBank bank([Map<String, dynamic> config = const {}]) => WordBank.parse(File('assets/mindword/words.json').readAsStringSync(), config: config);

const _entry = WordEntry(word: 'breeze', category: 'relaxing', difficulty: 'easy', pos: 'noun', clue: 'A light, cool wind', definition: 'A gentle wind.', example: 'A soft breeze.', synonym: 'wind');

void main() {
  group('word bank', () {
    test('loads all five categories and 300 words', () {
      final b = bank();
      expect(b.words.length, 300);
      for (final c in mindwordCategories) {
        expect(b.inCategory(c).length, 60, reason: c);
        for (final d in mindwordDifficulties) {
          expect(b.inCategory(c, d).length, 20, reason: '$c $d');
        }
      }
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
      expect(b.lookup('cloud'), isNull);
      expect(b.words.length, 300 + 1 - 2);
    });
  });

  group('seeded random numbers', () {
    test('mulberry32 matches the reference numbers (so phones and browsers agree)', () {
      List<int> four(int seed) {
        final r = Mulberry32(seed);
        return [r.nextUint32(), r.nextUint32(), r.nextUint32(), r.nextUint32()];
      }

      expect(four(1), [2693262067, 11749833, 2265367787, 4213581821]);
      expect(four(20261), [2414899754, 349179620, 4185003846, 536376293]);
      expect(four(4294967295), [3850105811, 813802916, 3073704848, 4054706436]);
    });
  });

  test('the retired Daily Word left nothing behind in the word list', () {
    final data = File('assets/mindword/words.json').readAsStringSync();
    expect(data.contains('"daily"'), isFalse);
    expect(File('assets/mindword/guesses.txt').existsSync(), isFalse);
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
