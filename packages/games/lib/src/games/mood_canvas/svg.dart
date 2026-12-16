/// Reads MoodCanvas coloring designs: an SVG whose fillable areas are closed `<path>`s with ids (inside
/// `<g id="regions">`), with line art (paths and short text) in `<g id="lines">` on top. Only what the designs use
/// is read: path data (all commands, absolute and relative, including arcs), the viewBox, `data-*` details,
/// stroke widths and `<text>`. Anything else in the file is ignored.
library;

import 'dart:math' as math;
import 'dart:ui';

class DesignText {
  const DesignText(this.text, this.x, this.y, this.size, {this.anchor = 'middle', this.bold = true});
  final String text;
  final double x, y, size;
  final String anchor;
  final bool bold;
}

class Region {
  Region(this.id, this.path, this.closed);
  final String id;
  final Path path;

  /// Every part of the path ends with Z (a fillable area must be closed).
  final bool closed;
  Rect get bounds => path.getBounds();
}

class Design {
  Design({
    required this.viewBox,
    required this.regions,
    required this.lines,
    required this.texts,
    this.title = '',
    this.category = '',
    this.difficulty = '',
    this.lineWidth = 2.5,
  });

  final Rect viewBox;
  final List<Region> regions;
  final List<Path> lines;
  final List<DesignText> texts;
  final String title, category, difficulty;
  final double lineWidth;

  /// The topmost area at [p] (areas later in the file sit on top), or null.
  Region? regionAt(Offset p) {
    for (var i = regions.length - 1; i >= 0; i--) {
      final r = regions[i];
      if (r.bounds.contains(p) && r.path.contains(p)) return r;
    }
    return null;
  }

  /// What's wrong with the design (an empty list means it is fine to color).
  List<String> problems() => [
        if (regions.isEmpty) 'no fillable areas (closed <path>s with an id)',
        for (final r in regions)
          if (!r.closed) 'area "${r.id}" is not closed',
        for (final id in _duplicates(regions.map((r) => r.id))) 'two areas share the id "$id"',
      ];

  static Iterable<String> _duplicates(Iterable<String> ids) {
    final seen = <String>{}, dup = <String>{};
    for (final id in ids) {
      if (!seen.add(id)) dup.add(id);
    }
    return dup;
  }
}

final _tag = RegExp(r'<(/?)([a-zA-Z]+)((?:\s+[\w:-]+\s*=\s*(?:"[^"]*"|' "'[^']*'" r'))*)\s*(/?)>', multiLine: true);
final _attr = RegExp(r'([\w:-]+)\s*=\s*(?:"([^"]*)"|' "'([^']*)'" r')');

Map<String, String> _attrs(String s) => {for (final m in _attr.allMatches(s)) m.group(1)!: m.group(2) ?? m.group(3) ?? ''};

String _unescape(String s) => s.replaceAll('&lt;', '<').replaceAll('&gt;', '>').replaceAll('&quot;', '"').replaceAll('&#39;', "'").replaceAll('&amp;', '&');

