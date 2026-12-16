// Pixel work for free painting: the paint bucket and the eyedropper, done on
// plain RGBA bytes so they can be tested without a screen.

import 'dart:typed_data';
import 'dart:ui';

/// Pours [argb] at ([x],[y]) into every touching pixel of about the same
/// colour (within [tolerance], 0–255 per channel). Changes [rgba] in place and
/// returns how many pixels changed. The edge pixels get a soft blend so lines
/// drawn with antialiasing don't leave a white halo.
int floodFill(Uint8List rgba, int width, int height, int x, int y, int argb, {int tolerance = 40}) {
  if (x < 0 || y < 0 || x >= width || y >= height) return 0;
  final nr = (argb >> 16) & 0xFF, ng = (argb >> 8) & 0xFF, nb = argb & 0xFF;
  final start = (y * width + x) * 4;
  final sr = rgba[start], sg = rgba[start + 1], sb = rgba[start + 2], sa = rgba[start + 3];
  if ((sr - nr).abs() <= 2 && (sg - ng).abs() <= 2 && (sb - nb).abs() <= 2 && sa == 255) return 0;

  int diff(int i) => _max4((rgba[i] - sr).abs(), (rgba[i + 1] - sg).abs(), (rgba[i + 2] - sb).abs(), (rgba[i + 3] - sa).abs());

  final seen = Uint8List(width * height);
  final stack = <int>[x, y];
  final edge = <int>[];
  var changed = 0;
  while (stack.isNotEmpty) {
    final py = stack.removeLast(), px0 = stack.removeLast();
    var lx = px0;
    while (lx > 0 && !_done(seen, width, lx - 1, py) && diff(((py * width) + lx - 1) * 4) <= tolerance) {
      lx--;
    }
    var upOpen = false, downOpen = false;
    for (var px = lx; px < width; px++) {
      final k = py * width + px;
      if (seen[k] == 1) break;
      final i = k * 4;
      if (diff(i) > tolerance) {
        edge.add(k);
        break;
      }
      seen[k] = 1;
      rgba[i] = nr;
      rgba[i + 1] = ng;
      rgba[i + 2] = nb;
      rgba[i + 3] = 255;
      changed++;
      if (px == lx && lx > 0) edge.add(k - 1);
      if (py > 0) {
        final up = k - width;
        final open = seen[up] == 0 && diff(up * 4) <= tolerance;
        if (open && !upOpen) stack.addAll([px, py - 1]);
        if (!open && seen[up] == 0) edge.add(up);
        upOpen = open;
      }
      if (py < height - 1) {
        final dn = k + width;
        final open = seen[dn] == 0 && diff(dn * 4) <= tolerance;
        if (open && !downOpen) stack.addAll([px, py + 1]);
        if (!open && seen[dn] == 0) edge.add(dn);
        downOpen = open;
      }
    }
  }
  // Soften the rim: blend half-way into the pixels just past the edge that are
  // themselves close-ish (antialiased line fringe).
  for (final k in edge) {
    if (seen[k] == 1) continue;
    final i = k * 4;
    if (diff(i) > tolerance * 3) continue;
    seen[k] = 1;
    rgba[i] = (rgba[i] + nr) >> 1;
    rgba[i + 1] = (rgba[i + 1] + ng) >> 1;
    rgba[i + 2] = (rgba[i + 2] + nb) >> 1;
    rgba[i + 3] = 255;
  }
  return changed;
}

bool _done(Uint8List seen, int w, int x, int y) => seen[y * w + x] == 1;
int _max4(int a, int b, int c, int d) {
  var m = a > b ? a : b;
  if (c > m) m = c;
  return d > m ? d : m;
}

/// The colour under a pixel, opaque (the eyedropper).
int pixelAt(Uint8List rgba, int width, int height, int x, int y) {
  final cx = x.clamp(0, width - 1), cy = y.clamp(0, height - 1);
  final i = (cy * width + cx) * 4;
  return 0xFF000000 | (rgba[i] << 16) | (rgba[i + 1] << 8) | rgba[i + 2];
}

/// Smooths a hand-drawn line: a light moving average that keeps the ends where
/// the finger really was. [amount] 0 (off) … 1 (strong).
List<Offset> smoothPoints(List<Offset> pts, double amount) {
  if (amount <= 0 || pts.length < 3) return pts;
  final win = (1 + amount * 4).round();
  return [
    for (var i = 0; i < pts.length; i++)
      if (i == 0 || i == pts.length - 1)
        pts[i]
      else
        () {
          final a = (i - win).clamp(0, pts.length - 1), b = (i + win).clamp(0, pts.length - 1);
          var sx = 0.0, sy = 0.0;
          for (var j = a; j <= b; j++) {
            sx += pts[j].dx;
            sy += pts[j].dy;
          }
          final n = b - a + 1;
          return Offset(sx / n, sy / n);
        }(),
  ];
}
