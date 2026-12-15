/// Candy Bloom's rules, with no Flutter in them: levels and goals, seeded boards that never start with a match,
/// swaps, matches (lines, L and T shapes), special pieces and their combinations, cascades, gravity, dew drops,
/// seed pods, scoring, hints and the automatic reshuffle. The screen in `candy_bloom.dart` only draws this, and
/// `tool/check_levels.dart` plays it many times to check that every level can be finished.
library;

import 'dart:math' as math;

import '../../common/rng.dart';

/// The six candy flowers. Each has its own shape as well as its colour, so the game never relies on colour alone.
const pieceNames = ['rose', 'lemon', 'mint', 'berry', 'sky', 'peach'];

/// A seed pod: a goal object that falls with the pieces and is collected on the bottom row. It never matches.
const podType = -1;

/// A Rainbow Seed has no colour of its own.
const rainbowType = -2;

enum Special { none, breezeRow, breezeCol, blossom, rainbow }

class Piece {
  Piece(this.id, this.type, [this.special = Special.none]);
  final int id;
  final int type;
  Special special;

  bool get isPod => type == podType;
  bool get isRainbow => special == Special.rainbow;
  bool get isSpecial => special != Special.none;

  /// Whether it can be part of a line of three.
  bool get matches => type >= 0;

  Map<String, dynamic> toJson() => {'t': type, if (special != Special.none) 's': special.name};
}

// ───────────── Levels ─────────────

enum GoalKind { collect, score, dew, pods }

class Goal {
  const Goal(this.kind, {this.piece = 0, this.count = 0});
  final GoalKind kind;

  /// For [GoalKind.collect]: which flower.
  final int piece;

  /// How many to collect, the score to reach, or the pods to bring down. (Dew: every drop.)
  final int count;

  static Goal? fromJson(Object? j) {
    if (j is! Map) return null;
    final kind = GoalKind.values.where((k) => k.name == j['type']).firstOrNull;
    if (kind == null) return null;
    final piece = pieceNames.indexOf('${j['piece']}');
    if (kind == GoalKind.collect && piece < 0) return null;
    return Goal(kind, piece: math.max(piece, 0), count: (j['count'] as num?)?.toInt() ?? 0);
  }

  Map<String, dynamic> toJson() => {
        'type': kind.name,
        if (kind == GoalKind.collect) 'piece': pieceNames[piece],
        if (kind != GoalKind.dew) 'count': count,
      };
}

/// One garden on the path. Cells are numbered row by row from the top left (index = y × w + x).
class Level {
  const Level({
    required this.id,
    this.w = 8,
    this.h = 8,
    required this.moves,
    this.types = 5,
    required this.seed,
    this.blocked = const {},
    this.dew = const {},
    this.pods = 0,
    required this.goals,
    required this.stars,
  });

  final int id, w, h, moves, types, seed, pods;
  final Set<int> blocked, dew;
  final List<Goal> goals;

  /// Scores for one, two and three stars.
  final List<int> stars;

