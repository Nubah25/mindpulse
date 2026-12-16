/// Candy Bloom's flowers, drawn in code (the team's own simple shapes). Every flower has its own shape as well as
/// its colour — heart, star, leaf, circle, diamond, swirl — so the board never relies on colour alone.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'engine.dart';

class CB {
  static const background = Color(0xFFFBF3F7);
  static const tile = Color(0xFFFFFCFD);
  static const tileLine = Color(0xFFF0DCE6);
  static const dew = Color(0xFFD6ECF7);
  static const dewInk = Color(0xFF3F7FA6);
  static const ink = Color(0xFF3B2747);
  static const pink = Color(0xFFF7A9C4);
  static const lavender = Color(0xFFB7A2EA);
  static const soft = Color(0xFF7A6585);

  static const flowers = [
    Color(0xFFE5607F), // rose — heart
    Color(0xFFE9B63A), // lemon — star
    Color(0xFF4FAF7C), // mint — leaf
    Color(0xFF8A63C9), // berry — circle
    Color(0xFF3F96D6), // sky — diamond
    Color(0xFFEF8A5A), // peach — swirl
  ];
  static const pod = Color(0xFFA47148);
}

/// Names for screen readers and goal chips.
String flowerName(int type, {required bool bn}) {
  if (type == podType) return bn ? 'বীজের খোসা' : 'seed pod';
  if (type == rainbowType) return bn ? 'রংধনু বীজ' : 'Rainbow Seed';
  const en = ['rose heart', 'lemon star', 'mint leaf', 'berry circle', 'sky diamond', 'peach swirl'];
  const b = ['গোলাপি হৃদয়', 'লেবু তারা', 'পুদিনা পাতা', 'বেরি বৃত্ত', 'আকাশি হীরা', 'পীচ ঘূর্ণি'];
  return (bn ? b : en)[type.clamp(0, 5)];
}

String specialName(Special s, {required bool bn}) => switch (s) {
      Special.breezeRow => bn ? ', সারি-হাওয়া' : ', row breeze',
      Special.breezeCol => bn ? ', কলাম-হাওয়া' : ', column breeze',
      Special.blossom => bn ? ', পূর্ণ ফুল' : ', full blossom',
      _ => '',
    };

class PieceView extends StatelessWidget {
  const PieceView(this.type, {super.key, this.special = Special.none, this.size = 40});
  final int type;
  final Special special;
  final double size;

  @override
  // Its own layer: a flower is drawn once, then only moved (not redrawn) as it swaps and falls.
  Widget build(BuildContext context) => RepaintBoundary(child: CustomPaint(size: Size.square(size), painter: PiecePainter(type, special)));
}

class PiecePainter extends CustomPainter {
  PiecePainter(this.type, this.special);
  final int type;
  final Special special;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.save();
    canvas.translate(s * 0.1, s * 0.1);
    final u = s * 0.8; // the shape fits in u × u
    if (type == podType) {
      _pod(canvas, u);
    } else if (type == rainbowType || special == Special.rainbow) {
      _rainbow(canvas, u);
    } else {
      final color = CB.flowers[type.clamp(0, 5)];
      final path = shape(type, u);
      if (special == Special.blossom) {
        canvas.drawCircle(Offset(u / 2, u / 2), u * 0.58, Paint()..color = color.withValues(alpha: 0.22));
      }
      canvas.drawPath(path.shift(Offset(0, u * 0.04)), Paint()..color = Colors.black.withValues(alpha: 0.08));
      canvas.drawPath(path, Paint()..color = color);
      // A soft shine, top left.
      canvas.drawCircle(Offset(u * 0.36, u * 0.32), u * 0.08, Paint()..color = Colors.white.withValues(alpha: 0.55));
      if (type == 5) {
        // The swirl's spiral.
        final spiral = Path();
        for (var i = 0; i <= 40; i++) {
          final t = i / 40 * 3 * math.pi;
          final r = u * 0.05 + u * 0.27 * t / (3 * math.pi);
          final p = Offset(u / 2 + r * math.cos(t), u / 2 + r * math.sin(t));
          i == 0 ? spiral.moveTo(p.dx, p.dy) : spiral.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(spiral, Paint()
          ..color = Colors.white.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.06
          ..strokeCap = StrokeCap.round);
      }
      final line = Paint()
        ..color = Colors.white
        ..strokeWidth = u * 0.07
        ..strokeCap = StrokeCap.round;
      if (special == Special.breezeRow) {
        for (final y in [0.36, 0.5, 0.64]) {
          canvas.drawLine(Offset(u * 0.22, u * y), Offset(u * 0.78, u * y), line);
        }
      } else if (special == Special.breezeCol) {
        for (final x in [0.36, 0.5, 0.64]) {
          canvas.drawLine(Offset(u * x, u * 0.22), Offset(u * x, u * 0.78), line);
        }
      } else if (special == Special.blossom) {
        canvas.drawCircle(Offset(u / 2, u / 2), u * 0.17, Paint()..color = Colors.white);
        canvas.drawCircle(Offset(u / 2, u / 2), u * 0.09, Paint()..color = color);
      }
    }
    canvas.restore();
  }

