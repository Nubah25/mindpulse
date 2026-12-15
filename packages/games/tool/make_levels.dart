// Builds Candy Bloom's 60 built-in garden levels.
//   cd packages/games && dart run tool/make_levels.dart
// Writes assets/candy_bloom/levels.json (bundled in the game, so all 60 play offline) and
// apps/api/prisma/candy-bloom-levels.json (the same file: the admin's starting config). Each level's moves are set
// from 200+ simulated plays so that at least 80% finish (the spec's bar), with room to spare; stars come from the
// scores those plays reach. The layouts and goals are the team's own design.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:mindpulse_games/src/games/candy_bloom/check.dart';
import 'package:mindpulse_games/src/games/candy_bloom/engine.dart';

const w = 8, h = 8;
int at(int x, int y) => y * w + x;

/// Tile layouts (blocked tiles), from none to a few shapes. Always symmetric, always leaving every column open.
final layouts = <Set<int>>[
  {},
  {at(0, 0), at(7, 0), at(0, 7), at(7, 7)},
  {at(3, 3), at(4, 3), at(3, 4), at(4, 4)},
  {at(0, 3), at(0, 4), at(7, 3), at(7, 4)},
  {at(0, 0), at(1, 0), at(6, 0), at(7, 0), at(0, 1), at(7, 1)},
  {at(2, 2), at(5, 2), at(2, 5), at(5, 5)},
  {at(3, 0), at(4, 0), at(3, 7), at(4, 7)},
];

/// Dew patterns, growing over the path.
Set<int> dewBlock(int x0, int y0, int x1, int y1) => {for (var y = y0; y <= y1; y++) for (var x = x0; x <= x1; x++) at(x, y)};
final dews = <Set<int>>[
  dewBlock(3, 3, 4, 4),
  dewBlock(2, 3, 5, 4),
  dewBlock(2, 2, 5, 5),
  {...dewBlock(0, 7, 7, 7)},
  {...dewBlock(1, 1, 2, 2), ...dewBlock(5, 1, 6, 2), ...dewBlock(1, 5, 2, 6), ...dewBlock(5, 5, 6, 6)},
  dewBlock(1, 2, 6, 5),
  {...dewBlock(0, 6, 7, 7)},
];

Level design(int n) {
  // Six flowers from level 31 for the two-flower and dew-and-points gardens. Seed pods and dew alone keep five: with
  // six, matches under a pod or on a far dew tile are rare and the garden takes too long.
  final types = n > 30 && (n % 4 == 2 || n % 4 == 3) ? 6 : 5;
  final seed = 1000 + n * 37;
  final step = (n - 1) ~/ 10; // 0 … 5
  final flower = (n * 5 + n ~/ 4) % types;
  final collect = 10 + n ~/ 2;
  Set<int> blocked = n <= 10 ? {} : layouts[n % layouts.length];
  var dew = <int>{};
  var pods = 0;
  final goals = <Goal>[];
  if (n <= 10) {
    // Learning the garden: one simple goal each.
    goals.add(n % 3 == 1 ? Goal(GoalKind.score, count: 500 + n * 100) : Goal(GoalKind.collect, piece: flower, count: collect));
    if (n >= 7) goals.add(Goal(GoalKind.collect, piece: (flower + 2) % types, count: 8 + n ~/ 2));
  } else {
    switch (n % 4) {
      case 0:
        dew = {...dews[(step + n) % dews.length]};
        goals.add(const Goal(GoalKind.dew));
      case 1:
        pods = 1 + math.min(step, 2) ~/ 1;
        goals.add(Goal(GoalKind.pods, count: pods));
        goals.add(Goal(GoalKind.collect, piece: flower, count: collect ~/ 2));
      case 2:
        goals.add(Goal(GoalKind.collect, piece: flower, count: collect));
        goals.add(Goal(GoalKind.collect, piece: (flower + 1) % types, count: collect - 4));
      default:
        dew = {...dews[(step * 2 + n) % dews.length]};
        goals.add(const Goal(GoalKind.dew));
        goals.add(Goal(GoalKind.score, count: 1000 + n * 60));
    }
    pods = math.min(pods, 3);
  }
  dew.removeAll(blocked);
  return Level(id: n, w: w, h: h, moves: 60, types: types, seed: seed, blocked: blocked, dew: dew, pods: pods, goals: goals, stars: const [1, 2, 3]);
}

Level withMovesAndStars(Level l, int moves, List<int> stars) => Level(
    id: l.id, w: l.w, h: l.h, moves: moves, types: l.types, seed: l.seed, blocked: l.blocked, dew: l.dew, pods: l.pods, goals: l.goals, stars: stars);

int round50(int x) => math.max(50, (x / 50).round() * 50);

/// The most moves 90% of the checker's plays may need: a calm game stays short. Grows gently along the path (the
/// level then gets 15% more than that).
int maxMoves(int n) => n <= 10 ? 13 : 28 + n * 12 ~/ 60;

