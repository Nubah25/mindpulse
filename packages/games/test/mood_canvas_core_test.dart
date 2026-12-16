import 'dart:math';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/src/games/mood_canvas/brushes.dart';
import 'package:mindpulse_games/src/games/mood_canvas/document.dart';
import 'package:mindpulse_games/src/games/mood_canvas/palettes.dart';
import 'package:mindpulse_games/src/games/mood_canvas/raster.dart';
import 'package:mindpulse_games/src/games/mood_canvas/svg.dart';

Stroke line(int color, {BrushKind brush = BrushKind.marker}) =>
    Stroke(brush: brush, color: color, size: 12, opacity: .55, points: const [StrokePoint(1, 2, .5), StrokePoint(30.123, 40.987, 1)], seed: 7);

void main() {
  group('document', () {
    test('fills follow undo and redo; a new step drops the redo tail', () {
      final d = CanvasDoc();
      expect(d.canUndo, isFalse);
      d.add(const FillOp({'r1': Fill(0xFFFF0000)}));
      d.add(const FillOp({'r1': Fill(0xFF00FF00, 0xFF0000FF), 'r2': Fill(0xFF000000)}));
      expect(d.fills, {'r1': const Fill(0xFF00FF00, 0xFF0000FF), 'r2': const Fill(0xFF000000)});
      expect(d.undo(), isTrue);
      expect(d.fills, {'r1': const Fill(0xFFFF0000)});
      expect(d.canRedo, isTrue);
      d.redo();
      expect(d.fills['r2'], const Fill(0xFF000000));
      d.undo();
      d.add(const FillOp({'r3': Fill(0xFFFFFFFF)}));
      expect(d.canRedo, isFalse);
      expect(d.fills.keys, ['r1', 'r3']);
      expect(d.undoCount, 2);
    });

    test('at least 50 steps can be undone', () {
      final d = CanvasDoc();
      for (var i = 0; i < 60; i++) {
        d.add(StrokeOp(line(0xFF000000 + i)));
      }
      var n = 0;
      while (d.undo()) {
        n++;
      }
      expect(n, 60);
      expect(d.isBlank, isTrue);
    });

    test('clear can be undone, and clearing a blank page does nothing', () {
      final d = CanvasDoc()..add(const ClearOp());
      expect(d.ops, isEmpty);
      d
        ..add(StrokeOp(line(0xFF112233)))
        ..add(const FillOp({'a': Fill(0xFF445566)}))
        ..add(const ClearOp());
      expect(d.isBlank, isTrue);
      expect(d.fills, isEmpty);
      expect(d.colorsUsed, isEmpty);
      d.undo();
      expect(d.visible, hasLength(2));
      expect(d.fills['a'], const Fill(0xFF445566));
    });

    test('numbers for the metrics: strokes, fills, colours in the picture', () {
      final d = CanvasDoc()
        ..add(StrokeOp(line(0xFF112233)))
        ..add(StrokeOp(line(0xFFFFFFFF, brush: BrushKind.eraser)))
        ..add(const FillOp({'a': Fill(0xFF445566), 'b': Fill(0xFF112233, 0xFF778899), 'c': null}, magic: true))
        ..add(const FloodOp(5, 5, 0xFFABCDEF));
      expect(d.strokeCount, 2);
      expect(d.fillCount, 3);
      expect(d.colorsUsed, {0xFF112233, 0xFF445566, 0xFF778899, 0xFFABCDEF});
    });

    test('saved and opened again, it is the same document', () {
      final d = CanvasDoc()
        ..add(StrokeOp(Stroke(brush: BrushKind.watercolor, color: 0x80FF8800, size: 33.333, opacity: .05, clipRegion: 'r4', symmetry: Symmetry.radial6, seed: 3, points: const [StrokePoint(1.234, 5.678, .333)])))
        ..add(const FillOp({'r1': Fill(1), 'r2': Fill(2, 3), 'r3': null}, magic: true))
        ..add(const FloodOp(10.55, 20.44, 0xFF00FF00))
        ..add(const ClearOp())
        ..undo();
      final back = CanvasDoc.fromJson(jsonDecode(jsonEncode(d.toJson())) as Map<String, Object?>);
      expect(back.cursor, 3);
      expect(back.ops, hasLength(4));
      expect(back.undoCount, 1);
      expect(back.fills, d.fills);
      final s = (back.ops.first as StrokeOp).stroke;
      expect((s.brush, s.color, s.size, s.opacity, s.clipRegion, s.symmetry, s.seed), (BrushKind.watercolor, 0x80FF8800, 33.33, .05, 'r4', Symmetry.radial6, 3));
      expect((s.points.single.x, s.points.single.y, s.points.single.p), (1.23, 5.68, .33));
      expect((back.ops[1] as FillOp).magic, isTrue);
      expect(back.ops[3], isA<ClearOp>());
      expect(() => CanvasOp.fromJson({'op': 'nope'}), throwsFormatException);
    });
  });

  group('palettes', () {
    test('24 colours in the box and 8 mood palettes', () {
      expect(defaultPalette.colors, hasLength(24));
      expect(defaultPalette.colors.toSet(), hasLength(24));
      expect(moodPalettes.map((p) => p.name), ['Calm', 'Happy', 'Peaceful', 'Energetic', 'Dreamy', 'Pastel', 'Earthy', 'Sunset']);
      for (final p in moodPalettes) {
        expect(p.colors.length, greaterThanOrEqualTo(6), reason: p.id);
      }
    });

    test('every category and mood points at real palettes and categories', () {
      final categories = {for (final e in (jsonDecode(File('assets/mood_canvas/index.json').readAsStringSync())['designs'] as List)) e['category']};
      expect(categoryPalettes.keys.toSet(), categories);
      for (final m in moodSuggestions) {
        expect(categories, contains(m.category));
        expect(paletteById(m.palette).id, m.palette);
      }
      expect(moodSuggestions.first.mood, 'stressed');
      expect(suggestedPalettes('ocean').first.id, 'calm');
      expect(paletteById('nope'), defaultPalette);
    });

    test('magic color fills only the empty areas, the same way each time, avoiding touching twins', () {
      final design = parseDesign(File('assets/mood_canvas/designs/${(jsonDecode(File('assets/mood_canvas/index.json').readAsStringSync())['designs'] as List).first['id']}.svg').readAsStringSync());
      final first = design.regions.first.id;
      final current = {first: const Fill(0xFF000000)};
      final a = magicFills(design, moodPalettes.first, current, seed: 4);
      expect(a.containsKey(first), isFalse);
      expect(a.length, design.regions.length - 1);
      expect(a.values.every((f) => moodPalettes.first.colors.contains(f!.color)), isTrue);
      expect(magicFills(design, moodPalettes.first, current, seed: 4), a);
    });

    test('hex in and out, recent colours, colour names', () {
      expect(parseHex('#3e6fd8'), 0xFF3E6FD8);
      expect(parseHex('abc'), 0xFFAABBCC);
      expect(parseHex('#12345'), isNull);
      expect(parseHex('zzzzzz'), isNull);
      expect(toHex(0xFF0A0B0C), '#0A0B0C');
      var r = <int>[];
      for (var i = 0; i < 10; i++) {
        r = pushRecent(r, i);
      }
      expect(r, [9, 8, 7, 6, 5, 4, 3, 2]);
      expect(pushRecent(r, 5), [5, 9, 8, 7, 6, 4, 3, 2]);
      expect(colorName(0xFFFFFFFF), 'white');
      expect(colorName(0xFF000000), 'black');
      expect(colorName(0xFFE5484D), 'red');
      expect(colorName(0xFFB8D8E8), 'light blue');
      expect(colorName(0xFF2E8B57), 'green');
    });
  });

  group('pixels', () {
    Uint8List page(int w, int h) => Uint8List(w * h * 4)..fillRange(0, w * h * 4, 255);
    void wall(Uint8List px, int w, int x) {
      for (var y = 0; y < w; y++) {
        final i = (y * w + x) * 4;
        px[i] = px[i + 1] = px[i + 2] = 0;
      }
    }

    test('the bucket fills up to a line and no further', () {
      const w = 20;
      final px = page(w, w);
      wall(px, w, 10);
      final n = floodFill(px, w, w, 2, 2, 0xFFFF0000);
      expect(n, 10 * w);
      expect(pixelAt(px, w, w, 0, 19), 0xFFFF0000);
      expect(pixelAt(px, w, w, 9, 0), 0xFFFF0000);
      expect(pixelAt(px, w, w, 10, 5), 0xFF000000);
      expect(pixelAt(px, w, w, 15, 5), 0xFFFFFFFF);
      expect(floodFill(px, w, w, 2, 2, 0xFFFF0000), 0, reason: 'same colour again');
      expect(floodFill(px, w, w, -1, 2, 0xFF00FF00), 0);
    });

    test('the bucket finds its way around corners (U shape)', () {
      const w = 12;
      final px = page(w, w);
      for (var y = 0; y < 10; y++) {
        for (final x in [4, 7]) {
          final i = (y * w + x) * 4;
          px[i] = px[i + 1] = px[i + 2] = 0;
        }
      }
      floodFill(px, w, w, 5, 0, 0xFF0000FF);
      expect(pixelAt(px, w, w, 0, 0), 0xFF0000FF, reason: 'round the bottom of the walls');
      expect(pixelAt(px, w, w, 11, 0), 0xFF0000FF);
    });

    test('smoothing keeps the ends and evens out a wobble', () {
      final pts = [for (var i = 0; i < 20; i++) Offset(i * 5.0, i.isEven ? 0 : 6)];
      final s = smoothPoints(pts, 1);
      expect(s.first, pts.first);
      expect(s.last, pts.last);
      final wobble = s.skip(5).take(10).map((o) => o.dy).reduce((a, b) => a > b ? a : b) - s.skip(5).take(10).map((o) => o.dy).reduce((a, b) => a < b ? a : b);
      expect(wobble, lessThan(1.5));
      expect(smoothPoints(pts, 0), same(pts));
    });
  });

  testWidgets('ink pen and calligraphy lines are solid all along: no holes or seams where their pieces meet', (tester) async {
    await tester.runAsync(() async {
      final pts = [for (var i = 0; i <= 12; i++) StrokePoint(10 + i * 14.0, 50 + 20 * sin(i / 2), 1)];
      final rec = PictureRecorder();
      paintStroke(Canvas(rec), Stroke(brush: BrushKind.ink, color: 0xFF3366CC, size: 12, points: pts, seed: 1));
      final img = await rec.endRecording().toImage(200, 100);
      final px = (await img.toByteData())!;
      // Sample along the centre line between the points.
      for (final (pos, _) in walk(pts, 1.5)) {
        final alpha = px.getUint8(((pos.dy.round() * 200) + pos.dx.round()) * 4 + 3);
        expect(alpha, 255, reason: 'hole at $pos');
      }
      // Calligraphy, straight across: no faint seams where its pieces meet.
      final across = [for (var i = 0; i <= 12; i++) StrokePoint(10 + i * 14.0, 50, 1)];
      final rec2 = PictureRecorder();
      paintStroke(Canvas(rec2), Stroke(brush: BrushKind.calligraphy, color: 0xFF3366CC, size: 16, points: across, seed: 1));
      final px2 = (await (await rec2.endRecording().toImage(200, 100)).toByteData())!;
      for (var x = 14; x < 176; x++) {
        expect(px2.getUint8((50 * 200 + x) * 4 + 3), 255, reason: 'seam at x=$x');
      }
    });
  });
}
