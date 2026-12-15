// Candy Bloom's shared vectors, compiled to JavaScript: the web embed must make exactly the same boards, drops and
// scores as the phone (JavaScript numbers differ from Dart's on the phone, so this is checked, not assumed).
//   cd packages/games
//   dart compile js -O1 tool/web_vectors.dart -o build/web_vectors.js && node build/web_vectors.js
// Exits 1 on any difference. test/candy_bloom_web_vectors_test.dart runs it with the games tests (and so in CI).
// ignore_for_file: avoid_print
import 'dart:convert';

import 'package:mindpulse_games/src/common/rng.dart';
import 'package:mindpulse_games/src/games/candy_bloom/engine.dart';

import '../test/fixtures/candy_bloom_vectors.g.dart';

void main() {
  var failures = 0;
  void check(String what, Object? got, Object? want) {
    if (got.toString() != want.toString()) {
      failures++;
      print('MISMATCH $what\n  got:  $got\n  want: $want');
    }
  }

  final r = Mulberry32(4294967295);
  check('mulberry32', [r.nextUint32(), r.nextUint32(), r.nextUint32(), r.nextUint32()], [3850105811, 813802916, 3073704848, 4054706436]);

  var n = 0;
  for (final v in (jsonDecode(candyBloomVectors) as List).cast<Map<String, dynamic>>()) {
    final l = Level(id: 1, moves: 30, types: v['types'] as int, seed: v['seed'] as int, goals: const [Goal(GoalKind.score, count: 1)], stars: const [1, 2, 3], blocked: const {27, 36});
    final g = Garden.start(l);
    check('seed ${v['seed']} start', g.debug(), v['start']);
    for (final m in (v['moves'] as List).cast<List>()) {
      check('seed ${v['seed']} move $m valid', g.swap(m[0] as int, m[1] as int).valid, true);
    }
    check('seed ${v['seed']} after', g.debug(), v['after']);
    check('seed ${v['seed']} score', g.score, v['score']);
    n++;
  }
  print(failures == 0 ? 'web vectors: $n boards match' : 'web vectors: $failures mismatches');
  if (failures > 0) throw StateError('web vectors differ');
}
