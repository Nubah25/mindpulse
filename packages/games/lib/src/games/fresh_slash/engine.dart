/// Fresh Slash's rules, shared by the phone and the web embed: when fruit is tossed and how it flies (per mode and
/// seed), what a swipe slices (line segments against circles, so a fast swipe never misses), combos, golden fruit,
/// points and the session numbers. No drawing here. Only + − × ÷ and square roots, so the browser gets exactly the
/// same fruit and slices as the phone (checked by test vectors).
///
/// The world is 1000 units wide; its height follows the screen. y grows downwards; fruit starts just below the
/// bottom edge and falls back off it. There are no bombs, no lives and nothing lost for missed fruit.
library;

import 'dart:math' as math;

import '../../common/rng.dart';

/// The fruit, in the order of their art. Mango, lychee and jackfruit are local favourites.
const fruitNames = [
  'watermelon', 'orange', 'mango', 'kiwi', 'strawberry', 'pineapple', 'lychee', 'banana', 'apple', 'coconut', 'dragon_fruit', 'grapes', 'jackfruit',
];

/// Each fruit's size (radius, in world units).
const fruitRadius = [80.0, 58.0, 60.0, 50.0, 48.0, 70.0, 44.0, 62.0, 56.0, 64.0, 62.0, 58.0, 84.0];

const goldenRadius = 70.0;

/// Swipes this many times to burst a golden fruit (one hit per swipe).
const goldenHits = 5;

/// A swipe this fast (world units a second) slices; slower movement is just a finger resting.
const minSliceSpeed = 350.0;

enum SlashMode { release, zen, frenzy }

SlashMode? slashModeNamed(String? name) => SlashMode.values.where((m) => m.name == name).firstOrNull;

class _ModeRules {
  const _ModeRules({required this.duration, required this.gravity, required this.firstGolden, required this.goldenEvery, required this.cluster});

  /// Seconds in a round (null: Zen Orchard has no end).
  final double? duration;

  /// Gravity as a share of the screen height per second²: lower is floatier.
  final double gravity;
  final double firstGolden, goldenEvery;

  /// Chance that a wave is a row of fruit at one height: a big combo for one long swipe.
  final double cluster;
}

const _rules = {
  SlashMode.release: _ModeRules(duration: 90, gravity: 1.35, firstGolden: 25, goldenEvery: 30, cluster: 0.18),
  SlashMode.zen: _ModeRules(duration: null, gravity: 0.85, firstGolden: 30, goldenEvery: 45, cluster: 0.08),
  SlashMode.frenzy: _ModeRules(duration: 60, gravity: 1.35, firstGolden: 10, goldenEvery: 15, cluster: 0.25),
};

class Fruit {
  Fruit({required this.id, required this.kind, required this.golden, required this.r, required this.x0, required this.vx, required this.vy, required this.t0, required this.g})
      : hp = golden ? goldenHits : 1;

  final int id;

  /// Index into [fruitNames]; a golden fruit has its own art and uses −1.
  final int kind;
  final bool golden;
  final double r, x0, vx, vy, t0, g;
  int hp;
  bool sliced = false;
  int _lastSwipe = -1;

  double x(double t) => x0 + vx * (t - t0);
  double y(double t, double height) {
    final dt = t - t0;
    return height + r - vy * dt + 0.5 * g * dt * dt;
  }

  /// Whether it is on its way down and below the bottom edge.
  bool gone(double t, double height) => t - t0 > vy / g && y(t, height) > height + r;
}

/// Something a swipe (or tap) did, for the screen: a slice, a golden hit, a golden burst.
class SliceEvent {
  const SliceEvent(this.fruit, {required this.x, required this.y, required this.dirX, required this.dirY, this.burst = false});
  final Fruit fruit;
  final double x, y;

  /// The swipe's direction (unit vector): halves fly apart across it.
  final double dirX, dirY;

  /// A golden fruit's last hit: a shower of small fruit and confetti.
  final bool burst;
  bool get goldenHit => fruit.golden && !burst;
}

/// One round (or one Zen Orchard visit).
class Orchard {
  Orchard(this.mode, {required int seed, this.height = 1600}) : _rng = Mulberry32(seed) {
    _nextGolden = _rules[mode]!.firstGolden;
  }

  static const width = 1000.0;
  final SlashMode mode;

  /// World height (the screen's height in world units). Fruit flies to the same share of it on any screen.
  double height;
  final Mulberry32 _rng;
  _ModeRules get _r => _rules[mode]!;

