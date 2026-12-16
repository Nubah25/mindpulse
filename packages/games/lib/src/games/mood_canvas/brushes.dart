// How each brush puts paint down. Everything is drawn from the stroke's points
// and its seed, so a stroke looks the same every time it is replayed (undo,
// reopening a saved picture, the brush previews).

import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show HSLColor;

import 'document.dart';

/// Names and short descriptions, for the brush picker and screen readers.
const brushNames = <BrushKind, (String, String)>{
  BrushKind.pencil: ('Pencil', 'পেনসিল'),
  BrushKind.ink: ('Ink pen', 'কালির কলম'),
  BrushKind.marker: ('Marker', 'মার্কার'),
  BrushKind.airbrush: ('Soft airbrush', 'নরম এয়ারব্রাশ'),
  BrushKind.watercolor: ('Watercolor', 'জলরং'),
  BrushKind.crayon: ('Crayon', 'ক্রেয়ন'),
  BrushKind.calligraphy: ('Calligraphy', 'ক্যালিগ্রাফি'),
  BrushKind.neon: ('Glow', 'আলো'),
  BrushKind.sparkle: ('Sparkle', 'ঝিকিমিকি'),
  BrushKind.eraser: ('Eraser', 'ইরেজার'),
};

/// The brushes in the picker, in order (the eraser has its own button).
const paintBrushes = [
  BrushKind.pencil, BrushKind.ink, BrushKind.marker, BrushKind.airbrush, BrushKind.watercolor, //
  BrushKind.crayon, BrushKind.calligraphy, BrushKind.neon, BrushKind.sparkle,
];

/// Draws [s] on [canvas] (in document units). [center] is the symmetry centre.
/// An eraser stroke clears (use it inside a saveLayer over the paint only).
void paintStroke(Canvas canvas, Stroke s, {Offset center = Offset.zero}) {
  if (s.points.isEmpty) return;
  final copies = symmetryCopies(s.symmetry);
  for (var k = 0; k < copies; k++) {
    canvas.save();
    if (k > 0) {
      canvas.translate(center.dx, center.dy);
      if (s.symmetry == Symmetry.mirror) {
        canvas.scale(-1, 1);
      } else {
        canvas.rotate(2 * pi * k / copies);
      }
      canvas.translate(-center.dx, -center.dy);
    }
    _paintOne(canvas, s);
    canvas.restore();
  }
}

