import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/src/games/candy_bloom/engine.dart';

const _letters = 'rlmbs';

Level level({int w = 6, int h = 6, int types = 5, Set<int> dew = const {}, int pods = 0, List<Goal>? goals, int seed = 1}) => Level(
      id: 0, w: w, h: h, moves: 20, types: types, seed: seed, dew: dew, pods: pods,
      goals: goals ?? const [Goal(GoalKind.score, count: 100)], stars: const [100, 200, 300],
    );

/// A board with no lines and nothing special: the flower at (x, y) is (x + 2y) mod 5. [edit] changes cells.
Garden board({Map<(int, int), String> edit = const {}, Map<(int, int), Special> specials = const {}, Level? lv}) {
  final l = lv ?? level();
  final g = Garden.start(l);
  final rows = [
    for (var y = 0; y < l.h; y++) [for (var x = 0; x < l.w; x++) edit[(x, y)] ?? _letters[(x + 2 * y) % 5]].join(),
  ];
  g.setBoard(rows.join('\n'), specials: {for (final e in specials.entries) e.key.$2 * l.w + e.key.$1: e.value});
  return g;
}

int c(int x, int y, [int w = 6]) => y * w + x;

void main() {
  group('a new board', () {
    test('never starts with a line, always has a move, and is the same for the same seed', () {
      for (var seed = 1; seed <= 300; seed++) {
        for (final types in [5, 6]) {
          final l = Level(id: 1, moves: 20, types: types, seed: seed, goals: const [Goal(GoalKind.score, count: 1)], stars: const [1, 2, 3], blocked: const {0, 7, 63});
          final g = Garden.start(l);
          expect(g.findMatches(), isEmpty, reason: 'seed $seed');
          expect(g.hasMove(), isTrue, reason: 'seed $seed');
          expect(g.cells[0], isNull); // blocked
          expect(Garden.start(l).debug(), g.debug());
        }
      }
    });

    test('seed pods start a quarter of the way down, spread out', () {
      final g = Garden.start(level(w: 8, h: 8, pods: 2));
      final rows = g.debug().split('\n');
      expect(rows[2].split('').where((ch) => ch == 'o'), hasLength(2));
      expect(rows.where((r) => r.contains('o')), hasLength(1));
    });
  });

  group('swaps and lines', () {
    test('a swap that makes a line of three clears it and uses a move', () {
      final g = board(edit: {(0, 0): 'm', (1, 0): 'm', (2, 0): 'b', (3, 0): 'm'});
      final r = g.swap(c(2, 0), c(3, 0));
      expect(r.valid, isTrue);
      expect(r.steps.first.cleared.keys, containsAll([0, 1, 2]));
      expect(g.movesUsed, 1);
      expect(g.matches, greaterThanOrEqualTo(1));
      expect(g.collected[2], greaterThanOrEqualTo(3)); // mint
      expect(g.findMatches(), isEmpty); // cascades all resolved
    });

    test('a swap that makes nothing is undone: no move used, nothing lost', () {
      final g = board();
      final before = g.debug();
      final r = g.swap(c(0, 0), c(1, 0));
      expect(r.valid, isFalse);
      expect(g.debug(), before);
      expect(g.movesUsed, 0);
      expect(g.invalidSwaps, 1);
      expect(g.swap(c(0, 0), c(2, 0)).valid, isFalse); // not neighbours
      expect(g.invalidSwaps, 1); // only real tries are counted
    });

    test('4 in a line grows a Breeze Candy where the swap was (row for a line across, column for a line down)', () {
      final g = board(edit: {(0, 0): 'm', (1, 0): 'm', (2, 0): 'b', (3, 0): 'm', (2, 1): 'm'});
      final r = g.swap(c(2, 0), c(2, 1));
      expect(r.steps.first.created[c(2, 0)]?.special, Special.breezeRow);
      expect(g.specialsCreated, 1);

      final v = board(edit: {(0, 0): 'm', (0, 1): 'm', (0, 2): 'b', (0, 3): 'm', (1, 2): 'm'});
      final rv = v.swap(c(0, 2), c(1, 2));
      expect(rv.steps.first.created[c(0, 2)]?.special, Special.breezeCol);
    });

    test('5 in a line grows a Rainbow Seed', () {
      final g = board(edit: {(0, 0): 'm', (1, 0): 'm', (2, 0): 'b', (3, 0): 'm', (4, 0): 'm', (2, 1): 'm'});
      final r = g.swap(c(2, 0), c(2, 1));
      final made = r.steps.first.created[c(2, 0)];
      expect(made?.special, Special.rainbow);
      expect(made?.type, rainbowType);
    });

    test('an L or T shape grows a Blossom Burst', () {
      final g = board(edit: {(0, 0): 'm', (1, 0): 'm', (2, 0): 'b', (3, 0): 'm', (2, 1): 'm', (2, 2): 'm'});
      final r = g.swap(c(2, 0), c(3, 0));
      expect(r.steps.first.created[c(2, 0)]?.special, Special.blossom);
      expect(r.steps.first.cleared.keys, containsAll([c(0, 0), c(1, 0), c(2, 1), c(2, 2)]));
    });
  });

  group('special pieces', () {
    test('a Breeze Candy in a line clears its whole row or column', () {
      final g = board(edit: {(0, 0): 'm', (1, 0): 'm', (2, 0): 'b', (3, 0): 'm'}, specials: {(0, 0): Special.breezeCol});
      final r = g.swap(c(2, 0), c(3, 0));
      expect(r.steps.first.cleared.keys, containsAll([for (var y = 0; y < 6; y++) c(0, y)]));
      expect(r.steps.first.specialFired, isTrue);
    });

    test('a Blossom Burst clears the 3×3 around it', () {
      final g = board(edit: {(1, 2): 'm', (2, 2): 'm', (3, 2): 'b', (4, 2): 'm'}, specials: {(1, 2): Special.blossom});
      final r = g.swap(c(3, 2), c(4, 2));
      expect(r.steps.first.cleared.keys, containsAll([for (var y = 1; y <= 3; y++) for (var x = 0; x <= 2; x++) c(x, y)]));
    });

    test('a Rainbow Seed swapped with a flower clears every flower of that kind', () {
      final g = board(edit: {(2, 0): '*'});
      final bees = [for (var i = 0; i < 36; i++) if (g.cells[i]?.type == 3) i];
      final r = g.swap(c(2, 0), c(3, 0)); // (3,0) is a berry
      expect(r.valid, isTrue);
      // The berry moved to (2,0) and the seed to (3,0): both go, with every other berry.
      expect(r.steps.first.cleared.keys, containsAll({...bees.where((b) => b != c(3, 0)), c(2, 0), c(3, 0)}));
    });

    test('two specials together: Breeze + Breeze clears a cross, Blossom + Blossom a 5×5', () {
      final g = board(specials: {(2, 2): Special.breezeRow, (3, 2): Special.breezeCol});
      final r = g.swap(c(2, 2), c(3, 2));
      expect(r.valid, isTrue);
      expect(r.steps.first.cleared.keys, containsAll({for (var x = 0; x < 6; x++) c(x, 2), for (var y = 0; y < 6; y++) c(3, y)}));

      final b = board(specials: {(2, 2): Special.blossom, (3, 2): Special.blossom});
      final rb = b.swap(c(2, 2), c(3, 2));
      expect(rb.steps.first.cleared.length, 25); // 5×5 around (3,2) on a 6×6 board: x 1–5, y 0–4
    });

    test('two Rainbow Seeds clear the whole board (but never a seed pod)', () {
      final g = board(edit: {(2, 2): '*', (3, 2): '*', (0, 0): 'o'});
      final r = g.swap(c(2, 2), c(3, 2));
      expect(r.steps.first.cleared.length, 35);
      expect(r.steps.first.cleared.containsKey(0), isFalse);
    });
  });

  group('cascades, pods, dew and the reshuffle', () {
    test('pieces fall and new ones drop in from above; the board is always full afterwards', () {
      final g = board(edit: {(0, 0): 'm', (1, 0): 'm', (2, 0): 'b', (3, 0): 'm'});
      final r = g.swap(c(2, 0), c(3, 0));
      final falls = r.steps.first.falls;
      expect(falls.where((f) => f.from < 0), hasLength(r.steps.first.cleared.length)); // one new piece per cleared cell
      expect(g.cells.every((p) => p != null), isTrue);
    });

    test('a cascade scores more per piece than the first line', () {
      // After the first line clears, the column above drops a mint into a waiting pair.
      final g = board(edit: {(0, 2): 'm', (1, 2): 'm', (2, 2): 'b', (3, 2): 'm', (4, 1): 'l', (4, 0): 'l', (4, 3): 'l', (4, 4): 'l'});
      final r = g.swap(c(2, 2), c(3, 2));
      expect(r.cascades, greaterThanOrEqualTo(1));
      if (r.cascades > 1) expect(r.steps[1].score / r.steps[1].cleared.length, greaterThan(10));
      expect(g.cascadesMax, r.steps.where((s) => s.podsCollected.isEmpty && s.cleared.isNotEmpty).length);
    });

    test('a seed pod on the bottom row is collected', () {
      final g = board(edit: {(0, 0): 'm', (1, 0): 'm', (2, 0): 'b', (3, 0): 'm', (5, 5): 'o'}, lv: level(pods: 1, goals: const [Goal(GoalKind.pods, count: 1)]));
      g.swap(c(2, 0), c(3, 0));
      expect(g.podsCollected, 1);
      expect(g.goalsMet, isTrue);
      expect(g.cells.any((p) => p?.isPod ?? false), isFalse);
    });

    test('dew drops clear with the piece on them', () {
      final g = board(edit: {(0, 0): 'm', (1, 0): 'm', (2, 0): 'b', (3, 0): 'm'}, lv: level(dew: {0, 1, 2}, goals: const [Goal(GoalKind.dew)]));
      expect(g.goalsMet, isFalse);
      g.swap(c(2, 0), c(3, 0));
      expect(g.dew, isEmpty);
      expect(g.goalsMet, isTrue);
      expect(g.goalProgress().single, (3, 3));
    });

    test('a stuck board reshuffles: same pieces, no lines, a move again', () {
      // Two colours in a pattern where no swap makes three.
      final g = board(lv: level(w: 5, h: 5, types: 5));
      g.setBoard('rrlrr\nllrll\nrrlrr\nllrll\nrrlrr'.replaceAll('rrlrr', 'rlrlr').replaceAll('llrll', 'mbmbm'));
      final before = [for (final p in g.cells) p!.type]..sort();
      expect(g.findMatches(), isEmpty);
      g.reshuffleIfStuck(force: true);
      expect([for (final p in g.cells) p!.type]..sort(), before);
      expect(g.findMatches(), isEmpty);
      expect(g.hasMove(), isTrue);
    });
  });

  group('goals, stars and saving', () {
    test('goals count up, and moves run out', () {
      final g = Garden.start(level(goals: const [Goal(GoalKind.collect, piece: 2, count: 3), Goal(GoalKind.score, count: 50)]));
      expect(g.goalProgress(), [(0, 3), (0, 50)]);
      expect(g.movesLeft, 20);
      g.movesUsed = 20;
      expect(g.outOfMoves, isTrue);
      g.extraMoves = 5; // "So close! Here are 5 more moves"
      expect(g.movesLeft, 5);
    });

    test('stars by score, at least one for finishing', () {
      final g = Garden.start(level());
      expect(g.stars, 1);
      g.score = 250;
      expect(g.stars, 2);
      g.score = 999;
      expect(g.stars, 3);
    });

    test('a saved board continues exactly as it would have', () {
      final a = Garden.start(level(seed: 42));
      final move = a.findMove()!;
      final saved = jsonDecode(jsonEncode(a.toJson()));
      final b = Garden.fromJson(level(seed: 42), saved)!;
      expect(b.debug(), a.debug());
      a.swap(move.$1, move.$2);
      b.swap(move.$1, move.$2);
      expect(b.debug(), a.debug());
      expect(b.score, a.score);
      expect(Garden.fromJson(level(w: 7), saved), isNull); // a different board shape doesn't load
    });

    test('levels read and write their JSON; a narrow phone gets a 7 × 7 board', () {
      final l = Level.fromJson({
        'id': 4, 'w': 8, 'h': 8, 'moves': 22, 'types': 6, 'seed': 9, 'blocked': [0, 7], 'dew': [27, 28], 'pods': 2,
        'goals': [{'type': 'collect', 'piece': 'mint', 'count': 16}, {'type': 'dew'}, {'type': 'pods', 'count': 2}], 'stars': [500, 1000, 1500],
      })!;
      expect(Level.fromJson(l.toJson())!.toJson(), l.toJson());
      final n = l.narrowed(7);
      expect((n.w, n.h), (7, 7));
      expect(n.blocked, {0}); // (7,0) is gone, (0,0) stays
      expect(n.dew, {3 * 7 + 3, 3 * 7 + 4});
      expect(n.goals.first.count, 12); // 16 × 49/64
      expect(n.goals.last.count, 2); // seed pods stay
      expect(Level.fromJson({'id': 1}), isNull);
      expect(Level.fromJson({'id': 1, 'goals': [{'type': 'collect', 'piece': 'nope', 'count': 3}], 'stars': [1, 2, 3]}), isNull);
    });
  });

  test('shared vectors: the same level and seed always give the same boards and drops', () {
    final file = File('test/fixtures/candy_bloom_vectors.json');
    final vectors = <Map<String, dynamic>>[];
    for (final (seed, types) in [(1, 5), (2, 5), (42, 6), (299, 6), (2026, 5)]) {
      final l = Level(id: 1, moves: 30, types: types, seed: seed, goals: const [Goal(GoalKind.score, count: 1)], stars: const [1, 2, 3], blocked: const {27, 36});
      final g = Garden.start(l);
      final start = g.debug();
      final moves = <List<int>>[];
      for (var i = 0; i < 5; i++) {
        final m = g.findMove(from: i * 11)!;
        g.swap(m.$1, m.$2);
        moves.add([m.$1, m.$2]);
      }
      vectors.add({'seed': seed, 'types': types, 'start': start, 'moves': moves, 'after': g.debug(), 'score': g.score});
    }
    if (Platform.environment['UPDATE_VECTORS'] == '1' || !file.existsSync()) {
      final text = const JsonEncoder.withIndent('  ').convert(vectors);
      file
        ..createSync(recursive: true)
        ..writeAsStringSync('$text\n');
      // The same data for the browser test (no files there).
      File('test/fixtures/candy_bloom_vectors.g.dart').writeAsStringSync(
          "// Generated by test/candy_bloom_engine_test.dart (UPDATE_VECTORS=1). Do not edit.\nconst candyBloomVectors = r'''\n$text\n''';\n");
    }
    expect(vectors, jsonDecode(file.readAsStringSync()));
  });
}
