/// Fresh Slash's fruit, drawn in code (the team's own simple shapes): whole fruit, the two halves after a slice, the
/// golden fruit, and each fruit's juice colour. Juice is never dark or blood-red: watermelon and strawberry splash
/// pink and coral.
///
/// Everything is drawn around (0, 0) at radius r; the caller moves and turns the canvas.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'engine.dart';

class FS {
  static const skyTop = Color(0xFFFFF4E6);
  static const skyBottom = Color(0xFFFFE3D3);
  static const ink = Color(0xFF4A2A12);
  static const soft = Color(0xFF8A6A55);
  static const peach = Color(0xFFFF9F80);
  static const sun = Color(0xFFFFD26C);
  static const trail = Color(0xFFFFFFFF);
  static const trailGlow = Color(0xFFFFC98A);
  static const gold = Color(0xFFFFCF4A);
  static const confetti = [Color(0xFFFF9F80), Color(0xFFFFD26C), Color(0xFF8FD6A8), Color(0xFF9FC8F0), Color(0xFFF7A9C4)];
}

class _Look {
  const _Look(this.skin, this.skin2, this.flesh, this.juice);
  final Color skin, skin2, flesh, juice;
}

const _looks = [
  _Look(Color(0xFF5DB36A), Color(0xFF9AD685), Color(0xFFFF8FA8), Color(0xFFFF9DB4)), // watermelon (pink juice)
  _Look(Color(0xFFFFA23A), Color(0xFFFFC56B), Color(0xFFFFC870), Color(0xFFFFB650)), // orange
  _Look(Color(0xFF9CCB54), Color(0xFFFFB347), Color(0xFFFFC94D), Color(0xFFFFC94D)), // mango
  _Look(Color(0xFFB08560), Color(0xFFCFA67E), Color(0xFF9BD45E), Color(0xFFB4E07A)), // kiwi
  _Look(Color(0xFFF4746E), Color(0xFFFF9E8E), Color(0xFFFFC2BA), Color(0xFFFFA494)), // strawberry (coral juice)
  _Look(Color(0xFFF5B841), Color(0xFFFFD873), Color(0xFFFFE89A), Color(0xFFFFE07A)), // pineapple
  _Look(Color(0xFFEC8A94), Color(0xFFF7B2B8), Color(0xFFFBF5F0), Color(0xFFF6DDE6)), // lychee
  _Look(Color(0xFFFFDA4D), Color(0xFFFFEA8C), Color(0xFFFFF4C9), Color(0xFFFFEE9E)), // banana
  _Look(Color(0xFF8FCB5A), Color(0xFFC5E58A), Color(0xFFFFF6D8), Color(0xFFE6F0A8)), // apple
  _Look(Color(0xFFAE7C55), Color(0xFFC99B74), Color(0xFFFFFDF7), Color(0xFFD7ECF4)), // coconut
  _Look(Color(0xFFF070A8), Color(0xFFFF9CC6), Color(0xFFFFFBFC), Color(0xFFF9BCD6)), // dragon fruit
  _Look(Color(0xFF9C7BD4), Color(0xFFBFA4EA), Color(0xFFDDF0B8), Color(0xFFCDB4F0)), // grapes
  _Look(Color(0xFFB9C454), Color(0xFFD7DC79), Color(0xFFFFCE4F), Color(0xFFFFD66B)), // jackfruit
];

_Look _look(int kind) => kind < 0 ? const _Look(FS.gold, Color(0xFFFFE89A), Color(0xFFFFF2B8), Color(0xFFFFE07A)) : _looks[kind];

/// The juice colour of a fruit (golden: a light gold).
Color juiceOf(int kind) => _look(kind).juice;

/// Fruit names for screen readers.
String fruitLabel(int kind, {required bool bn}) {
  if (kind < 0) return bn ? 'সোনালি ফল' : 'golden fruit';
  const en = ['watermelon', 'orange', 'mango', 'kiwi', 'strawberry', 'pineapple', 'lychee', 'banana', 'apple', 'coconut', 'dragon fruit', 'grapes', 'jackfruit'];
  const b = ['তরমুজ', 'কমলা', 'আম', 'কিউই', 'স্ট্রবেরি', 'আনারস', 'লিচু', 'কলা', 'আপেল', 'নারকেল', 'ড্রাগন ফল', 'আঙুর', 'কাঁঠাল'];
  return (bn ? b : en)[kind];
}

Paint _fill(Color c) => Paint()..color = c;
Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round;