void _paintOne(Canvas canvas, Stroke s) {
  final color = Color(s.color);
  final pts = s.points;
  final w = s.size;
  final o = s.opacity.clamp(0.05, 1.0);

  Paint line(double width, double alpha, {StrokeCap cap = StrokeCap.round, double blur = 0}) => Paint()
    ..color = color.withValues(alpha: color.a * alpha)
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(0.5, width)
    ..strokeCap = cap
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true
    ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null;

  switch (s.brush) {
    case BrushKind.eraser:
      final p = Paint()
        ..blendMode = BlendMode.clear
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      _drawPathOrDot(canvas, pts, p, w);

    case BrushKind.pencil:
      // A thin graphite line with a faint, grainy second pass.
      _drawPathOrDot(canvas, pts, line(w * 0.6 * _avgP(pts), o * 0.85), w * 0.6);
      final r = Random(s.seed);
      final grain = Paint()..color = color.withValues(alpha: color.a * o * 0.35);
      for (final (pos, p) in walk(pts, max(1.0, w * 0.35))) {
        final d = w * 0.35 * p;
        canvas.drawCircle(pos + Offset((r.nextDouble() - .5) * d, (r.nextDouble() - .5) * d), max(0.4, w * 0.12), grain);
      }

    case BrushKind.ink:
      // Smooth, solid, gets thinner and thicker with pressure.
      _variableWidth(canvas, pts, w, Paint()..color = color.withValues(alpha: color.a * o)..isAntiAlias = true);

    case BrushKind.marker:
      // Flat and see-through; one path, so it doesn't darken where it crosses itself.
      _drawPathOrDot(canvas, pts, line(w, o * 0.6, cap: StrokeCap.square), w);

    case BrushKind.airbrush:
      _drawPathOrDot(canvas, pts, line(w * 0.8, o * 0.45, blur: w * 0.4), w);

    case BrushKind.watercolor:
      // Soft wash in a few loose passes, with a slightly darker rim.
      final r = Random(s.seed);
      for (var i = 0; i < 3; i++) {
        final jitter = Offset((r.nextDouble() - .5) * w * .25, (r.nextDouble() - .5) * w * .25);
        canvas.save();
        canvas.translate(jitter.dx, jitter.dy);
        _drawPathOrDot(canvas, pts, line(w * (0.8 + 0.15 * i), o * 0.16, blur: w * 0.12), w);
        canvas.restore();
      }
      _drawPathOrDot(canvas, pts, line(w * 0.95, o * 0.12, blur: w * 0.03)..strokeWidth = w, w);

    case BrushKind.crayon:
      // Waxy and broken: many small marks that leave paper showing through.
      final r = Random(s.seed);
      final p = Paint()..color = color.withValues(alpha: color.a * o * 0.55);
      for (final (pos, pr) in walk(pts, max(0.8, w * 0.18))) {
        final half = w * 0.5 * (0.6 + 0.4 * pr);
        for (var i = 0; i < 5; i++) {
          final a = r.nextDouble() * 2 * pi, d = sqrt(r.nextDouble()) * half;
          final c = pos + Offset(cos(a) * d, sin(a) * d);
          canvas.drawRect(Rect.fromCenter(center: c, width: max(0.6, w * 0.14), height: max(0.6, w * 0.08)), p);
        }
      }

    case BrushKind.calligraphy:
      // A flat nib held at 45°: thick one way, hairline the other.
      final nib = Offset(cos(-pi / 4), sin(-pi / 4)) * (w * 0.5);
      final p = Paint()..color = color.withValues(alpha: color.a * o)..isAntiAlias = true;
      if (pts.length == 1) {
        canvas.drawLine(pts.first.offset - nib, pts.first.offset + nib, Paint()..color = p.color..strokeWidth = max(1, w * 0.12));
      }
      // One path (separate pieces would show faint seams where their soft
      // edges meet), every piece turned the same way so none cancel out.
      final path = Path();
      for (var i = 1; i < pts.length; i++) {
        final a = pts[i - 1], b = pts[i];
        final na = nib * (0.5 + 0.5 * a.p), nb = nib * (0.5 + 0.5 * b.p);
        var quad = [a.offset - na, a.offset + na, b.offset + nb, b.offset - nb];
        var area = 0.0;
        for (var k = 0; k < 4; k++) {
          final u = quad[k], v = quad[(k + 1) % 4];
          area += u.dx * v.dy - v.dx * u.dy;
        }
        if (area < 0) quad = quad.reversed.toList();
        path.addPolygon(quad, true);
      }
      canvas.drawPath(path, p);

    case BrushKind.neon:
      // A soft glow of the colour around a bright core.
      _drawPathOrDot(canvas, pts, line(w * 1.4, o * 0.5, blur: w * 0.6), w);
      _drawPathOrDot(canvas, pts, line(w * 0.6, o * 0.9, blur: w * 0.08), w);
      _drawPathOrDot(canvas, pts, Paint()
        ..color = Color.lerp(color, const Color(0xFFFFFFFF), 0.75)!.withValues(alpha: o)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(0.6, w * 0.22)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round, w);

    case BrushKind.sparkle:
      // Little stars and dots in shades of the colour, spaced along the line.
      final r = Random(s.seed);
      final hsl = HSLColor.fromColor(color);
      for (final (pos, pr) in walk(pts, max(2.0, w * 0.9))) {
        final shade = hsl.withLightness((hsl.lightness + (r.nextDouble() - .4) * .35).clamp(.15, .92)).withHue((hsl.hue + (r.nextDouble() - .5) * 40) % 360).toColor();
        final p = Paint()..color = shade.withValues(alpha: o * (0.7 + 0.3 * r.nextDouble()));
        final at = pos + Offset((r.nextDouble() - .5) * w * .8, (r.nextDouble() - .5) * w * .8);
        final size = w * (0.25 + 0.35 * r.nextDouble()) * (0.6 + 0.4 * pr);
        if (r.nextDouble() < 0.55) {
          canvas.drawPath(_star(at, size, r.nextDouble() * pi), p);
        } else {
          canvas.drawCircle(at, size * 0.35, p);
        }
      }
  }
}

