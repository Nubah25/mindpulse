// The drawing surface both modes share: shows the page fitted to the screen,
// turns touches into taps and strokes (in page units), and handles zoom/pan.
//
//  - one finger, pen or mouse: draw (or tap)
//  - two fingers: pinch to zoom and move the page; a stroke just begun is dropped
//  - mouse wheel / trackpad pinch: zoom at the pointer; space + drag or the
//    middle button: move the page
//  - a pen has been used: fingers only move the page (palm rejection)
//
// A finger's reported touch size is NOT used to spot a palm: Android sends the
// whole contact length (getToolMajor), about 50–75 logical pixels for an
// ordinary fingertip on most phones, and it varies wildly between devices, so
// any size limit ignores real taps and strokes on some phones.

import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'document.dart';

typedef PagePainter = void Function(Canvas canvas, Size docSize);

class CanvasController extends ChangeNotifier {
  double zoom = 1; // 1 = fitted
  Offset pan = Offset.zero; // screen pixels, from the centred position

  void reset() {
    zoom = 1;
    pan = Offset.zero;
    notifyListeners();
  }

  void changed() => notifyListeners();

  void zoomBy(double factor) {
    zoom = (zoom * factor).clamp(1.0, 8.0);
    if (zoom == 1) pan = Offset.zero;
    notifyListeners();
  }
}

class CanvasView extends StatefulWidget {
  const CanvasView({
    super.key,
    required this.docSize,
    required this.painter,
    required this.repaint,
    required this.controller,
    this.onTap,
    this.onStrokeStart,
    this.onStrokeUpdate,
    this.onStrokeEnd,
    this.onStrokeCancel,
    this.semanticsLabel,
    this.background = const Color(0xFFEFF1F6),
  });

  final Size docSize;
  final PagePainter painter;
  final Listenable repaint;
  final CanvasController controller;

  /// A short touch that didn't move (page units).
  final void Function(Offset p)? onTap;

  /// Drawing, when set. Without stroke callbacks every touch is a tap.
  final void Function(StrokePoint p)? onStrokeStart;
  final void Function(StrokePoint p)? onStrokeUpdate;
  final VoidCallback? onStrokeEnd;
  final VoidCallback? onStrokeCancel;
  final String? semanticsLabel;
  final Color background;

  @override
  State<CanvasView> createState() => _CanvasViewState();
}

class _CanvasViewState extends State<CanvasView> {
  final _pointers = <int, Offset>{};
  int? _drawer; // the pointer that is drawing
  Offset? _downAt;
  bool _moved = false;
  bool _stroking = false;
  bool _penSeen = false;
  bool _space = false;
  bool _panning = false; // space/middle-button pan
  // Pinch.
  double? _pinchStartDist;
  double _pinchStartZoom = 1;
  Offset? _pinchStartFocal;
  Offset _pinchStartPan = Offset.zero;
  Size _size = Size.zero;

  CanvasController get c => widget.controller;

  double get _fit => min(_size.width / widget.docSize.width, _size.height / widget.docSize.height) * 0.94;
  double get _scale => _fit * c.zoom;

  Offset get _origin => Offset(
        (_size.width - widget.docSize.width * _scale) / 2 + c.pan.dx,
        (_size.height - widget.docSize.height * _scale) / 2 + c.pan.dy,
      );

