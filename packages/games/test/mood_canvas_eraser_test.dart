// The eraser in free painting and Mood Coloring: it removes drawn paint so
// the background shows through, and never adds colour of its own.

import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/src/games/mood_canvas/art.dart';
import 'package:mindpulse_games/src/games/mood_canvas/document.dart';

const _size = Size(100, 100);
const _blue = 0xFF3366CC;

Stroke _ink(List<StrokePoint> pts) => Stroke(brush: BrushKind.ink, color: _blue, size: 12, points: pts, seed: 1);
Stroke _eraser(List<StrokePoint> pts, {double size = 20}) => Stroke(brush: BrushKind.eraser, color: 0, size: size, points: pts, seed: 1);

/// A thick horizontal ink line across the middle (y = 50).
final _line = _ink(const [StrokePoint(5, 50), StrokePoint(95, 50)]);

/// An eraser dragged straight down through the middle of the line.
final _cut = _eraser(const [StrokePoint(50, 20), StrokePoint(50, 80)]);

Future<Uint8List> _rgba(ui.Image img) async => (await img.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!.buffer.asUint8List();

int _alpha(Uint8List px, int w, int x, int y) => px[(y * w + x) * 4 + 3];
List<int> _rgb(Uint8List px, int w, int x, int y) => [for (var i = 0; i < 3; i++) px[(y * w + x) * 4 + i]];

Future<Uint8List> _layerPixels(CanvasDoc doc) async {
  final layer = PaintLayer(docSize: _size);
  await layer.sync(doc);
  return _rgba(layer.image!);
}

/// Draws exactly as the painting screen does: paper, then the paint layer
/// with the stroke being drawn right now on top.
Future<Uint8List> _screen(CanvasDoc doc, PaperKind paper, {Stroke? live}) async {
  final layer = PaintLayer(docSize: _size);
  await layer.sync(doc);
  final rec = ui.PictureRecorder();
  final cv = Canvas(rec);
  paintPaper(cv, _size, paper);
  cv.saveLayer(Offset.zero & _size, Paint());
  if (layer.image != null) cv.drawImage(layer.image!, Offset.zero, Paint());
  if (live != null) layer.drawStroke(cv, live);
  cv.restore();
  final img = rec.endRecording().toImageSync(100, 100);
  return _rgba(img);
}

void main() {
  group('eraser on the paint layer', () {
    test('a finished eraser stroke removes the paint it covers', () async {
      final px = await _layerPixels(CanvasDoc()
        ..add(StrokeOp(_line))
        ..add(StrokeOp(_cut)));
      expect(_alpha(px, 100, 50, 50), 0, reason: 'erased middle is clear');
      expect(_alpha(px, 100, 20, 50), 255, reason: 'paint away from the eraser stays');
      expect(_alpha(px, 100, 80, 50), 255);
    });

    test('erasing where nothing is drawn adds nothing', () async {
      final px = await _layerPixels(CanvasDoc()..add(StrokeOp(_eraser(const [StrokePoint(20, 20), StrokePoint(80, 20)]))));
      for (final x in [20, 50, 80]) {
        expect(_alpha(px, 100, x, 20), 0);
      }
    });

    test('a fast drag (points far apart) erases a continuous path', () async {
      final px = await _layerPixels(CanvasDoc()
        ..add(StrokeOp(_ink(const [StrokePoint(5, 50), StrokePoint(95, 50)])))
        ..add(StrokeOp(_ink(const [StrokePoint(5, 30), StrokePoint(95, 30)])))
        ..add(StrokeOp(_eraser(const [StrokePoint(10, 30), StrokePoint(90, 50)], size: 10))));
      // Points along the diagonal between the two eraser samples are clear.
      for (var t = 0.1; t < 0.95; t += 0.1) {
        final x = (10 + 80 * t).round(), y = (30 + 20 * t).round();
        if (y < 25 || (y > 35 && y < 45)) continue; // between the lines: nothing to erase
        expect(_alpha(px, 100, x, y), 0, reason: 'gap at ($x, $y)');
      }
    });

    test('brush after eraser paints again, eraser after brush erases again', () async {
      final doc = CanvasDoc()
        ..add(StrokeOp(_line))
        ..add(StrokeOp(_cut))
        ..add(StrokeOp(_ink(const [StrokePoint(50, 45), StrokePoint(50, 55)]))); // paint back over the gap
      var px = await _layerPixels(doc);
      expect(_alpha(px, 100, 50, 50), 255);
      expect(_rgb(px, 100, 50, 50), [0x33, 0x66, 0xCC]);
      doc.add(StrokeOp(_cut));
      px = await _layerPixels(doc);
      expect(_alpha(px, 100, 50, 50), 0);
    });

    test('undo brings the erased paint back, redo erases it again', () async {
      final doc = CanvasDoc()
        ..add(StrokeOp(_line))
        ..add(StrokeOp(_cut));
      final layer = PaintLayer(docSize: _size);
      await layer.sync(doc);
      expect(_alpha(await _rgba(layer.image!), 100, 50, 50), 0);
      doc.undo();
      await layer.sync(doc);
      expect(_alpha(await _rgba(layer.image!), 100, 50, 50), 255);
      doc.redo();
      await layer.sync(doc);
      expect(_alpha(await _rgba(layer.image!), 100, 50, 50), 0);
    });

    test('a coloring-page eraser stays inside its area', () async {
      final layer = PaintLayer(docSize: _size, clipFor: (_) => Path()..addRect(const Rect.fromLTWH(0, 0, 50, 100)));
      await layer.sync(CanvasDoc()
        ..add(StrokeOp(_line))
        ..add(StrokeOp(Stroke(brush: BrushKind.eraser, color: 0, size: 100, clipRegion: 'left', points: const [StrokePoint(50, 50)], seed: 1))));
      final px = await _rgba(layer.image!);
      expect(_alpha(px, 100, 25, 50), 0);
      expect(_alpha(px, 100, 75, 50), 255);
    });
  });

  group('what you see on screen', () {
    for (final paper in [PaperKind.cream, PaperKind.night, PaperKind.white, PaperKind.grid]) {
      test('on ${paper.name} paper the erased spot shows the paper, live and finished', () async {
        final blank = await _screen(CanvasDoc(), paper);
        final painted = CanvasDoc()..add(StrokeOp(_line));
        final before = await _screen(painted, paper);
        expect(_rgb(before, 100, 50, 50), [0x33, 0x66, 0xCC], reason: 'line is drawn first');

        final live = await _screen(painted, paper, live: _cut);
        expect(_rgb(live, 100, 50, 50), _rgb(blank, 100, 50, 50), reason: 'while dragging');
        expect(_rgb(live, 100, 20, 50), [0x33, 0x66, 0xCC], reason: 'rest of the line stays');

        final done = await _screen(painted..add(StrokeOp(_cut)), paper);
        expect(_rgb(done, 100, 50, 50), _rgb(blank, 100, 50, 50), reason: 'after lifting the finger');
        expect(_rgb(done, 100, 50, 30), _rgb(blank, 100, 50, 30), reason: 'eraser over bare paper adds no colour');
      });
    }
  });
}
