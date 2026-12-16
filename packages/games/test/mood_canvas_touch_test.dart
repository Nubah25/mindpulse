// Touches on the canvas as real Android phones send them. Android reports every touch's size (getToolMajor, in
// logical pixels after Flutter's conversion): an ordinary fingertip is about 50–75 on most phones. Browsers and
// test gestures report 0, so this is the only place that checks it.
import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/src/games/mood_canvas/canvas_view.dart';
import 'package:mindpulse_games/src/games/mood_canvas/document.dart';

void main() {
  late List<Offset> taps;
  late List<String> strokes;

  Future<void> pumpCanvas(WidgetTester tester, {bool draws = false}) async {
    taps = [];
    strokes = [];
    await tester.pumpWidget(MaterialApp(
      home: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
        width: 400,
        height: 400,
        child: CanvasView(
          docSize: const Size(100, 100),
          painter: (_, __) {},
          repaint: ValueNotifier(0),
          controller: CanvasController(),
          onTap: draws ? null : (p) => taps.add(p),
          onStrokeStart: draws ? (_) => strokes.add('start') : null,
          onStrokeUpdate: draws ? (_) => strokes.add('move') : null,
          onStrokeEnd: draws ? () => strokes.add('end') : null,
        ),
      ),
      ),
    ));
  }

  var nextPointer = 1;
  Future<void> touch(WidgetTester tester, List<Offset> path, {double radius = 0, PointerDeviceKind kind = PointerDeviceKind.touch}) async {
    final p = nextPointer++;
    tester.binding.handlePointerEvent(PointerDownEvent(pointer: p, kind: kind, position: path.first, radiusMajor: radius, radiusMinor: radius));
    for (final at in path.skip(1)) {
      tester.binding.handlePointerEvent(PointerMoveEvent(pointer: p, kind: kind, position: at, radiusMajor: radius, radiusMinor: radius));
    }
    tester.binding.handlePointerEvent(PointerUpEvent(pointer: p, kind: kind, position: path.last, radiusMajor: radius, radiusMinor: radius));
    await tester.pump();
  }

  for (final radius in [0.0, 24.0, 52.0, 75.0, 110.0]) {
    testWidgets('a finger tap with an Android touch size of $radius colours (taps reach the page)', (tester) async {
      await pumpCanvas(tester);
      await touch(tester, [const Offset(200, 200)], radius: radius);
      expect(taps, hasLength(1));
      expect(taps.single.dx, closeTo(50, 1)); // the middle of the page
    });

    testWidgets('a finger stroke with an Android touch size of $radius draws', (tester) async {
      await pumpCanvas(tester, draws: true);
      await touch(tester, [const Offset(150, 150), const Offset(170, 160), const Offset(200, 180), const Offset(230, 200)], radius: radius);
      expect(strokes.first, 'start');
      expect(strokes.last, 'end');
      expect(strokes.where((s) => s == 'move').length, greaterThanOrEqualTo(2));
    });
  }

  testWidgets('once a pen has drawn, fingers no longer draw (they move the page): palm rejection still works', (tester) async {
    await pumpCanvas(tester, draws: true);
    await touch(tester, [const Offset(150, 150), const Offset(200, 200)], kind: PointerDeviceKind.stylus);
    expect(strokes.first, 'start');
    strokes.clear();
    await touch(tester, [const Offset(150, 150), const Offset(200, 200)], radius: 60);
    expect(strokes, isEmpty);
  });
}

// Keeps the StrokePoint import used (the callbacks receive them).
// ignore: unused_element
StrokePoint _unused() => const StrokePoint(0, 0, 1);
