// Turning a document into pixels.
//
// [PaintLayer] holds the brush strokes (and, in free painting, the paint
// bucket) as an image. It replays only what changed since the nearest
// snapshot, so undo, redo and a new stroke stay quick even late in a long
// session. Coloring pages draw their area fills as vectors (crisp at any zoom)
// with the stroke layer and the line art on top.

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui';

import 'brushes.dart';
import 'document.dart';
import 'raster.dart';
import 'svg.dart';

class PaintLayer {
  PaintLayer({required this.docSize, this.scale = 1, this.clipFor, this.maxSnapshots = 10});

  /// The document's size in its own units (400×400 for coloring pages).
  final Size docSize;

  /// Pixels per document unit.
  final double scale;

  /// Coloring: the outline a stroke must stay inside, by area id.
  final Path? Function(String regionId)? clipFor;
  final int maxSnapshots;

  int get pixelWidth => (docSize.width * scale).round();
  int get pixelHeight => (docSize.height * scale).round();
  Offset get center => Offset(docSize.width / 2, docSize.height / 2);

  /// The picture of every visible step (null: blank).
  ui.Image? image;

  // Snapshots after a step (identity of the step object → picture after it).
  final _after = Map<CanvasOp, ui.Image>.identity();
  final _order = <CanvasOp>[];
  int _syncing = 0;

  /// Brings [image] up to date with [doc]. Usually finishes at once; a paint
  /// bucket step reads pixels, which takes a frame or two.
  Future<void> sync(CanvasDoc doc) async {
    final ticket = ++_syncing;
    final steps = doc.visible.where((o) => o is StrokeOp || o is FloodOp).toList();
    var start = -1;
    ui.Image? base;
    for (var i = steps.length - 1; i >= 0; i--) {
      final snap = _after[steps[i]];
      if (snap != null) {
        start = i;
        base = snap;
        break;
      }
    }
    var pending = <StrokeOp>[];
    var sinceSnap = 0;
    for (var i = start + 1; i < steps.length; i++) {
      final op = steps[i];
      if (op is StrokeOp) {
        pending.add(op);
        sinceSnap++;
        if (sinceSnap >= 12) {
          base = _draw(base, pending);
          pending = [];
          sinceSnap = 0;
          _remember(op, base);
        }
      } else if (op is FloodOp) {
        base = _draw(base, pending);
        pending = [];
        sinceSnap = 0;
        base = await _flood(base, op);
        if (ticket != _syncing) return; // a newer sync started; it wins
        _remember(op, base);
      }
    }
    if (pending.isNotEmpty) base = _draw(base, pending);
    if (ticket == _syncing) image = base;
  }

  void _remember(CanvasOp op, ui.Image img) {
    if (_after.containsKey(op)) return;
    _after[op] = img;
    _order.add(op);
    while (_order.length > maxSnapshots) {
      final old = _order.removeAt(0);
      final im = _after.remove(old);
      if (im != image) im?.dispose();
    }
  }

  ui.Image _draw(ui.Image? base, List<StrokeOp> strokes) {
    if (strokes.isEmpty && base != null) return base;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, Rect.fromLTWH(0, 0, pixelWidth.toDouble(), pixelHeight.toDouble()));
    if (base != null) c.drawImage(base, Offset.zero, Paint());
    c.scale(scale);
    for (final s in strokes) {
      drawStroke(c, s.stroke);
    }
    final pic = rec.endRecording();
    final img = pic.toImageSync(pixelWidth, pixelHeight);
    pic.dispose();
    return img;
  }

  /// One stroke, clipped to its area when it has one. [c] must already hold
  /// this layer's paint (not the background), because an eraser clears it.
  void drawStroke(Canvas c, Stroke s) {
    final clip = s.clipRegion == null ? null : clipFor?.call(s.clipRegion!);
    c.save();
    if (clip != null) c.clipPath(clip);
    if (s.brush == BrushKind.eraser) {
      // Straight onto the paint below. A layer of its own would start empty,
      // so clearing it would erase nothing.
      paintStroke(c, s, center: center);
    } else {
      // Brushes with several passes blend together first, then land as one.
      final bounds = Rect.fromLTWH(0, 0, docSize.width, docSize.height);
      c.saveLayer(bounds, Paint());
      paintStroke(c, s, center: center);
      c.restore();
    }
    c.restore();
  }

  Future<ui.Image> _flood(ui.Image? base, FloodOp op) async {
    final w = pixelWidth, h = pixelHeight;
    Uint8List px;
    if (base == null) {
      px = Uint8List(w * h * 4);
    } else {
      final data = await base.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
      px = data!.buffer.asUint8List();
    }
    floodFill(px, w, h, (op.x * scale).floor(), (op.y * scale).floor(), op.color);
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(px, w, h, ui.PixelFormat.rgba8888, done.complete);
    return done.future;
  }

  /// The colour under a point of the stroke layer (eyedropper), or null where
  /// nothing is painted.
  Future<int?> colorAt(Offset docPoint) async {
    final img = image;
    if (img == null) return null;
    final data = await img.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    if (data == null) return null;
    final px = data.buffer.asUint8List();
    final x = (docPoint.dx * scale).floor().clamp(0, pixelWidth - 1), y = (docPoint.dy * scale).floor().clamp(0, pixelHeight - 1);
    if (px[(y * pixelWidth + x) * 4 + 3] < 20) return null;
    return pixelAt(px, pixelWidth, pixelHeight, x, y);
  }

  void dispose() {
    for (final im in _after.values) {
      im.dispose();
    }
    _after.clear();
    _order.clear();
    image = null;
  }
}