/// The outline of each fruit (used to clip halves and for the shine).
Path _shape(int kind, double r) {
  Rect oval(double w, double h) => Rect.fromCenter(center: Offset.zero, width: 2 * r * w, height: 2 * r * h);
  switch (kind) {
    case 0: // watermelon: a wide oval
      return Path()..addOval(oval(1.0, 0.82));
    case 2: // mango: a leaning oval
      return (Path()..addOval(oval(0.78, 1.0))).transform(Matrix4.rotationZ(0.45).storage);
    case 3: // kiwi
      return Path()..addOval(oval(1.0, 0.82));
    case 4: // strawberry: a soft heart-cone, point down
      return Path()
        ..moveTo(0, r)
        ..cubicTo(-r * 0.55, r * 0.7, -r * 1.0, r * 0.05, -r * 0.88, -r * 0.45)
        ..cubicTo(-r * 0.75, -r * 0.92, r * 0.75, -r * 0.92, r * 0.88, -r * 0.45)
        ..cubicTo(r * 1.0, r * 0.05, r * 0.55, r * 0.7, 0, r)
        ..close();
    case 5: // pineapple body (the crown is drawn on top)
      return Path()..addOval(Rect.fromCenter(center: Offset(0, r * 0.15), width: r * 1.45, height: r * 1.7));
    case 7: // banana: a crescent
      return Path()
        ..moveTo(-r, -r * 0.35)
        ..quadraticBezierTo(-r * 0.1, r * 1.05, r, -r * 0.5)
        ..quadraticBezierTo(r * 0.95, -r * 0.2, r * 0.8, -r * 0.05)
        ..quadraticBezierTo(-r * 0.05, r * 0.55, -r * 0.85, -r * 0.55)
        ..close();
    case 8: // apple: two soft lobes
      return Path()
        ..moveTo(0, -r * 0.62)
        ..cubicTo(r * 0.55, -r * 1.05, r * 1.15, -r * 0.45, r * 0.9, r * 0.3)
        ..cubicTo(r * 0.7, r * 0.95, r * 0.25, r * 1.0, 0, r * 0.85)
        ..cubicTo(-r * 0.25, r * 1.0, -r * 0.7, r * 0.95, -r * 0.9, r * 0.3)
        ..cubicTo(-r * 1.15, -r * 0.45, -r * 0.55, -r * 1.05, 0, -r * 0.62)
        ..close();
    case 10: // dragon fruit: an upright oval
      return Path()..addOval(oval(0.82, 1.0));
    case 11: // grapes: a bunch
      final p = Path();
      for (final o in _grapeSpots) {
        p.addOval(Rect.fromCircle(center: Offset(o.dx * r, o.dy * r), radius: r * 0.34));
      }
      return p;
    case 12: // jackfruit: a big lumpy oval
      return Path()..addOval(oval(0.85, 1.0));
    default:
      return Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r));
  }
}

const _grapeSpots = [
  Offset(-0.5, -0.45), Offset(0.0, -0.5), Offset(0.5, -0.45),
  Offset(-0.27, -0.02), Offset(0.27, -0.02), Offset(-0.58, 0.05), Offset(0.58, 0.05),
  Offset(0.0, 0.4), Offset(-0.32, 0.45), Offset(0.32, 0.45), Offset(0.0, 0.8),
];

/// A whole fruit. [hp] is a golden fruit's hits left (cracks show as it weakens).
void paintFruit(Canvas c, int kind, double r, {int hp = goldenHits}) {
  final l = _look(kind);
  final body = _shape(kind, r);
  // A soft shadow below, so fruit reads on any background.
  c.drawPath(body.shift(Offset(0, r * 0.08)), _fill(const Color(0x22000000)));
  c.drawPath(body, _fill(l.skin));
  c.save();
  c.clipPath(body);
  _skinDetail(c, kind, r, l, hp);
  // A highlight, top left.
  c.drawOval(Rect.fromCenter(center: Offset(-r * 0.35, -r * 0.4), width: r * 0.55, height: r * 0.35), _fill(const Color(0x55FFFFFF)));
  c.restore();
  _topDetail(c, kind, r);
}

