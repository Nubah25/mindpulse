import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/src/games/fresh_slash/engine.dart';

import 'fixtures/fresh_slash_script.dart';

void main() {
  group('hit detection', () {
    test('a segment that passes through, touches or misses a circle', () {
      expect(segmentHitsCircle(0, 0, 100, 0, 50, 10, 20), isTrue); // through
      expect(segmentHitsCircle(0, 0, 100, 0, 50, 20, 20), isTrue); // just touching
      expect(segmentHitsCircle(0, 0, 100, 0, 50, 21, 20), isFalse);
      expect(segmentHitsCircle(0, 0, 100, 0, 130, 0, 20), isFalse); // beyond the end
      expect(segmentHitsCircle(0, 0, 100, 0, 115, 0, 20), isTrue); // near the end
      expect(segmentHitsCircle(50, 50, 50, 50, 55, 50, 10), isTrue); // a point
    });

    test('one fast swipe across three fruit slices all three: a combo', () {
      final o = Orchard(SlashMode.release, seed: 1);
      final t = 0.0;
      for (final x in [200.0, 500.0, 800.0]) {
        o.fruit.add(Fruit(id: x.toInt(), kind: 1, golden: false, r: 58, x0: x, vx: 0, vy: 0, t0: t, g: 0.0001));
      }
      final y = o.fruit.first.y(t, o.height);
      o.swipeStart(0, y, t);
      // Only two samples: one long segment crossing all three fruit (a very fast swipe).
      final events = o.swipeTo(1000, y, t + 0.05);
      expect(events, hasLength(3));
      expect(o.swipeEnd(), 3);
      expect(o.combos, 1);
      expect(o.maxCombo, 3);
      expect(o.fruitsSliced, 3);
      expect(o.score, 3 * 10 + 30);
    });

    test('a slow movement over fruit does not slice it', () {
      final o = Orchard(SlashMode.release, seed: 1);
      o.fruit.add(Fruit(id: 1, kind: 0, golden: false, r: 80, x0: 500, vx: 0, vy: 0, t0: 0, g: 0.0001));
      final y = o.fruit.first.y(0, o.height);
      o.swipeStart(400, y, 0);
      expect(o.swipeTo(600, y, 2), isEmpty); // 100 units a second
      o.swipeEnd();
      expect(o.fruitsSliced, 0);
      expect(o.swipes, 1);
    });

    test('a golden fruit takes several swipes; the last one bursts it', () {
      final o = Orchard(SlashMode.frenzy, seed: 1);
      o.fruit.add(Fruit(id: 1, kind: -1, golden: true, r: goldenRadius, x0: 500, vx: 0, vy: 0, t0: 0, g: 0.0001));
      final y = o.fruit.first.y(0, o.height);
      final events = <SliceEvent>[];
      for (var i = 0; i < goldenHits; i++) {
        o.swipeStart(300, y, i.toDouble());
        events.addAll(o.swipeTo(700, y, i + 0.05));
        // The same swipe going back over it doesn't count twice.
        events.addAll(o.swipeTo(300, y, i + 0.1));
        o.swipeEnd();
      }
      expect(events, hasLength(goldenHits));
      expect(events.where((e) => e.goldenHit), hasLength(goldenHits - 1));
      expect(events.last.burst, isTrue);
      expect(o.fruitsSliced, 1);
    });

    test('tap to slice: the fruit under the finger', () {
      final o = Orchard(SlashMode.release, seed: 1);
      o.fruit.add(Fruit(id: 1, kind: 3, golden: false, r: 50, x0: 500, vx: 0, vy: 0, t0: 0, g: 0.0001));
      final y = o.fruit.first.y(0, o.height);
      expect(o.tap(100, y, 0), isNull);
      expect(o.tap(540, y, 0)?.fruit.id, 1);
      expect(o.fruitsSliced, 1);
      expect(o.combos, 0);
    });
  });

  group('tossing fruit', () {
    test('fruit rises from below the bottom to the planned height and falls back off; missed fruit is only counted', () {
      final o = Orchard(SlashMode.release, seed: 7);
      var highest = double.infinity;
      for (var f = 1; f <= 600; f++) {
        o.advance(f / 60);
        for (final fr in o.fruit) {
          highest = highest < fr.y(f / 60, o.height) ? highest : fr.y(f / 60, o.height);
        }
      }
      expect(o.tossed, greaterThan(3));
      expect(highest, greaterThan(o.height * 0.1)); // never above the top 10%
      expect(highest, lessThan(o.height * 0.5));
      expect(o.fruitsMissed, greaterThan(0));
      expect(o.score, 0); // missing never costs anything
    });

    test('rounds: Release lasts 90 s and gets busier; Frenzy 60 s and busy; Zen Orchard has no end and is calmer', () {
      int tossedIn(SlashMode m, double from, double to) {
        final o = Orchard(m, seed: 3);
        var before = 0;
        for (var f = 1; f <= to * 60; f++) {
          o.advance(f / 60);
          if (f == (from * 60).round()) before = o.tossed;
        }
        return o.tossed - before;
      }

      final release = Orchard(SlashMode.release, seed: 1)..advance(90);
      expect(release.over, isTrue);
      expect(Orchard(SlashMode.release, seed: 1).duration, 90);
      expect(Orchard(SlashMode.frenzy, seed: 1).duration, 60);
      final zen = Orchard(SlashMode.zen, seed: 1)..advance(600);
      expect(zen.over, isFalse);
      expect(zen.timeLeft, isNull);
      expect(tossedIn(SlashMode.release, 60, 85), greaterThan(tossedIn(SlashMode.release, 0, 25)));
      expect(tossedIn(SlashMode.frenzy, 0, 25), greaterThan(tossedIn(SlashMode.release, 0, 25)));
      expect(tossedIn(SlashMode.zen, 0, 60), lessThan(tossedIn(SlashMode.release, 0, 60)));
    });

    test('golden fruit appears now and then', () {
      final o = Orchard(SlashMode.frenzy, seed: 5);
      var golden = 0;
      final seen = <int>{};
      for (var f = 1; f <= 60 * 60; f++) {
        o.advance(f / 60);
        for (final fr in o.fruit) {
          if (fr.golden && seen.add(fr.id)) golden++;
        }
      }
      expect(golden, inInclusiveRange(2, 6));
    });

    test('fruit flies the same way on any screen shape (a share of the height, in the same time)', () {
      final tall = Orchard(SlashMode.release, seed: 9, height: 2000), wide = Orchard(SlashMode.release, seed: 9, height: 600);
      tall.advance(3);
      wide.advance(3);
      expect(tall.fruit.map((f) => f.kind), wide.fruit.map((f) => f.kind));
      final a = tall.fruit.first, b = wide.fruit.first;
      expect(a.vy / a.g, closeTo(b.vy / b.g, 0.05)); // time to the top
    });

    test('the session numbers', () {
      final o = Orchard(SlashMode.frenzy, seed: 2);
      final counts = sweep(o, seconds: 30);
      expect(o.swipes, counts.length);
      expect(o.fruitsSliced, greaterThan(10));
      expect(o.maxCombo, counts.reduce((a, b) => a > b ? a : b));
      expect(o.combos, counts.where((c) => c >= 3).length);
      final (mean, std) = o.swipeSpeedStats;
      expect(mean, greaterThan(minSliceSpeed));
      expect(std, greaterThanOrEqualTo(0));
    });
  });

  test('shared vectors: the same mode and seed always toss the same fruit and slice the same way', () {
    final vectors = <Map<String, Object>>[];
    for (final (mode, seed) in [(SlashMode.release, 1), (SlashMode.release, 42), (SlashMode.zen, 7), (SlashMode.frenzy, 3), (SlashMode.frenzy, 99)]) {
      final o = Orchard(mode, seed: seed, height: 1600);
      final counts = sweep(o, seconds: 20);
      vectors.add(freshSlashVector(o, mode, seed, counts));
    }
    final file = File('test/fixtures/fresh_slash_vectors.json');
    if (Platform.environment['UPDATE_VECTORS'] == '1' || !file.existsSync()) {
      final text = const JsonEncoder.withIndent('  ').convert(vectors);
      file.writeAsStringSync('$text\n');
      File('test/fixtures/fresh_slash_vectors.g.dart').writeAsStringSync(
          "// Generated by test/fresh_slash_engine_test.dart (UPDATE_VECTORS=1). Do not edit.\nconst freshSlashVectors = r'''\n$text\n''';\n");
    }
    expect(vectors, jsonDecode(file.readAsStringSync()));
  });
}
