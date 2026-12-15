/// Can a level be finished? Plays it many times with a simple random-greedy player and reports how often the goals
/// are met within the level's moves. Used to build the built-in levels (`tool/make_levels.dart`), in CI for every
/// built-in level, and by the admin level editor (through the web embed) for edited ones.
library;

import 'dart:math' as math;

import '../../common/rng.dart';
import 'engine.dart';

class LevelCheck {
  const LevelCheck({required this.plays, required this.finished, required this.movesNeeded, required this.scores});

  final int plays;

  /// Plays that met every goal within the level's moves.
  final int finished;

  /// For every play that met the goals (given up to 3× the moves): how many moves it took.
  final List<int> movesNeeded;

  /// Final score of each play that met the goals.
  final List<int> scores;

  double get finishRate => plays == 0 ? 0 : finished / plays;

  /// The spec's bar: at least 80% of plays finish within the moves.
  bool get ok => finishRate >= 0.8;

  int percentile(List<int> xs, double p) {
    if (xs.isEmpty) return 0;
    final s = [...xs]..sort();
    return s[((s.length - 1) * p).round()];
  }

  Map<String, Object> toJson() => {
        'plays': plays,
        'finished': finished,
        'finishRate': (finishRate * 1000).round() / 1000,
        'ok': ok,
        'medianMoves': percentile(movesNeeded, 0.5),
      };
}

/// How close a garden is to its goals: each goal's share done (pods also count for how far down they are), plus a
/// little for score and specials so ties lean towards bigger plays.
double gardenValue(Garden g) {
  var v = 0.0;
  final progress = g.goalProgress();
  for (var i = 0; i < progress.length; i++) {
    final (done, need) = progress[i];
    v += need == 0 ? 100 : 100 * done / need;
    if (g.level.goals[i].kind == GoalKind.pods && g.level.pods > 0) {
      var depth = 0;
      for (var c = 0; c < g.cells.length; c++) {
        if (g.cells[c]?.isPod ?? false) depth += c ~/ g.w + 1;
      }
      v += 40 * depth / (g.level.pods * g.level.h);
    }
  }
  return v + g.score * 0.002 + g.specialsCreated * 3;
}

/// The player: tries every move on a copy of the garden and, 4 times in 5, plays the one that brings the goals
/// closest (ties at random); otherwise any move. The copies get their own new flowers, so the player can't see
/// what will fall next. Plays roughly like a careful person who sometimes just swaps something.
(int, int) pickMove(Garden g, Mulberry32 rng) {
  final moves = g.allMoves();
  if (moves.length == 1 || rng.nextInt(5) == 0) return moves[rng.nextInt(moves.length)];
  final saved = g.toJson();
  var best = <(int, int)>[];
  var bestValue = double.negativeInfinity;
  for (final m in moves) {
    final copy = Garden.fromJson(g.level, saved)!;
    copy.rng.state = rng.nextUint32();
    copy.swap(m.$1, m.$2);
    final v = gardenValue(copy);
    if (v > bestValue + 1e-9) {
      bestValue = v;
      best = [m];
    } else if ((v - bestValue).abs() <= 1e-9) {
      best.add(m);
    }
  }
  return best[rng.nextInt(best.length)];
}

/// Plays [level] [plays] times. Each play may go on to 3× the moves, to learn how many it really needs.
LevelCheck checkLevel(Level level, {int plays = 200}) {
  var finished = 0;
  final needed = <int>[], scores = <int>[];
  for (var p = 0; p < plays; p++) {
    final rng = Mulberry32(1000 + p);
    // A different board each play (the game uses the level's seed; the checker varies it to be fair).
    final g = Garden.start(level, seed: level.seed + p * 7919);
    final limit = level.moves * 3;
    var used = 0;
    while (!g.goalsMet && used < limit) {
      final m = pickMove(g, rng);
      if (!g.swap(m.$1, m.$2).valid) break;
      used++;
    }
    if (g.goalsMet) {
      needed.add(used);
      scores.add(g.score);
      if (used <= level.moves) finished++;
    }
  }
  return LevelCheck(plays: plays, finished: finished, movesNeeded: needed, scores: scores);
}

/// Generous moves for a level: enough for 90% of the checker's plays, plus 15%.
int generousMoves(LevelCheck c) => math.max(10, (c.percentile(c.movesNeeded, 0.9) * 1.15).ceil());