void _skinDetail(Canvas c, int kind, double r, _Look l, int hp) {
  switch (kind) {
    case 0: // stripes
      for (var i = -3; i <= 3; i++) {
        final x = i * r * 0.3;
        c.drawPath(Path()
          ..moveTo(x, -r)
          ..quadraticBezierTo(x * 1.3, 0, x, r), _line(const Color(0xFF3E9450), r * 0.1));
      }
    case 1: // dimples
      for (var i = 0; i < 14; i++) {
        final a = i * 2.4, d = r * (0.25 + (i % 4) * 0.18);
        c.drawCircle(Offset(math.cos(a) * d, math.sin(a) * d), r * 0.035, _fill(const Color(0x33B86A10)));
      }
    case 2: // a warm blush on the mango
      c.drawCircle(Offset(r * 0.35, -r * 0.35), r * 0.75, _fill(l.skin2.withValues(alpha: 0.85)));
      c.drawCircle(Offset(r * 0.45, -r * 0.5), r * 0.35, _fill(const Color(0x88FF8A5C)));
    case 3: // fuzz
      for (var i = 0; i < 18; i++) {
        final a = i * 2.1, d = r * (0.2 + (i % 5) * 0.16);
        c.drawCircle(Offset(math.cos(a) * d, math.sin(a) * d * 0.8), r * 0.04, _fill(const Color(0x338A5A30)));
      }
    case 4: // seeds
      for (var i = 0; i < 12; i++) {
        final row = i ~/ 4, col = i % 4;
        c.drawOval(Rect.fromCenter(center: Offset((col - 1.5) * r * 0.38 + (row.isOdd ? r * 0.19 : 0), -r * 0.35 + row * r * 0.4), width: r * 0.07, height: r * 0.11), _fill(const Color(0xFFFFE27A)));
      }
    case 5: // criss-cross
      for (var i = -4; i <= 4; i++) {
        c.drawLine(Offset(i * r * 0.3 - r, -r), Offset(i * r * 0.3 + r, r * 1.2), _line(const Color(0x55B9781A), r * 0.05));
        c.drawLine(Offset(i * r * 0.3 + r, -r), Offset(i * r * 0.3 - r, r * 1.2), _line(const Color(0x55B9781A), r * 0.05));
      }
    case 6: // bumpy skin
      for (var i = 0; i < 20; i++) {
        final a = i * 2.4, d = r * (0.15 + (i % 5) * 0.18);
        c.drawCircle(Offset(math.cos(a) * d, math.sin(a) * d), r * 0.08, _fill(l.skin2));
      }
    case 7: // banana: a lighter ridge and brown tips
      c.drawPath(Path()
        ..moveTo(-r * 0.85, -r * 0.4)
        ..quadraticBezierTo(-r * 0.05, r * 0.75, r * 0.9, -r * 0.35), _line(l.skin2, r * 0.12));
      c.drawCircle(Offset(-r * 0.93, -r * 0.45), r * 0.1, _fill(const Color(0xFF9A7448)));
      c.drawCircle(Offset(r * 0.95, -r * 0.42), r * 0.08, _fill(const Color(0xFF9A7448)));
    case 8: // apple: a soft blush
      c.drawCircle(Offset(r * 0.4, r * 0.1), r * 0.5, _fill(const Color(0x55FFB27A)));
    case 9: // coconut: hairy lines and three eyes
      for (var i = 0; i < 10; i++) {
        final a = i * 0.63;
        c.drawLine(Offset(math.cos(a) * r * 0.4, math.sin(a) * r * 0.4), Offset(math.cos(a) * r, math.sin(a) * r), _line(const Color(0x338A5A30), r * 0.05));
      }
      for (final o in const [Offset(-0.22, -0.3), Offset(0.22, -0.3), Offset(0, -0.05)]) {
        c.drawCircle(Offset(o.dx * r, o.dy * r), r * 0.09, _fill(const Color(0xFF7D5538)));
      }
    case 10: // dragon fruit: green-tipped scales
      for (var i = 0; i < 6; i++) {
        final y = -r * 0.7 + i * r * 0.3;
        final x = (i.isOdd ? -1 : 1) * r * 0.35;
        c.drawPath(Path()
          ..moveTo(x - r * 0.25, y + r * 0.15)
          ..quadraticBezierTo(x, y - r * 0.05, x + r * 0.25 * (i.isOdd ? -1 : 1) + r * 0.25, y - r * 0.2), _line(const Color(0xFF8BCB6A), r * 0.1));
      }
    case 11: // each grape gets its own shine
      for (final o in _grapeSpots) {
        c.drawCircle(Offset(o.dx * r - r * 0.1, o.dy * r - r * 0.1), r * 0.08, _fill(const Color(0x66FFFFFF)));
      }
    case 12: // bumps
      for (var i = 0; i < 40; i++) {
        final a = i * 2.4, d = r * (0.1 + (i % 8) * 0.12);
        c.drawCircle(Offset(math.cos(a) * d * 0.85, math.sin(a) * d), r * 0.05, _fill(const Color(0x558A9A2A)));
      }
    case -1: // golden: a star and, as it weakens, cracks of light
      c.drawCircle(Offset.zero, r, Paint()..shader = const RadialGradient(colors: [Color(0xFFFFF0B0), FS.gold, Color(0xFFF0B030)], stops: [0, 0.6, 1]).createShader(Rect.fromCircle(center: Offset.zero, radius: r)));
      c.drawPath(_star(r * 0.45), _fill(const Color(0xFFFFF6D0)));
      final cracks = goldenHits - hp;
      for (var i = 0; i < cracks; i++) {
        final a = i * 1.3 + 0.4;
        c.drawPath(Path()
          ..moveTo(math.cos(a) * r * 0.5, math.sin(a) * r * 0.5)
          ..lineTo(math.cos(a + 0.15) * r * 0.75, math.sin(a + 0.15) * r * 0.75)
          ..lineTo(math.cos(a - 0.05) * r, math.sin(a - 0.05) * r), _line(Colors.white, r * 0.06));
      }
  }
}