  static Level? fromJson(Object? j) {
    if (j is! Map) return null;
    int i(String k, int d) => (j[k] as num?)?.toInt() ?? d;
    Set<int> cells(String k) => {for (final c in (j[k] is List ? j[k] as List : const [])) if (c is num) c.toInt()};
    final goals = [for (final g in (j['goals'] is List ? j['goals'] as List : const [])) ?Goal.fromJson(g)];
    final stars = [for (final s in (j['stars'] is List ? j['stars'] as List : const [])) if (s is num) s.toInt()];
    final w = i('w', 8), h = i('h', 8);
    if (w < 5 || w > 9 || h < 5 || h > 9 || goals.isEmpty || stars.length != 3) return null;
    return Level(
      id: i('id', 0), w: w, h: h, moves: i('moves', 25).clamp(1, 99), types: i('types', 5).clamp(4, 6), seed: i('seed', 1),
      blocked: cells('blocked').where((c) => c >= 0 && c < w * h).toSet(),
      dew: cells('dew').where((c) => c >= 0 && c < w * h).toSet(),
      pods: i('pods', 0).clamp(0, w), goals: goals, stars: stars,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id, 'w': w, 'h': h, 'moves': moves, 'types': types, 'seed': seed,
        if (blocked.isNotEmpty) 'blocked': (blocked.toList()..sort()),
        if (dew.isNotEmpty) 'dew': (dew.toList()..sort()),
        if (pods > 0) 'pods': pods,
        'goals': [for (final g in goals) g.toJson()],
        'stars': stars,
      };

  /// The same garden on a smaller board (7 × 7 on phones under 360 dp): the last column and row are left out.
  /// Counts shrink with the board; moves stay the same, so it is a little easier.
  Level narrowed(int size) {
    if (w <= size && h <= size) return this;
    final nw = math.min(w, size), nh = math.min(h, size);
    Set<int> keep(Set<int> s) => {for (final c in s) if (c % w < nw && c ~/ w < nh) (c ~/ w) * nw + c % w};
    final scale = nw * nh / (w * h);
    return Level(id: id, w: nw, h: nh, moves: moves, types: types, seed: seed, blocked: keep(blocked), dew: keep(dew),
        pods: math.min(pods, nw), goals: [
          for (final g in goals)
            g.kind == GoalKind.collect || g.kind == GoalKind.score ? Goal(g.kind, piece: g.piece, count: (g.count * scale).round()) : g,
        ], stars: [for (final s in stars) (s * scale).round()]);
  }
}

// ───────────── What a move did (for the animation) ─────────────

class Fall {
  const Fall(this.piece, this.from, this.to);
  final Piece piece;

  /// Cell it fell from; negative for a new piece dropping in from above the board (−1 is just above the top row).
  final int from;
  final int to;
}

/// One step of a move: what cleared, what became special, what fell. A cascade is several steps.
class Step {
  Step(this.cascade);
  final int cascade;
  final Map<int, Piece> cleared = {};
  final Map<int, Piece> created = {};
  final List<int> dewCleared = [];
  final List<int> podsCollected = [];
  final List<Fall> falls = [];
  int score = 0;

  /// The biggest special effect set off in this step (for its sound and haptic).
  bool specialFired = false;
}

class MoveResult {
  MoveResult({required this.valid, this.steps = const [], this.reshuffled = false});
  final bool valid;
  final List<Step> steps;
  final bool reshuffled;
  int get cascades => steps.length;
}

// ───────────── The board ─────────────

class Garden {
  Garden._(this.level, this.rng) : cells = List.filled(level.w * level.h, null), dew = {...level.dew};

  /// A new board for [level]: no matches to start with, at least one move, seed pods a quarter of the way down.
  factory Garden.start(Level level, {int? seed}) {
    final g = Garden._(level, Mulberry32(seed ?? level.seed));
    g._fill();
    return g;
  }

  final Level level;
  final Mulberry32 rng;
  final List<Piece?> cells;
  final Set<int> dew;
  int _nextId = 1;

  // What has happened so far.
  int score = 0, movesUsed = 0, extraMoves = 0, matches = 0, cascadesMax = 0, specialsCreated = 0, podsCollected = 0, invalidSwaps = 0;
  final List<int> collected = List.filled(pieceNames.length, 0);

  /// Every piece cleared (Zen Garden's "Blooms grown").
  int blooms = 0;

  int get w => level.w;
  int get h => level.h;
  int get movesLeft => level.moves + extraMoves - movesUsed;
  bool isBlocked(int c) => level.blocked.contains(c);
  int x(int c) => c % w;
  int y(int c) => c ~/ w;
  int at(int x, int y) => y * w + x;
  bool inBoard(int x, int y) => x >= 0 && y >= 0 && x < w && y < h;

  Piece _new(int type, [Special s = Special.none]) => Piece(_nextId++, type, s);

  // ───────────── Making a board ─────────────

  void _fill() {
    for (var tries = 0; tries < 200; tries++) {
      for (var c = 0; c < cells.length; c++) {
        cells[c] = isBlocked(c) ? null : _new(_typeWithoutMatch(c));
      }
      _placePods();
      if (hasMove()) return;
    }
  }

