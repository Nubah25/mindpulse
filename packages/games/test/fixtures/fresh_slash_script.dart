/// The scripted play behind Fresh Slash's shared vectors: used by test/fresh_slash_engine_test.dart on the phone's
/// Dart and by tool/web_vectors.dart in JavaScript. Plain Dart only (no test framework), so it compiles to JS.
library;

import 'package:mindpulse_games/src/games/fresh_slash/engine.dart';

/// Plays [o] for [seconds] at 60 frames a second, with a swipe straight across the screen at [y] (a share of the
/// height) every [every] seconds. Returns how many fruit each swipe sliced.
List<int> sweep(Orchard o, {double seconds = 20, double every = 0.25, double y = 0.45}) {
  final counts = <int>[];
  var nextSwipe = every;
  for (var f = 1; f <= seconds * 60; f++) {
    final t = f / 60;
    o.advance(t);
    if (t >= nextSwipe) {
      nextSwipe += every;
      final h = o.height * y;
      o.swipeStart(0, h, t);
      for (var k = 1; k <= 6; k++) {
        o.swipeTo(k * Orchard.width / 6, h, t + k * 0.015);
      }
      counts.add(o.swipeEnd());
    }
  }
  return counts;
}

/// What a vector records (tool/web_vectors.dart builds the same in the browser).
Map<String, Object> freshSlashVector(Orchard o, SlashMode mode, int seed, List<int> counts) => {
      'mode': mode.name,
      'seed': seed,
      'tossed': o.tossed,
      'sliced': o.fruitsSliced,
      'missed': o.fruitsMissed,
      'combos': o.combos,
      'maxCombo': o.maxCombo,
      'score': o.score,
      'counts': counts.join(','),
      'inAir': [for (final f in o.fruit) '${f.kind}:${f.x(o.now).toStringAsFixed(4)}:${f.y(o.now, o.height).toStringAsFixed(4)}'].join(' '),
    };