Path _star(double r) {
  final p = Path();
  for (var i = 0; i < 10; i++) {
    final a = -math.pi / 2 + i * math.pi / 5;
    final d = i.isEven ? r : r * 0.45;
    i == 0 ? p.moveTo(math.cos(a) * d, math.sin(a) * d) : p.lineTo(math.cos(a) * d, math.sin(a) * d);
  }
  return p..close();
}

/// Leaves, stems and crowns, drawn outside the clip.
void _topDetail(Canvas c, int kind, double r) {
  const leaf = Color(0xFF6DBF6A);
  const stem = Color(0xFF8A6440);
  Path leafPath(Offset at, double len, double angle) {
    final dx = math.cos(angle) * len, dy = math.sin(angle) * len;
    final nx = -dy * 0.35, ny = dx * 0.35;
    return Path()
      ..moveTo(at.dx, at.dy)
      ..quadraticBezierTo(at.dx + dx / 2 + nx, at.dy + dy / 2 + ny, at.dx + dx, at.dy + dy)
      ..quadraticBezierTo(at.dx + dx / 2 - nx, at.dy + dy / 2 - ny, at.dx, at.dy)
      ..close();
  }

  switch (kind) {
    case 1:
      c.drawPath(leafPath(Offset(0, -r * 0.95), r * 0.45, -0.6), _fill(leaf));
    case 2:
      c.drawLine(Offset(-r * 0.4, -r * 0.82), Offset(-r * 0.5, -r * 1.02), _line(stem, r * 0.08));
      c.drawPath(leafPath(Offset(-r * 0.5, -r * 1.0), r * 0.5, -2.6), _fill(leaf));
    case 4:
      for (final a in const [-2.2, -1.57, -0.9]) {
        c.drawPath(leafPath(Offset(0, -r * 0.7), r * 0.45, a), _fill(leaf));
      }
    case 5:
      for (final a in const [-2.3, -1.9, -1.57, -1.25, -0.85]) {
        c.drawPath(leafPath(Offset(0, -r * 0.65), r * 0.7, a), _fill(const Color(0xFF5FB36A)));
      }
    case 8:
      c.drawLine(Offset(0, -r * 0.6), Offset(r * 0.08, -r * 0.95), _line(stem, r * 0.08));
      c.drawPath(leafPath(Offset(r * 0.06, -r * 0.85), r * 0.45, -0.4), _fill(leaf));
    case 10:
      c.drawPath(leafPath(Offset(0, -r * 0.95), r * 0.35, -1.57), _fill(const Color(0xFF8BCB6A)));
    case 11:
      c.drawLine(Offset(0, -r * 0.75), Offset(r * 0.05, -r * 1.05), _line(stem, r * 0.08));
      c.drawPath(leafPath(Offset(r * 0.05, -r * 0.95), r * 0.45, -0.3), _fill(leaf));
    case 12:
      c.drawLine(Offset(0, -r * 0.95), Offset(0, -r * 1.12), _line(stem, r * 0.1));
  }
}

/// One half of a sliced fruit, in a frame where the cut runs along the x axis: [top] is the half above it. The cut
/// face shows the flesh.
void paintHalf(Canvas c, int kind, double r, {required bool top}) {
  final l = _look(kind);
  final body = _shape(kind, r);
  c.save();
  c.clipRect(top ? Rect.fromLTRB(-r * 2, -r * 2, r * 2, 0) : Rect.fromLTRB(-r * 2, 0, r * 2, r * 2));
  c.drawPath(body, _fill(l.skin));
  c.save();
  c.clipPath(body);
  _skinDetail(c, kind, r, l, 0);
  // The cut face: a band of flesh along the cut, with the fruit's own inside.
  final face = Rect.fromCenter(center: Offset.zero, width: r * 2.2, height: r * 0.5);
  c.drawOval(face, _fill(l.flesh));
  _fleshDetail(c, kind, r, face);
  c.restore();
  c.restore();
}