  /// A colour that doesn't make a line of three with the two to the left or the two above.
  int _typeWithoutMatch(int c) {
    final avoid = <int>{};
    final cx = x(c), cy = y(c);
    if (cx >= 2) {
      final a = cells[c - 1], b = cells[c - 2];
      if (a != null && b != null && a.type == b.type) avoid.add(a.type);
    }
    if (cy >= 2) {
      final a = cells[c - w], b = cells[c - 2 * w];
      if (a != null && b != null && a.type == b.type) avoid.add(a.type);
    }
    final options = [for (var t = 0; t < level.types; t++) if (!avoid.contains(t)) t];
    return options[rng.nextInt(options.length)];
  }

  void _placePods() {
    final n = level.pods;
    final used = <int>{};
    for (var i = 0; i < n; i++) {
      // Spread out, each in the nearest column with no blocked tile (a pod behind one falls slowly).
      final want = ((i + 0.5) * w / n).floor();
      final order = [for (var d = 0; d < w; d++) ...{want + d, want - d}].where((c) => c >= 0 && c < w && !used.contains(c));
      final col = order.firstWhere((c) => _column(c).length == h, orElse: () => order.firstOrNull ?? want);
      used.add(col);
      // A quarter of the way down (row 2 of 8): a fair way to fall, not the whole board.
      final column = _column(col);
      final spot = column.where((c) => y(c) >= h ~/ 4).firstOrNull ?? column.firstOrNull;
      if (spot != null) cells[spot] = _new(podType);
    }
  }

  /// A column's playable cells, top to bottom.
  List<int> _column(int col) => [for (var r = 0; r < h; r++) if (!isBlocked(at(col, r))) at(col, r)];

  // ───────────── Matches ─────────────

  /// Every group of three or more in a line (lines that touch join into one group: an L or a T).
  List<MatchGroup> findMatches() {
    final runs = <MatchRun>[];
    for (final horizontal in [true, false]) {
      final outer = horizontal ? h : w, inner = horizontal ? w : h;
      for (var o = 0; o < outer; o++) {
        var start = 0;
        for (var i = 1; i <= inner; i++) {
          int cell(int k) => horizontal ? at(k, o) : at(o, k);
          final prev = cells[cell(i - 1)];
          final cur = i < inner ? cells[cell(i)] : null;
          final same = cur != null && prev != null && prev.matches && cur.matches && cur.type == prev.type;
          if (!same) {
            if (i - start >= 3 && prev != null && prev.matches) {
              runs.add(MatchRun(horizontal, [for (var k = start; k < i; k++) cell(k)]));
            }
            start = i;
          }
        }
      }
    }
    // Join runs that share a cell.
    final groups = <MatchGroup>[];
    for (final r in runs) {
      final touching = groups.where((g) => r.cells.any(g.cells.contains)).toList();
      final merged = MatchGroup(cells[r.cells.first]!.type)..runs.add(r);
      for (final g in touching) {
        merged.runs.addAll(g.runs);
        groups.remove(g);
      }
      for (final rr in merged.runs) {
        merged.cells.addAll(rr.cells);
      }
      groups.add(merged);
    }
    return groups;
  }

  /// Whether a line of three passes through cell [c] (checked only around it: fast).
  bool _matchAt(int c) {
    final p = cells[c];
    if (p == null || !p.matches) return false;
    bool same(int xx, int yy) => inBoard(xx, yy) && cells[at(xx, yy)]?.type == p.type && cells[at(xx, yy)]!.matches;
    final cx = x(c), cy = y(c);
    var run = 1;
    for (var k = cx - 1; same(k, cy); k--) {
      run++;
    }
    for (var k = cx + 1; same(k, cy); k++) {
      run++;
    }
    if (run >= 3) return true;
    run = 1;
    for (var k = cy - 1; same(cx, k); k--) {
      run++;
    }
    for (var k = cy + 1; same(cx, k); k++) {
      run++;
    }
    return run >= 3;
  }