  /// Fruit in the air, in the order they were tossed.
  final List<Fruit> fruit = [];
  final List<Fruit> _queue = [];
  double _nextWave = 0.6;
  late double _nextGolden;
  int _nextId = 1;
  double now = 0;

  // The session numbers.
  int score = 0, fruitsSliced = 0, fruitsMissed = 0, combos = 0, maxCombo = 0, swipes = 0, tossed = 0;
  final List<double> swipeSpeeds = [];

  double? get duration => _r.duration;
  double? get timeLeft => duration == null ? null : math.max(0, duration! - now);
  bool get over => duration != null && now >= duration!;

  double get gravity => _r.gravity * height;

  // ───────────── Tossing fruit ─────────────

  double _between(double a, double b) => a + (b - a) * _rng.nextDouble();

  /// Seconds until the next wave, and how many fruit it brings, by mode and how far into the round it is.
  (double, int) _wave(double t) {
    switch (mode) {
      case SlashMode.release:
        final p = math.min(1.0, t / 90);
        return (1.5 - 0.75 * p, 1 + _rng.nextInt(math.min(4, 1 + (t / 25).floor())));
      case SlashMode.frenzy:
        return (0.55, 2 + _rng.nextInt(4));
      case SlashMode.zen:
        return (2.2, 1 + _rng.nextInt(2));
    }
  }

  Fruit _toss({required double t0, required double x0, required double apex, required double drift, int? kind, bool golden = false}) {
    final k = kind ?? _rng.nextInt(fruitNames.length);
    final r = golden ? goldenRadius : fruitRadius[k];
    final g = gravity;
    // Rise from just below the bottom (height + r) to a centre at (1 − apex) of the height.
    final vy = math.sqrt(2 * g * (apex * height + r));
    final vx = drift / (vy / g);
    tossed++;
    return Fruit(id: _nextId++, kind: golden ? -1 : k, golden: golden, r: r, x0: x0, vx: vx, vy: vy, t0: t0, g: g);
  }

  void _planWave(double t) {
    final (gap, size) = _wave(t);
    final cluster = t > 8 && _rng.nextDouble() < _r.cluster;
    if (cluster) {
      // A row of fruit at one height: one long swipe can slice them all.
      final n = mode == SlashMode.zen ? 3 : 4 + _rng.nextInt(3);
      final apex = _between(0.5, 0.7);
      final spacing = 150.0;
      final centre = _between(width / 2 - 100, width / 2 + 100);
      for (var i = 0; i < n; i++) {
        _queue.add(_toss(t0: t, x0: centre + (i - (n - 1) / 2) * spacing, apex: apex, drift: 0));
      }
    } else {
      for (var i = 0; i < size; i++) {
        final x0 = _between(130, width - 130);
        final drift = _between(-150, 150);
        _queue.add(_toss(t0: t + i * _between(0.05, 0.2), x0: x0, apex: _between(0.55, 0.85), drift: x0 + drift < 80 || x0 + drift > width - 80 ? -drift : drift));
      }
    }
    if (t >= _nextGolden) {
      _queue.add(_toss(t0: t + 0.3, x0: _between(300, width - 300), apex: _between(0.6, 0.75), drift: 0, golden: true));
      _nextGolden += _r.goldenEvery * _between(0.8, 1.2);
    }
    _nextWave = t + gap * _between(0.8, 1.2);
  }

  /// Move time on to [t]: new fruit is tossed, fruit that fell off the bottom is counted (never held against
  /// anyone) and dropped. Returns the fruit that left without being sliced.
  List<Fruit> advance(double t) {
    now = t;
    // A round stops tossing a moment before its end, so the last fruit can still be sliced.
    final lastToss = duration == null ? double.infinity : duration! - 1.2;
    while (_nextWave <= t && _nextWave <= lastToss) {
      _planWave(_nextWave);
    }
    for (var i = 0; i < _queue.length;) {
      if (_queue[i].t0 <= t) {
        fruit.add(_queue.removeAt(i));
      } else {
        i++;
      }
    }
    final missed = <Fruit>[];
    fruit.removeWhere((f) {
      if (!f.gone(t, height)) return false;
      if (!f.sliced) {
        fruitsMissed++;
        missed.add(f);
      }
      return true;
    });
    return missed;
  }

  // ───────────── Swipes ─────────────

  int _swipe = 0;
  double? _lx, _ly, _lt;
  int _slicesThisSwipe = 0;
  double _swipeDist = 0, _swipeTime = 0;

  void swipeStart(double x, double y, double t) {
    _swipe++;
    _lx = x;
    _ly = y;
    _lt = t;
    _slicesThisSwipe = 0;
    _swipeDist = 0;
    _swipeTime = 0;
  }