void _fleshDetail(Canvas c, int kind, double r, Rect face) {
  switch (kind) {
    case 0: // rind and seeds
      c.drawOval(face, _line(const Color(0xFFDDF2C8), r * 0.06));
      for (var i = -2; i <= 2; i++) {
        c.drawOval(Rect.fromCenter(center: Offset(i * r * 0.28, (i.isEven ? -1 : 1) * r * 0.06), width: r * 0.06, height: r * 0.1), _fill(const Color(0xFF6A5040)));
      }
    case 1: // segments
      for (var i = -3; i <= 3; i++) {
        c.drawLine(Offset.zero, Offset(i * r * 0.3, i.isEven ? -r * 0.2 : r * 0.2), _line(const Color(0x66FFFFFF), r * 0.03));
      }
    case 2: // the stone
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 0.9, height: r * 0.22), _fill(const Color(0xFFF5E2A8)));
    case 3: // white centre, seeds around it
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 0.6, height: r * 0.18), _fill(const Color(0xFFF4FBE6)));
      for (var i = 0; i < 10; i++) {
        final a = i * math.pi / 5;
        c.drawCircle(Offset(math.cos(a) * r * 0.45, math.sin(a) * r * 0.13), r * 0.025, _fill(const Color(0xFF4F4030)));
      }
    case 6: // the stone
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 0.5, height: r * 0.2), _fill(const Color(0xFFA6764E)));
    case 8: // seeds
      for (final x in const [-0.12, 0.12]) {
        c.drawOval(Rect.fromCenter(center: Offset(x * r, 0), width: r * 0.08, height: r * 0.12), _fill(const Color(0xFF8A6440)));
      }
    case 9: // white ring, coconut water inside
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 1.5, height: r * 0.3), _fill(const Color(0xFFE1F0F6)));
    case 10: // tiny black seeds
      for (var i = 0; i < 14; i++) {
        c.drawCircle(Offset((i - 6.5) * r * 0.13, (i.isEven ? -1 : 1) * r * 0.07), r * 0.022, _fill(const Color(0xFF3A3036)));
      }
    case 12: // pods
      for (var i = -2; i <= 2; i++) {
        c.drawOval(Rect.fromCenter(center: Offset(i * r * 0.36, 0), width: r * 0.3, height: r * 0.34), _fill(const Color(0xFFFFE07A)));
      }
    case -1:
      c.drawPath(_star(r * 0.2), _fill(Colors.white));
  }
}

/// Each fruit drawn once into an image, then reused every frame (drawing a fruit from its shapes, clips and dots
/// every frame is far too slow on slower phones and in browsers without a graphics card). One image per fruit,
/// size, and whole / top half / bottom half (and a golden fruit's cracks). Sizes are rounded to 2 px.
class FruitSprites {
  FruitSprites(this.dpr);

  /// Device pixels per logical pixel, so the images stay sharp.
  final double dpr;
  final Map<String, ui.Image> _images = {};

  /// How far the art reaches beyond the radius (leaves, crowns, stems, the shadow).
  static const reach = 1.45;

  /// Draw [kind] centred at (0, 0) with radius [r]. [half]: null whole, true top half, false bottom half.
  void draw(Canvas c, int kind, double r, {bool? half, int hp = goldenHits}) {
    final rr = math.max(2.0, (r / 2).round() * 2.0);
    final key = '$kind:$rr:${half == null ? 'w' : half ? 't' : 'b'}:${kind < 0 ? hp : 0}';
    final img = _images[key] ??= _render(kind, rr, half, hp);
    final ext = rr * reach;
    final s = r / rr;
    c.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromCenter(center: Offset.zero, width: 2 * ext * s, height: 2 * ext * s),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  ui.Image _render(int kind, double r, bool? half, int hp) {
    final ext = r * reach;
    final px = (2 * ext * dpr).ceil();
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    c.scale(px / (2 * ext));
    c.translate(ext, ext);
    if (half == null) {
      paintFruit(c, kind, r, hp: hp);
    } else {
      paintHalf(c, kind, r, top: half);
    }
    final picture = rec.endRecording();
    final img = picture.toImageSync(px, px);
    picture.dispose();
    return img;
  }

  void dispose() {
    for (final i in _images.values) {
      i.dispose();
    }
    _images.clear();
  }
}