  bool adjacent(int a, int b) => (x(a) - x(b)).abs() + (y(a) - y(b)).abs() == 1;

  /// Whether swapping [a] and [b] would do something (a line, or two specials, or a Rainbow Seed).
  bool wouldWork(int a, int b) {
    if (!adjacent(a, b)) return false;
    final pa = cells[a], pb = cells[b];
    if (pa == null || pb == null) return false;
    if (pa.isRainbow || pb.isRainbow) return !(pa.isPod || pb.isPod);
    if (pa.isSpecial && pb.isSpecial) return true;
    cells[a] = pb;
    cells[b] = pa;
    final ok = _matchAt(a) || _matchAt(b);
    cells[a] = pa;
    cells[b] = pb;
    return ok;
  }

  /// A move that works, or null. [from] turns where the search starts, so hints vary.
  (int, int)? findMove({int from = 0}) {
    final n = cells.length;
    for (var k = 0; k < n; k++) {
      final c = (k + from) % n;
      if (x(c) + 1 < w && wouldWork(c, c + 1)) return (c, c + 1);
      if (y(c) + 1 < h && wouldWork(c, c + w)) return (c, c + w);
    }
    return null;
  }

  bool hasMove() => findMove() != null;

  /// Every move that works (the level checker picks among them).
  List<(int, int)> allMoves() => [
        for (var c = 0; c < cells.length; c++) ...[
          if (x(c) + 1 < w && wouldWork(c, c + 1)) (c, c + 1),
          if (y(c) + 1 < h && wouldWork(c, c + w)) (c, c + w),
        ],
      ];

  // ───────────── A move ─────────────

  /// Swap two neighbouring pieces. A swap that does nothing is undone: no move used, nothing lost.
  MoveResult swap(int a, int b) {
    if (!wouldWork(a, b)) {
      if (adjacent(a, b) && cells[a] != null && cells[b] != null) invalidSwaps++;
      return MoveResult(valid: false);
    }
    final pa = cells[a]!, pb = cells[b]!;
    cells[a] = pb;
    cells[b] = pa;
    movesUsed++;
    final steps = <Step>[];

    // Special swaps clear straight away.
    Set<int>? blast;
    if (pa.isRainbow && pb.isRainbow) {
      blast = {for (var c = 0; c < cells.length; c++) if (cells[c] != null && !cells[c]!.isPod) c};
    } else if (pa.isRainbow || pb.isRainbow) {
      final other = pa.isRainbow ? pb : pa;
      final rainbowCell = pa.isRainbow ? b : a;
      blast = {rainbowCell, for (var c = 0; c < cells.length; c++) if (cells[c]?.type == other.type) c};
      cells[rainbowCell]!.special = Special.none; // spent: it doesn't go off again
    } else if (pa.isSpecial && pb.isSpecial) {
      blast = _comboArea(pa.special, pb.special, b);
    }
    if (blast != null) {
      final step = Step(1)..specialFired = true;
      _clear(step, blast, const {});
      _gravity(step);
      steps.add(step);
    }
    _resolve(steps, swapped: {a, b});
    final reshuffled = reshuffleIfStuck();
    return MoveResult(valid: true, steps: steps, reshuffled: reshuffled);
  }

  /// Two specials swapped together: a bigger, still gentle effect around [c].
  Set<int> _comboArea(Special s1, Special s2, int c) {
    bool breeze(Special s) => s == Special.breezeRow || s == Special.breezeCol;
    final cx = x(c), cy = y(c);
    final out = <int>{};
    void row(int r) {
      if (r >= 0 && r < h) out.addAll([for (var k = 0; k < w; k++) at(k, r)]);
    }

    void col(int k) {
      if (k >= 0 && k < w) out.addAll([for (var r = 0; r < h; r++) at(k, r)]);
    }

    if (breeze(s1) && breeze(s2)) {
      row(cy);
      col(cx); // a cross
    } else if (breeze(s1) || breeze(s2)) {
      for (var d = -1; d <= 1; d++) {
        row(cy + d);
        col(cx + d); // a thick cross
      }
    } else {
      for (var dy = -2; dy <= 2; dy++) {
        for (var dx = -2; dx <= 2; dx++) {
          if (inBoard(cx + dx, cy + dy)) out.add(at(cx + dx, cy + dy)); // 5×5
        }
      }
    }
    return out;
  }