  /// The flower's outline in a u × u square.
  static Path shape(int type, double u) {
    switch (type) {
      case 0: // heart
        return Path()
          ..moveTo(u / 2, u * 0.9)
          ..cubicTo(u * -0.15, u * 0.45, u * 0.12, u * -0.05, u / 2, u * 0.25)
          ..cubicTo(u * 0.88, u * -0.05, u * 1.15, u * 0.45, u / 2, u * 0.9)
          ..close();
      case 1: // star
        final p = Path();
        for (var i = 0; i < 10; i++) {
          final r = i.isEven ? u * 0.5 : u * 0.23;
          final a = -math.pi / 2 + i * math.pi / 5;
          final o = Offset(u / 2 + r * math.cos(a), u * 0.54 + r * math.sin(a));
          i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
        }
        return p..close();
      case 2: // leaf
        return Path()
          ..moveTo(u * 0.1, u * 0.9)
          ..quadraticBezierTo(u * 0.05, u * 0.1, u * 0.9, u * 0.1)
          ..quadraticBezierTo(u * 0.95, u * 0.9, u * 0.1, u * 0.9)
          ..close();
      case 3: // circle
        return Path()..addOval(Rect.fromLTWH(u * 0.06, u * 0.06, u * 0.88, u * 0.88));
      case 4: // diamond
        return Path()
          ..moveTo(u / 2, 0)
          ..lineTo(u * 0.95, u / 2)
          ..lineTo(u / 2, u)
          ..lineTo(u * 0.05, u / 2)
          ..close();
      default: // swirl: a rounded square that carries the spiral
        return Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(u * 0.06, u * 0.06, u * 0.88, u * 0.88), Radius.circular(u * 0.3)));
    }
  }

  void _pod(Canvas canvas, double u) {
    final body = Path()..addOval(Rect.fromLTWH(u * 0.2, u * 0.25, u * 0.6, u * 0.7));
    canvas.drawPath(body, Paint()..color = CB.pod);
    canvas.drawLine(Offset(u / 2, u * 0.32), Offset(u / 2, u * 0.88), Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..strokeWidth = u * 0.05);
    // A little sprout on top.
    final leaf = Path()
      ..moveTo(u / 2, u * 0.27)
      ..quadraticBezierTo(u * 0.55, u * 0.02, u * 0.8, u * 0.08)
      ..quadraticBezierTo(u * 0.7, u * 0.3, u / 2, u * 0.27);
    canvas.drawPath(leaf, Paint()..color = CB.flowers[2]);
  }

  void _rainbow(Canvas canvas, double u) {
    final c = Offset(u / 2, u / 2);
    canvas.drawCircle(c, u * 0.48, Paint()..color = Colors.white);
    canvas.drawCircle(c, u * 0.48, Paint()
      ..color = CB.lavender
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 0.05);
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3 - math.pi / 2;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * u * 0.27, u * 0.12, Paint()..color = CB.flowers[i]);
    }
    canvas.drawCircle(c, u * 0.1, Paint()..color = CB.pink);
  }

  @override
  bool shouldRepaint(PiecePainter old) => old.type != type || old.special != special;
}

/// A dew drop (goal chips and dew tiles).
class DewDrop extends StatelessWidget {
  const DewDrop({super.key, this.size = 14});
  final double size;
  @override
  Widget build(BuildContext context) => Icon(Icons.water_drop_rounded, size: size, color: CB.dewInk);
}