// ---- coloring pages ----

/// Fills the areas (solid or a soft top-to-bottom blend).
void paintFills(Canvas c, Design d, Map<String, Fill> fills, {Color empty = const Color(0xFFFFFFFF), Map<String, double>? grow}) {
  final paint = Paint()..isAntiAlias = true;
  for (final r in d.regions) {
    final f = fills[r.id];
    if (f == null) {
      paint
        ..shader = null
        ..color = empty;
    } else if (f.isGradient) {
      final b = r.bounds;
      paint.shader = ui.Gradient.linear(b.topCenter, b.bottomCenter, [Color(f.color), Color(f.color2!)]);
    } else {
      paint
        ..shader = null
        ..color = Color(f.color);
    }
    c.drawPath(r.path, paint);
  }
}

/// The black line art: area outlines, extra lines, words.
void paintLineArt(Canvas c, Design d, {Color ink = const Color(0xFF3B3A4A)}) {
  final p = Paint()
    ..style = PaintingStyle.stroke
    ..color = ink
    ..strokeWidth = d.lineWidth
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;
  for (final r in d.regions) {
    c.drawPath(r.path, p);
  }
  for (final l in d.lines) {
    c.drawPath(l, p);
  }
  for (final t in d.texts) {
    final pb = ui.ParagraphBuilder(ui.ParagraphStyle(textAlign: ui.TextAlign.center, fontSize: t.size, fontWeight: t.bold ? ui.FontWeight.w700 : ui.FontWeight.w600))
      ..pushStyle(ui.TextStyle(color: ink, fontSize: t.size, fontWeight: t.bold ? ui.FontWeight.w700 : ui.FontWeight.w600))
      ..addText(t.text);
    final para = pb.build()..layout(ui.ParagraphConstraints(width: d.viewBox.width));
    final dx = switch (t.anchor) { 'start' => t.x, 'end' => t.x - para.maxIntrinsicWidth, _ => t.x - para.maxIntrinsicWidth / 2 };
    // SVG puts the baseline at y.
    c.save();
    c.translate(dx - (d.viewBox.width - para.maxIntrinsicWidth) / 2, t.y - para.alphabeticBaseline);
    c.drawParagraph(para, Offset.zero);
    c.restore();
  }
}

/// A finished picture as PNG bytes, [size] pixels on its long side.
Future<Uint8List> renderPng({
  required Size docSize,
  required void Function(Canvas c) paint,
  int size = 1200,
}) async {
  final s = size / (docSize.width > docSize.height ? docSize.width : docSize.height);
  final w = (docSize.width * s).round(), h = (docSize.height * s).round();
  final rec = ui.PictureRecorder();
  final c = Canvas(rec, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()))..scale(s);
  paint(c);
  final img = await rec.endRecording().toImage(w, h);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  return bytes!.buffer.asUint8List();
}

/// Paints a whole coloring page (fills, strokes, line art) in document units.
void paintColoringPage(Canvas c, Design d, CanvasDoc doc, PaintLayer layer) {
  c.drawRect(d.viewBox, Paint()..color = const Color(0xFFFFFFFF));
  c.save();
  c.translate(-d.viewBox.left, -d.viewBox.top);
  paintFills(c, d, doc.fills);
  final img = layer.image;
  if (img != null) {
    c.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), Rect.fromLTWH(0, 0, layer.docSize.width, layer.docSize.height), Paint()..filterQuality = ui.FilterQuality.medium);
  }
  paintLineArt(c, d);
  c.restore();
}

/// Paper for free painting.
enum PaperKind { white, cream, grid, dots, lined, night, pink, mint }

void paintPaper(Canvas c, Size size, PaperKind kind) {
  final rect = Offset.zero & size;
  final base = switch (kind) {
    PaperKind.white || PaperKind.grid || PaperKind.dots || PaperKind.lined => const Color(0xFFFFFFFF),
    PaperKind.cream => const Color(0xFFFBF5E6),
    PaperKind.night => const Color(0xFF1B2238),
    PaperKind.pink => const Color(0xFFFCE8EE),
    PaperKind.mint => const Color(0xFFE6F5EE),
  };
  c.drawRect(rect, Paint()..color = base);
  final p = Paint()
    ..color = const Color(0x2A6C8CB0)
    ..strokeWidth = 1.2;
  const step = 40.0;
  switch (kind) {
    case PaperKind.grid:
      for (var x = step; x < size.width; x += step) {
        c.drawLine(Offset(x, 0), Offset(x, size.height), p);
      }
      for (var y = step; y < size.height; y += step) {
        c.drawLine(Offset(0, y), Offset(size.width, y), p);
      }
    case PaperKind.dots:
      for (var x = step; x < size.width; x += step) {
        for (var y = step; y < size.height; y += step) {
          c.drawCircle(Offset(x, y), 2, p);
        }
      }
    case PaperKind.lined:
      for (var y = step * 1.5; y < size.height; y += step) {
        c.drawLine(Offset(0, y), Offset(size.width, y), p);
      }
    default:
      break;
  }
}