  /// Lines clear, pieces fall, new ones drop in, and again until nothing matches.
  void _resolve(List<Step> steps, {Set<int> swapped = const {}}) {
    var cascade = steps.length;
    for (var guard = 0; guard < 100; guard++) {
      final groups = findMatches();
      if (groups.isEmpty) {
        // Seed pods on the bottom row are collected; the pieces above fall into their place.
        final pods = [for (var col = 0; col < w; col++) ?_column(col).lastOrNull].where((c) => cells[c]?.isPod ?? false).toList();
        if (pods.isEmpty) break;
        final step = Step(cascade);
        for (final c in pods) {
          step.podsCollected.add(c);
          step.cleared[c] = cells[c]!;
          cells[c] = null;
          podsCollected++;
        }
        _gravity(step);
        steps.add(step);
        continue;
      }
      cascade++;
      final step = Step(cascade);
      final keep = <int>{};
      for (final g in groups) {
        matches++;
        final made = g.special;
        if (made == Special.none) continue;
        // The new special appears where the person swapped, else in the middle of the longest line.
        final spot = g.cells.where((c) => swapped.contains(c) && !(cells[c]?.isSpecial ?? true)).firstOrNull ??
            g.cells.where((c) => !(cells[c]?.isSpecial ?? true)).toList().elementAtOrNull(g.longest.cells.length ~/ 2) ??
            g.cells.where((c) => !(cells[c]?.isSpecial ?? true)).firstOrNull;
        if (spot == null) continue;
        final piece = cells[spot]!;
        final created = _new(made == Special.rainbow ? rainbowType : piece.type, made);
        step.created[spot] = created;
        keep.add(spot);
        specialsCreated++;
      }
      _clear(step, {for (final g in groups) ...g.cells}, keep);
      for (final e in step.created.entries) {
        cells[e.key] = e.value;
      }
      _gravity(step);
      steps.add(step);
      swapped = const {};
    }
    cascadesMax = math.max(cascadesMax, steps.where((s) => s.cleared.isNotEmpty && s.podsCollected.isEmpty).length);
  }

  /// Clears [start] and everything the specials in it set off (a chain), except the cells in [keep].
  void _clear(Step step, Set<int> start, Set<int> keep) {
    final queue = [...start];
    final seen = <int>{...start};
    while (queue.isNotEmpty) {
      final c = queue.removeLast();
      final p = cells[c];
      if (p == null || keep.contains(c) || p.isPod) continue;
      if (p.isSpecial) {
        step.specialFired = true;
        for (final t in _effect(p, c)) {
          if (seen.add(t)) queue.add(t);
        }
      }
    }
    var count = 0;
    for (final c in seen) {
      final p = cells[c];
      if (p == null || keep.contains(c) || p.isPod) continue;
      step.cleared[c] = p;
      cells[c] = null;
      count++;
      blooms++;
      if (p.type >= 0) collected[p.type]++;
      if (dew.remove(c)) step.dewCleared.add(c);
    }
    // Points: 10 a piece, a gentle extra for each cascade step (×1, ×1.5, ×2 … up to ×3).
    final gain = (count * 10 * math.min(1 + 0.5 * (step.cascade - 1), 3)).round() + 50 * step.created.length;
    step.score += gain;
    score += gain;
  }