/// Reads a design. Throws [FormatException] if it isn't an SVG at all.
Design parseDesign(String svg) {
  final groups = <String>[]; // the ids of the <g>s we're inside
  final regions = <Region>[];
  final lines = <Path>[];
  final texts = <DesignText>[];
  Rect? viewBox;
  var title = '', category = '', difficulty = '';
  var lineWidth = 2.5;
  var sawRegionsGroup = svg.contains(RegExp(r'''id\s*=\s*["']regions["']'''));
  var auto = 0;

  for (final m in _tag.allMatches(svg)) {
    final closing = m.group(1) == '/', name = m.group(2)!.toLowerCase(), a = _attrs(m.group(3) ?? ''), selfClosing = m.group(4) == '/';
    if (name == 'svg' && !closing) {
      final vb = (a['viewBox'] ?? a['viewbox'])?.trim().split(RegExp(r'[\s,]+')).map(double.tryParse).toList();
      if (vb != null && vb.length == 4 && vb.every((v) => v != null)) {
        viewBox = Rect.fromLTWH(vb[0]!, vb[1]!, vb[2]!, vb[3]!);
      } else {
        final w = double.tryParse((a['width'] ?? '').replaceAll('px', '')), h = double.tryParse((a['height'] ?? '').replaceAll('px', ''));
        if (w != null && h != null) viewBox = Rect.fromLTWH(0, 0, w, h);
      }
      title = _unescape(a['data-title'] ?? '');
      category = a['data-category'] ?? '';
      difficulty = a['data-difficulty'] ?? '';
    } else if (name == 'g') {
      if (closing) {
        if (groups.isNotEmpty) groups.removeLast();
      } else if (!selfClosing) {
        groups.add(a['id'] ?? '');
        if (a['id'] == 'lines') lineWidth = double.tryParse(a['stroke-width'] ?? '') ?? lineWidth;
      }
    } else if (name == 'path' && !closing) {
      final d = a['d'];
      if (d == null || d.trim().isEmpty) continue;
      final (path, closed) = parsePathData(d);
      final inLines = groups.contains('lines');
      final inRegions = groups.contains('regions');
      final isRegion = !inLines && (inRegions || (!sawRegionsGroup && a.containsKey('id')));
      if (isRegion) {
        regions.add(Region(a['id'] ?? 'area${++auto}', path, closed));
      } else {
        lines.add(path);
      }
    } else if (name == 'text' && !closing && !selfClosing) {
      final end = svg.indexOf('</text>', m.end);
      if (end < 0) continue;
      final text = _unescape(svg.substring(m.end, end).replaceAll(RegExp(r'<[^>]*>'), '').trim());
      if (text.isEmpty) continue;
      texts.add(DesignText(
        text,
        double.tryParse(a['x'] ?? '') ?? 0,
        double.tryParse(a['y'] ?? '') ?? 0,
        double.tryParse((a['font-size'] ?? '').replaceAll('px', '')) ?? 24,
        anchor: a['text-anchor'] ?? 'start',
        bold: (a['font-weight'] ?? '700') != 'normal' && (int.tryParse(a['font-weight'] ?? '700') ?? 700) >= 600,
      ));
    }
  }
  if (viewBox == null) throw const FormatException('Not an SVG with a viewBox (or width and height)');
  return Design(viewBox: viewBox, regions: regions, lines: lines, texts: texts, title: title, category: category, difficulty: difficulty, lineWidth: lineWidth);
}

final _token = RegExp(r'[MmLlHhVvCcSsQqTtAaZz]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?');