/// An easier version of [l]: counts down 15%, one pod fewer (at least one), 15% of the dew gone — the hardest first:
/// tiles with the fewest neighbours (board edges, corners, blocked tiles beside them), which few matches reach.
Level eased(Level l) {
  // On either board: the 8 × 8 one, or the 7 × 7 one small phones get (its last column and row are left out).
  int hardness(int c) {
    final x = c % l.w, y = c ~/ l.w;
    var worst = 0;
    for (final (w, h) in [(l.w, l.h), (l.w - 1, l.h - 1)]) {
      if (x >= w || y >= h) continue;
      var missing = 0;
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        final nx = x + dx, ny = y + dy;
        if (nx < 0 || ny < 0 || nx >= w || ny >= h || l.blocked.contains(ny * l.w + nx)) missing++;
      }
      worst = math.max(worst, missing);
    }
    return worst;
  }

  final dew = (l.dew.toList()..sort())..sort((a, b) => hardness(b) - hardness(a));
  final drop = math.max(1, (dew.length * 0.15).round());
  final keep = dew.skip(drop).toSet();
  final pods = math.max(1, l.pods - 1);
  // Once one pod (or one dew tile) is all that's left, fewer kinds of flower: more lines, so it falls sooner.
  // A flower goal on a flower that no longer grows moves to one that still does (and isn't another goal's).
  final stuck = l.pods == 1 || dew.length == 1;
  final types = stuck ? math.max(4, l.types - 1) : l.types;
  final taken = {for (final g in l.goals) if (g.kind == GoalKind.collect && g.piece < types) g.piece};
  int flower(int piece) {
    if (piece < types) return piece;
    final free = [for (var p = 0; p < types; p++) if (!taken.contains(p)) p].first;
    taken.add(free);
    return free;
  }

  return Level(
    id: l.id, w: l.w, h: l.h, moves: l.moves, types: types, seed: l.seed, blocked: l.blocked,
    dew: dew.length <= 1 ? l.dew : keep,
    pods: l.pods == 0 ? 0 : pods,
    goals: [
      for (final g in l.goals)
        switch (g.kind) {
          GoalKind.collect || GoalKind.score => Goal(g.kind, piece: g.kind == GoalKind.collect ? flower(g.piece) : g.piece, count: math.max(5, (g.count * 0.85).round())),
          GoalKind.pods => Goal(GoalKind.pods, count: pods),
          GoalKind.dew => g,
        },
    ],
    stars: l.stars,
  );
}

void main() {
  final levels = <Map<String, dynamic>>[];
  for (var n = 1; n <= 60; n++) {
    var l = design(n);
    // Both boards count: 8 × 8 and the 7 × 7 that small phones get (Level.narrowed).
    var probe = checkLevel(l, plays: 120);
    var small = checkLevel(l.narrowed(7), plays: 120);
    bool tooHard(LevelCheck c) => c.movesNeeded.length < 110 || c.percentile(c.movesNeeded, 0.9) > maxMoves(n);
    var eases = 0;
    while (tooHard(probe) || tooHard(small)) {
      if (++eases > 14) throw StateError('Level $n: still too hard after easing (p90 ${probe.percentile(probe.movesNeeded, 0.9)} / ${small.percentile(small.movesNeeded, 0.9)} moves)');
      l = eased(l);
      probe = checkLevel(l, plays: 120);
      small = checkLevel(l.narrowed(7), plays: 120);
    }
    var moves = math.max(generousMoves(probe), generousMoves(small));
    final s = probe.scores;
    final stars = [round50(probe.percentile(s, 0.05) ~/ 2), round50(probe.percentile(s, 0.5)), round50(probe.percentile(s, 0.85))];
    for (var i = 1; i < 3; i++) {
      if (stars[i] <= stars[i - 1]) stars[i] = stars[i - 1] + 50;
    }
    LevelCheck check;
    while (true) {
      l = withMovesAndStars(l, moves, stars);
      check = checkLevel(l, plays: 200);
      // Small phones play the same garden on 7 × 7 (Level.narrowed): it has to be just as finishable.
      if (check.finishRate >= 0.9 && checkLevel(l.narrowed(7), plays: 120).finishRate >= 0.9) break;
      moves = (moves * 1.1).ceil();
    }
    stdout.writeln('level $n: ${l.goals.map((g) => g.toJson()).toList()} dew ${l.dew.length} pods ${l.pods} moves $moves  '
        'finish ${(check.finishRate * 100).round()}%  stars $stars${eases > 0 ? '  (eased $eases×)' : ''}');
    levels.add(l.toJson());
  }
  final text = '${const JsonEncoder.withIndent(' ').convert({'version': 1, 'levels': levels})}\n';
  File('assets/candy_bloom/levels.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(text);
  File('../../apps/api/prisma/candy-bloom-levels.json').writeAsStringSync(text);
}