  /// The cells a special clears when it goes off at [c].
  Iterable<int> _effect(Piece p, int c) sync* {
    final cx = x(c), cy = y(c);
    switch (p.special) {
      case Special.breezeRow:
        for (var k = 0; k < w; k++) {
          yield at(k, cy);
        }
      case Special.breezeCol:
        for (var r = 0; r < h; r++) {
          yield at(cx, r);
        }
      case Special.blossom:
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            if (inBoard(cx + dx, cy + dy)) yield at(cx + dx, cy + dy);
          }
        }
      case Special.rainbow:
        // Set off by another special: it clears the most common flower.
        final counts = List.filled(level.types, 0);
        for (final q in cells) {
          if (q != null && q.type >= 0 && q.type < level.types) counts[q.type]++;
        }
        final most = counts.indexOf(counts.reduce(math.max));
        for (var k = 0; k < cells.length; k++) {
          if (cells[k]?.type == most) yield k;
        }
      case Special.none:
        break;
    }
  }

  /// Pieces fall down their column (passing behind blocked tiles); new pieces drop in from the top.
  void _gravity(Step step) {
    for (var col = 0; col < w; col++) {
      final cellsInCol = _column(col);
      final pieces = [for (final c in cellsInCol) if (cells[c] != null) (c, cells[c]!)];
      final empty = cellsInCol.length - pieces.length;
      if (empty == 0) continue;
      for (var i = cellsInCol.length - 1, k = pieces.length - 1; i >= 0; i--, k--) {
        final to = cellsInCol[i];
        if (k >= 0) {
          final (from, piece) = pieces[k];
          cells[to] = piece;
          if (from != to) step.falls.add(Fall(piece, from, to));
        } else {
          final piece = _new(rng.nextInt(level.types));
          cells[to] = piece;
          step.falls.add(Fall(piece, -(empty - i), to)); // −1 just above the board, −2 above that …
        }
      }
    }
  }

  /// If no move is left (or [force]), the same pieces are mixed again: no lines, at least one move. The screen
  /// shows "Fresh blooms!". True if it reshuffled.
  bool reshuffleIfStuck({bool force = false}) => (force || !hasMove()) && _reshuffle();

  bool _reshuffle() {
    final spots = [for (var c = 0; c < cells.length; c++) if (cells[c] != null && !cells[c]!.isPod) c];
    final pieces = [for (final c in spots) cells[c]!];
    for (var tries = 0; tries < 100; tries++) {
      seededShuffle(pieces, rng);
      for (var i = 0; i < spots.length; i++) {
        cells[spots[i]] = pieces[i];
      }
      if (findMatches().isEmpty && hasMove()) return true;
    }
    // Rare: fresh colours instead.
    for (final c in spots) {
      cells[c] = null;
    }
    for (final c in spots) {
      cells[c] = _new(_typeWithoutMatch(c));
    }
    if (!hasMove()) _fill();
    return true;
  }

  // ───────────── Goals ─────────────

  /// How far along each goal is: (done, needed).
  List<(int, int)> goalProgress() => [
        for (final g in level.goals)
          switch (g.kind) {
            GoalKind.collect => (math.min(collected[g.piece], g.count), g.count),
            GoalKind.score => (math.min(score, g.count), g.count),
            GoalKind.dew => (level.dew.length - dew.length, level.dew.length),
            GoalKind.pods => (math.min(podsCollected, level.pods), level.pods),
          },
      ];

  bool get goalsMet => goalProgress().every((p) => p.$1 >= p.$2);
  bool get outOfMoves => movesLeft <= 0 && !goalsMet;

  /// 1–3 stars by score (at least one for finishing).
  int get stars => level.stars.where((s) => score >= s).length.clamp(1, 3);

  // ───────────── Saving ─────────────

  Map<String, dynamic> toJson() => {
        'cells': [for (final p in cells) p?.toJson()],
        'dew': (dew.toList()..sort()),
        'rng': rng.state,
        'score': score, 'movesUsed': movesUsed, 'extraMoves': extraMoves, 'matches': matches, 'cascadesMax': cascadesMax,
        'specialsCreated': specialsCreated, 'pods': podsCollected, 'invalidSwaps': invalidSwaps, 'collected': collected, 'blooms': blooms,
      };

  /// A saved board for [level], or null if it doesn't fit.
  static Garden? fromJson(Level level, Object? j) {
    if (j is! Map || j['cells'] is! List || (j['cells'] as List).length != level.w * level.h) return null;
    final g = Garden._(level, Mulberry32(0)..state = (j['rng'] as num?)?.toInt() ?? level.seed);
    final cells = j['cells'] as List;
    for (var c = 0; c < cells.length; c++) {
      final p = cells[c];
      if (p is Map && !level.blocked.contains(c)) {
        final s = Special.values.where((v) => v.name == p['s']).firstOrNull ?? Special.none;
        g.cells[c] = g._new((p['t'] as num?)?.toInt() ?? 0, s);
      }
    }
    g.dew
      ..clear()
      ..addAll([for (final d in (j['dew'] as List? ?? const [])) if (d is num) d.toInt()]);
    int n(String k) => (j[k] as num?)?.toInt() ?? 0;
    g
      ..score = n('score')
      ..movesUsed = n('movesUsed')
      ..extraMoves = n('extraMoves')
      ..matches = n('matches')
      ..cascadesMax = n('cascadesMax')
      ..specialsCreated = n('specialsCreated')
      ..podsCollected = n('pods')
      ..invalidSwaps = n('invalidSwaps')
      ..blooms = n('blooms');
    final col = j['collected'];
    if (col is List) {
      for (var i = 0; i < math.min(col.length, g.collected.length); i++) {
        g.collected[i] = (col[i] as num?)?.toInt() ?? 0;
      }
    }
    return g;
  }

  /// The board as text, one row per line (tests): letters for flowers (r l m b s p), * rainbow, o pod, # blocked, . empty.
  /// A special flower is upper case: R- (row breeze), R| (column breeze), R+ (blossom). Without specials: one letter each.
  String debug() {
    const letters = 'rlmbsp';
    final rows = <String>[];
    for (var r = 0; r < h; r++) {
      final sb = StringBuffer();
      for (var k = 0; k < w; k++) {
        final c = at(k, r);
        final p = cells[c];
        sb.write(isBlocked(c)
            ? '#'
            : p == null
                ? '.'
                : p.isPod
                    ? 'o'
                    : p.isRainbow
                        ? '*'
                        : p.isSpecial
                            ? letters[p.type].toUpperCase()
                            : letters[p.type]);
      }
      rows.add(sb.toString());
    }
    return rows.join('\n');
  }

  /// Sets the board from text in the [debug] format (one letter per cell; upper case = row breeze). For tests.
  void setBoard(String text, {Map<int, Special> specials = const {}}) {
    const letters = 'rlmbsp';
    final rows = text.trim().split('\n').map((r) => r.trim()).toList();
    for (var r = 0; r < h; r++) {
      for (var k = 0; k < w; k++) {
        final ch = rows[r][k];
        final c = at(k, r);
        cells[c] = switch (ch) {
          '#' || '.' => null,
          'o' => _new(podType),
          '*' => _new(rainbowType, Special.rainbow),
          _ => _new(letters.indexOf(ch.toLowerCase()), ch == ch.toUpperCase() ? Special.breezeRow : Special.none),
        };
        if (specials[c] != null) cells[c]!.special = specials[c]!;
      }
    }
  }
}

class MatchRun {
  MatchRun(this.horizontal, this.cells);
  final bool horizontal;
  final List<int> cells;
}

/// Touching lines of the same flower, cleared together.
class MatchGroup {
  MatchGroup(this.type);
  final int type;
  final List<MatchRun> runs = [];
  final Set<int> cells = {};

  MatchRun get longest => runs.reduce((a, b) => a.cells.length >= b.cells.length ? a : b);

  /// What special this group grows: 5 in a line → Rainbow Seed; an L or T → Blossom Burst; 4 in a line → Breeze
  /// Candy (clearing the row for a line across, the column for a line down).
  Special get special {
    final l = longest;
    if (l.cells.length >= 5) return Special.rainbow;
    if (runs.any((r) => r.horizontal) && runs.any((r) => !r.horizontal)) return Special.blossom;
    if (l.cells.length == 4) return l.horizontal ? Special.breezeRow : Special.breezeCol;
    return Special.none;
  }
}