/// A smooth path through the points (midpoint quadratic curves).
Path smoothPath(List<StrokePoint> pts) {
  final path = Path()..moveTo(pts.first.x, pts.first.y);
  if (pts.length == 2) return path..lineTo(pts[1].x, pts[1].y);
  for (var i = 1; i < pts.length - 1; i++) {
    final m = Offset((pts[i].x + pts[i + 1].x) / 2, (pts[i].y + pts[i + 1].y) / 2);
    path.quadraticBezierTo(pts[i].x, pts[i].y, m.dx, m.dy);
  }
  return path..lineTo(pts.last.x, pts.last.y);
}

void _drawPathOrDot(Canvas canvas, List<StrokePoint> pts, Paint paint, double size) {
  if (pts.length == 1) {
    // A tap leaves a dot.
    final dot = Paint()
      ..color = paint.color
      ..blendMode = paint.blendMode
      ..maskFilter = paint.maskFilter;
    canvas.drawCircle(pts.first.offset, max(0.5, paint.strokeWidth / 2), dot);
    return;
  }
  canvas.drawPath(smoothPath(pts), paint);
}

/// A filled outline whose width follows pressure (the ink pen).
void _variableWidth(Canvas canvas, List<StrokePoint> pts, double w, Paint fill) {
  if (pts.length == 1) {
    canvas.drawCircle(pts.first.offset, max(0.5, w * 0.5 * pts.first.p), fill);
    return;
  }
  // Round joins come from a circle at every point plus a quad between them.
  final path = Path();
  for (var i = 0; i < pts.length; i++) {
    final r = max(0.4, w * 0.5 * (0.35 + 0.65 * pts[i].p));
    path.addOval(Rect.fromCircle(center: pts[i].offset, radius: r));
    if (i == 0) continue;
    final a = pts[i - 1].offset, b = pts[i].offset;
    final d = b - a;
    if (d.distance == 0) continue;
    final n = Offset(-d.dy, d.dx) / d.distance;
    final ra = max(0.4, w * 0.5 * (0.35 + 0.65 * pts[i - 1].p));
    // Same (clockwise) winding as the circles: with the opposite one the
    // non-zero fill would cancel where they overlap and leave holes.
    path.addPolygon([a - n * ra, b - n * r, b + n * r, a + n * ra], true);
  }
  canvas.drawPath(path, fill);
}

double _avgP(List<StrokePoint> pts) => pts.fold(0.0, (s, p) => s + p.p) / pts.length * 0.5 + 0.5;

/// Positions every [spacing] units along the stroke, with the pressure there.
Iterable<(Offset, double)> walk(List<StrokePoint> pts, double spacing) sync* {
  if (pts.isEmpty) return;
  yield (pts.first.offset, pts.first.p);
  var carry = 0.0;
  for (var i = 1; i < pts.length; i++) {
    final a = pts[i - 1], b = pts[i];
    final seg = (b.offset - a.offset).distance;
    var t = spacing - carry;
    while (t <= seg) {
      final f = t / seg;
      yield (Offset.lerp(a.offset, b.offset, f)!, a.p + (b.p - a.p) * f);
      t += spacing;
    }
    carry = seg - (t - spacing);
  }
}

Path _star(Offset c, double r, double turn) {
  final p = Path();
  for (var i = 0; i < 8; i++) {
    final rr = i.isEven ? r : r * 0.38;
    final a = turn + i * pi / 4;
    final q = c + Offset(cos(a), sin(a)) * rr;
    i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
  }
  return p..close();
}

/// A wavy sample line for brush previews, in a [w]×[h] box.
List<StrokePoint> previewPoints(double w, double h) => [
      for (var i = 0; i <= 24; i++)
        StrokePoint(w * (0.1 + 0.8 * i / 24), h / 2 + sin(i / 24 * 2 * pi) * h * 0.22, 0.4 + 0.6 * sin(i / 24 * pi)),
    ];