  /// The finger moved to (x, y) at time t: every fruit the segment since the last sample crosses is sliced (if the
  /// movement is fast enough to count as a swipe).
  List<SliceEvent> swipeTo(double x, double y, double t) {
    final lx = _lx, ly = _ly, lt = _lt;
    if (lx == null || ly == null || lt == null) {
      swipeStart(x, y, t);
      return const [];
    }
    final dx = x - lx, dy = y - ly;
    final len = math.sqrt(dx * dx + dy * dy);
    final dt = t - lt;
    _lx = x;
    _ly = y;
    _lt = t;
    if (len == 0 || dt <= 0) return const [];
    _swipeDist += len;
    _swipeTime += dt;
    if (len / dt < minSliceSpeed) return const [];
    final events = <SliceEvent>[];
    for (final f in fruit) {
      if (f.sliced || f._lastSwipe == _swipe) continue;
      final cx = f.x(t), cy = f.y(t, height);
      if (!_segmentHitsCircle(lx, ly, x, y, cx, cy, f.r)) continue;
      events.add(_hit(f, cx, cy, dx / len, dy / len));
    }
    return events;
  }

  /// The finger lifted. Returns how many fruit this swipe sliced (3 or more is a combo).
  int swipeEnd() {
    if (_lx == null) return 0;
    _lx = _ly = _lt = null;
    if (_swipeTime > 0 && _swipeDist > 0) {
      swipes++;
      swipeSpeeds.add(_swipeDist / _swipeTime);
    }
    final n = _slicesThisSwipe;
    maxCombo = math.max(maxCombo, n);
    if (n >= 3) {
      combos++;
      score += 10 * n; // the combo bonus
    }
    _slicesThisSwipe = 0;
    return n;
  }

  /// "Tap to slice" (a setting for anyone who finds fast swiping hard): the fruit under the finger is sliced.
  SliceEvent? tap(double x, double y, double t) {
    _swipe++;
    swipes++;
    Fruit? best;
    var bestD = double.infinity;
    for (final f in fruit) {
      if (f.sliced) continue;
      final dx = f.x(t) - x, dy = f.y(t, height) - y;
      final d = dx * dx + dy * dy;
      final reach = f.r * 1.2;
      if (d <= reach * reach && d < bestD) {
        best = f;
        bestD = d;
      }
    }
    if (best == null) return null;
    final e = _hit(best, best.x(t), best.y(t, height), 1, 0);
    _slicesThisSwipe = 0; // a tap is never a combo
    return e;
  }

  SliceEvent _hit(Fruit f, double cx, double cy, double dirX, double dirY) {
    f._lastSwipe = _swipe;
    if (f.golden) {
      f.hp--;
      score += 5;
      if (f.hp > 0) return SliceEvent(f, x: cx, y: cy, dirX: dirX, dirY: dirY);
      f.sliced = true;
      fruitsSliced++;
      _slicesThisSwipe++;
      score += 50;
      return SliceEvent(f, x: cx, y: cy, dirX: dirX, dirY: dirY, burst: true);
    }
    f.sliced = true;
    fruitsSliced++;
    _slicesThisSwipe++;
    score += 10;
    return SliceEvent(f, x: cx, y: cy, dirX: dirX, dirY: dirY);
  }

  /// Mean and spread of swipe speed (world units a second).
  (double, double) get swipeSpeedStats {
    if (swipeSpeeds.isEmpty) return (0, 0);
    final mean = swipeSpeeds.reduce((a, b) => a + b) / swipeSpeeds.length;
    final v = swipeSpeeds.map((s) => (s - mean) * (s - mean)).reduce((a, b) => a + b) / swipeSpeeds.length;
    return (mean, math.sqrt(v));
  }
}

/// Does the segment (ax, ay)–(bx, by) come within r of (cx, cy)?
bool _segmentHitsCircle(double ax, double ay, double bx, double by, double cx, double cy, double r) {
  final dx = bx - ax, dy = by - ay;
  final l2 = dx * dx + dy * dy;
  var t = l2 == 0 ? 0.0 : ((cx - ax) * dx + (cy - ay) * dy) / l2;
  if (t < 0) t = 0;
  if (t > 1) t = 1;
  final px = ax + t * dx - cx, py = ay + t * dy - cy;
  return px * px + py * py <= r * r;
}

/// For tests: the same check, public.
bool segmentHitsCircle(double ax, double ay, double bx, double by, double cx, double cy, double r) => _segmentHitsCircle(ax, ay, bx, by, cx, cy, r);
