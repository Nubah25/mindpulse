/// Every built-in garden can be finished: the checker plays each one (8 × 8, and the 7 × 7 board small phones
/// get) and at least 80% of its plays must meet the goals within the moves — the spec's bar. The levels were built
/// to reach 90% with 200 plays (tool/make_levels.dart); here fewer plays keep CI quick.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/src/games/candy_bloom/check.dart';
import 'package:mindpulse_games/src/games/candy_bloom/engine.dart';

void main() {
  final levels = [for (final j in jsonDecode(File('assets/candy_bloom/levels.json').readAsStringSync())['levels'] as List) Level.fromJson(j)!];

  test('every built-in garden can be finished by at least 80% of plays', () {
    final weak = <String>[];
    for (final l in levels) {
      for (final (name, level, plays) in [('8×8', l, 40), ('7×7', l.narrowed(7), 30)]) {
        final c = checkLevel(level, plays: plays);
        if (!c.ok) weak.add('level ${l.id} $name: ${(c.finishRate * 100).round()}%');
      }
    }
    expect(weak, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('moves stay calm: no garden needs more than 45', () {
    expect(levels.map((l) => l.moves).reduce((a, b) => a > b ? a : b), lessThanOrEqualTo(45));
  });
}