  Offset toDoc(Offset local) => (local - _origin) / _scale;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_key);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    super.dispose();
  }

  bool _key(KeyEvent e) {
    if (e.logicalKey != LogicalKeyboardKey.space) return false;
    final down = e is! KeyUpEvent;
    if (down != _space) setState(() => _space = down);
    return false;
  }

  void _clampPan() {
    final w = widget.docSize.width * _scale, h = widget.docSize.height * _scale;
    final mx = max(0.0, (w - _size.width) / 2 + _size.width * 0.3), my = max(0.0, (h - _size.height) / 2 + _size.height * 0.3);
    c.pan = Offset(c.pan.dx.clamp(-mx, mx), c.pan.dy.clamp(-my, my));
    if (c.zoom <= 1.0001) c.pan = Offset.zero;
  }

  /// Zoom by [factor] keeping [focal] (screen) still.
  void _zoomAt(Offset focal, double factor) {
    final before = toDoc(focal);
    c.zoom = (c.zoom * factor).clamp(1.0, 8.0);
    final after = before * _scale + _origin;
    c.pan += focal - after;
    _clampPan();
    c.changed();
  }

  /// Fingers only move the page once a pen has been used on this canvas.
  bool _isPalm(PointerEvent e) => e.kind == PointerDeviceKind.touch && _penSeen;

  double _pressure(PointerEvent e) {
    if (e.kind != PointerDeviceKind.stylus && e.kind != PointerDeviceKind.invertedStylus) return 1;
    if (e.pressureMax <= e.pressureMin) return 1;
    return ((e.pressure - e.pressureMin) / (e.pressureMax - e.pressureMin)).clamp(0.05, 1.0);
  }

  StrokePoint _pt(PointerEvent e) {
    final d = toDoc(e.localPosition);
    return StrokePoint(d.dx, d.dy, _pressure(e));
  }

  bool get _draws => widget.onStrokeStart != null;

  void _down(PointerDownEvent e) {
    if (e.kind == PointerDeviceKind.stylus || e.kind == PointerDeviceKind.invertedStylus) _penSeen = true;
    _pointers[e.pointer] = e.localPosition;
    if (_space || e.buttons == kMiddleMouseButton) {
      _panning = true;
      return;
    }
    if (_pointers.length >= 2) {
      // A second finger: this is a pinch, not a stroke.
      _cancelStroke();
      _startPinch();
      return;
    }
    if (_isPalm(e)) return; // fingers just move the page once a pen is in use
    _drawer = e.pointer;
    _downAt = e.localPosition;
    _moved = false;
  }

  void _move(PointerMoveEvent e) {
    final prev = _pointers[e.pointer];
    _pointers[e.pointer] = e.localPosition;
    if (_panning) {
      c.pan += e.delta;
      _clampPan();
      c.changed();
      return;
    }
    if (_pinchStartDist != null && _pointers.length >= 2) return _updatePinch();
    if (_penSeen && e.kind == PointerDeviceKind.touch && _pointers.length == 1 && prev != null && c.zoom > 1) {
      // One finger with a pen around: move the page.
      c.pan += e.delta;
      _clampPan();
      c.changed();
      return;
    }
    if (e.pointer != _drawer || _downAt == null) return;
    if (!_moved && (e.localPosition - _downAt!).distance > 6) {
      _moved = true;
      if (_draws) {
        _stroking = true;
        widget.onStrokeStart!(StrokePoint(toDoc(_downAt!).dx, toDoc(_downAt!).dy, _pressure(e)));
      }
    }
    if (_stroking) widget.onStrokeUpdate?.call(_pt(e));
  }

  void _up(PointerEvent e, {bool cancelled = false}) {
    _pointers.remove(e.pointer);
    if (_panning && _pointers.isEmpty) _panning = false;
    if (_pinchStartDist != null) {
      if (_pointers.length < 2) _pinchStartDist = null;
      if (_pointers.isEmpty) _drawer = null;
      return;
    }
    if (e.pointer != _drawer) return;
    _drawer = null;
    if (cancelled) return _cancelStroke();
    if (_stroking) {
      _stroking = false;
      widget.onStrokeEnd?.call();
    } else if (!_moved && _downAt != null) {
      final p = toDoc(_downAt!);
      if (_draws && widget.onTap == null) {
        // A tap with a brush leaves a dot.
        widget.onStrokeStart!(StrokePoint(p.dx, p.dy, _pressure(e)));
        widget.onStrokeEnd?.call();
      } else {
        widget.onTap?.call(p);
      }
    }
    _downAt = null;
  }

  void _cancelStroke() {
    if (_stroking) widget.onStrokeCancel?.call();
    _stroking = false;
    _drawer = null;
    _downAt = null;
  }

  void _startPinch() {
    final ps = _pointers.values.take(2).toList();
    _pinchStartDist = max(1, (ps[0] - ps[1]).distance);
    _pinchStartZoom = c.zoom;
    _pinchStartFocal = (ps[0] + ps[1]) / 2;
    _pinchStartPan = c.pan;
  }

  void _updatePinch() {
    final ps = _pointers.values.take(2).toList();
    final focal = (ps[0] + ps[1]) / 2;
    final dist = max(1.0, (ps[0] - ps[1]).distance);
    // Zoom about the starting focal point, then follow the fingers.
    c.zoom = _pinchStartZoom;
    c.pan = _pinchStartPan;
    final before = toDoc(_pinchStartFocal!);
    c.zoom = (_pinchStartZoom * dist / _pinchStartDist!).clamp(1.0, 8.0);
    final after = before * _scale + _origin;
    c.pan += focal - after;
    _clampPan();
    c.changed();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      _size = box.biggest;
      final view = Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _up,
        onPointerCancel: (e) => _up(e, cancelled: true),
        onPointerSignal: (e) {
          if (e is PointerScrollEvent) {
            _zoomAt(e.localPosition, e.scrollDelta.dy < 0 ? 1.12 : 1 / 1.12);
          } else if (e is PointerScaleEvent) {
            _zoomAt(e.localPosition, e.scale);
          }
        },
        onPointerPanZoomUpdate: (e) {
          if (e.scale != 1) {
            _zoomAt(e.localPosition, 1 + (e.scale - 1) * 0.15);
          }
          c.pan += e.panDelta;
          _clampPan();
          c.changed();
        },
        child: MouseRegion(
          cursor: _space || _panning ? SystemMouseCursors.grab : SystemMouseCursors.precise,
          child: CustomPaint(
            size: Size.infinite,
            painter: _ViewPainter(this, Listenable.merge([widget.repaint, c])),
          ),
        ),
      );
      return Semantics(label: widget.semanticsLabel, image: true, child: ClipRect(child: view));
    });
  }
}

class _ViewPainter extends CustomPainter {
  _ViewPainter(this.s, Listenable repaint) : super(repaint: repaint);
  final _CanvasViewState s;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = s.widget.background);
    final o = s._origin, k = s._scale;
    final page = o & (s.widget.docSize * k);
    canvas.drawRRect(RRect.fromRectAndRadius(page.shift(const Offset(0, 3)), const Radius.circular(6)), Paint()..color = const Color(0x18000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    canvas.save();
    canvas.clipRect(page);
    canvas.translate(o.dx, o.dy);
    canvas.scale(k);
    s.widget.painter(canvas, s.widget.docSize);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ViewPainter old) => true;
}