/// SVG path data → a [Path], and whether every part of it is closed (ends with Z).
(Path, bool) parsePathData(String d) {
  final t = _token.allMatches(d).map((m) => m.group(0)!).toList();
  final p = Path();
  var i = 0;
  var cmd = '';
  var x = 0.0, y = 0.0, sx = 0.0, sy = 0.0; // current point, subpath start
  var cx = 0.0, cy = 0.0; // last control point (for S and T)
  var lastCurve = '';
  var parts = 0, closedParts = 0;
  var open = false;
  bool isCmd(String s) => s.length == 1 && RegExp('[A-Za-z]').hasMatch(s);
  double n() => double.parse(t[i++]);
  bool flag() {
    // Arc flags may be written without separators ("a5 5 0 011 1"): take one digit.
    final s = t[i];
    if (s.length > 1 && (s.startsWith('0') || s.startsWith('1')) && !s.startsWith('0.') && !s.startsWith('1.')) {
      t[i] = s.substring(1);
      return s[0] == '1';
    }
    i++;
    return s == '1' || s == '1.0';
  }

  while (i < t.length) {
    if (isCmd(t[i])) {
      cmd = t[i++];
    } else if (cmd.isEmpty) {
      i++;
      continue;
    }
    final rel = cmd == cmd.toLowerCase();
    final c = cmd.toUpperCase();
    if (c != 'Z' && (i >= t.length || isCmd(t[i]))) continue;
    switch (c) {
      case 'M':
        if (open) parts++;
        x = (rel ? x : 0) + n();
        y = (rel ? y : 0) + n();
        sx = x;
        sy = y;
        p.moveTo(x, y);
        open = true;
        cmd = rel ? 'l' : 'L'; // further pairs are lines
        lastCurve = '';
      case 'L':
        x = (rel ? x : 0) + n();
        y = (rel ? y : 0) + n();
        p.lineTo(x, y);
        lastCurve = '';
      case 'H':
        x = (rel ? x : 0) + n();
        p.lineTo(x, y);
        lastCurve = '';
      case 'V':
        y = (rel ? y : 0) + n();
        p.lineTo(x, y);
        lastCurve = '';
      case 'C':
        final x1 = (rel ? x : 0) + n(), y1 = (rel ? y : 0) + n();
        final x2 = (rel ? x : 0) + n(), y2 = (rel ? y : 0) + n();
        final ex = (rel ? x : 0) + n(), ey = (rel ? y : 0) + n();
        p.cubicTo(x1, y1, x2, y2, ex, ey);
        (cx, cy, x, y, lastCurve) = (x2, y2, ex, ey, 'C');
      case 'S':
        final x1 = lastCurve == 'C' ? 2 * x - cx : x, y1 = lastCurve == 'C' ? 2 * y - cy : y;
        final x2 = (rel ? x : 0) + n(), y2 = (rel ? y : 0) + n();
        final ex = (rel ? x : 0) + n(), ey = (rel ? y : 0) + n();
        p.cubicTo(x1, y1, x2, y2, ex, ey);
        (cx, cy, x, y, lastCurve) = (x2, y2, ex, ey, 'C');
      case 'Q':
        final x1 = (rel ? x : 0) + n(), y1 = (rel ? y : 0) + n();
        final ex = (rel ? x : 0) + n(), ey = (rel ? y : 0) + n();
        p.quadraticBezierTo(x1, y1, ex, ey);
        (cx, cy, x, y, lastCurve) = (x1, y1, ex, ey, 'Q');
      case 'T':
        final x1 = lastCurve == 'Q' ? 2 * x - cx : x, y1 = lastCurve == 'Q' ? 2 * y - cy : y;
        final ex = (rel ? x : 0) + n(), ey = (rel ? y : 0) + n();
        p.quadraticBezierTo(x1, y1, ex, ey);
        (cx, cy, x, y, lastCurve) = (x1, y1, ex, ey, 'Q');
      case 'A':
        final rx = n().abs(), ry = n().abs(), rotation = n();
        final large = flag(), sweep = flag();
        final ex = (rel ? x : 0) + n(), ey = (rel ? y : 0) + n();
        if (rx == 0 || ry == 0) {
          p.lineTo(ex, ey);
        } else {
          p.arcToPoint(Offset(ex, ey), radius: Radius.elliptical(rx, ry), rotation: rotation, largeArc: large, clockwise: sweep);
        }
        x = ex;
        y = ey;
        lastCurve = '';
      case 'Z':
        p.close();
        if (open) {
          parts++;
          closedParts++;
          open = false;
        }
        x = sx;
        y = sy;
        lastCurve = '';
        cmd = '';
    }
  }
  if (open) parts++;
  return (p, parts > 0 && parts == closedParts);
}

/// How much of a design is colored, 0…1.
double coloredShare(Design d, Set<String> colored) => d.regions.isEmpty ? 0 : d.regions.where((r) => colored.contains(r.id)).length / d.regions.length;

/// The distance from [p] to the nearest corner of [r] (used to grow a fill ripple from the tap to the far corner).
double farCorner(Rect r, Offset p) => [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight].map((c) => (c - p).distance).reduce(math.max);
