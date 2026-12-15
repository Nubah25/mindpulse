/// Seeded random numbers shared by the games (MindWord's Daily Word, Candy Bloom's boards, Fresh Slash's fruit). Same seed, same
/// numbers, on the phone and in the browser.
library;

const _m32 = 0xFFFFFFFF;

/// 32-bit multiply that gives the same answer on the phone and in the browser (where numbers are doubles).
int _imul(int a, int b) {
  final ah = (a >> 16) & 0xFFFF, al = a & 0xFFFF, bh = (b >> 16) & 0xFFFF, bl = b & 0xFFFF;
  return (al * bl + (((ah * bl + al * bh) & 0xFFFF) << 16)) & _m32;
}

/// mulberry32: a tiny seeded generator. Same seed, same numbers, everywhere.
class Mulberry32 {
  Mulberry32(int seed) : _a = seed & _m32;
  int _a;

  int nextUint32() {
    _a = (_a + 0x6D2B79F5) & _m32;
    var t = _imul(_a ^ (_a >> 15), _a | 1);
    t = ((t + _imul(t ^ (t >> 7), t | 61)) & _m32) ^ t;
    return (t ^ (t >> 14)) & _m32;
  }

  /// 0 ≤ n < [max].
  int nextInt(int max) => (nextUint32() / 4294967296 * max).floor();

  /// 0 ≤ x < 1.
  double nextDouble() => nextUint32() / 4294967296;

  /// Where the generator is, so a saved game continues with the same numbers.
  int get state => _a;
  set state(int v) => _a = v & _m32;
}

void seededShuffle<T>(List<T> xs, Mulberry32 rng) {
  for (var i = xs.length - 1; i > 0; i--) {
    final j = rng.nextInt(i + 1);
    final t = xs[i];
    xs[i] = xs[j];
    xs[j] = t;
  }
}

