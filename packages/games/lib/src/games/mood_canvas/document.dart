// The MoodCanvas document: everything the player did, as a list of steps.
//
// Undo and redo move a cursor along that list, so nothing is lost until a new
// step replaces the redo tail. Pictures are drawn by replaying the visible
// steps (the renderer keeps snapshots so this stays quick). The same list,
// written as JSON, is what "Continue coloring" opens again.

import 'dart:ui';

/// The brushes. [eraser] paints the background (or white) back.
enum BrushKind { pencil, ink, marker, airbrush, watercolor, crayon, calligraphy, neon, sparkle, eraser }

/// One sampled point of a stroke, in design/canvas units. [p] is pressure 0–1.
class StrokePoint {
  const StrokePoint(this.x, this.y, [this.p = 1]);
  final double x, y, p;
  Offset get offset => Offset(x, y);
}

/// Mirror drawing: none, left–right, or n-way around the centre.
enum Symmetry { none, mirror, radial4, radial6, radial8 }

int symmetryCopies(Symmetry s) => switch (s) {
      Symmetry.none => 1,
      Symmetry.mirror => 2,
      Symmetry.radial4 => 4,
      Symmetry.radial6 => 6,
      Symmetry.radial8 => 8,
    };

class Stroke {
  Stroke({
    required this.brush,
    required this.color,
    required this.size,
    this.opacity = 1,
    List<StrokePoint>? points,
    this.clipRegion,
    this.symmetry = Symmetry.none,
    this.seed = 0,
  }) : points = points ?? [];

  final BrushKind brush;

  /// ARGB.
  final int color;
  final double size, opacity;
  final List<StrokePoint> points;

  /// Coloring: the area the stroke started in, when "stay inside" is on.
  final String? clipRegion;
  final Symmetry symmetry;

  /// Fixed randomness for textured brushes, so a replay looks the same.
  final int seed;

  Map<String, Object?> toJson() => {
        'b': brush.name,
        'c': color,
        's': _r(size),
        'o': _r(opacity),
        if (clipRegion != null) 'clip': clipRegion,
        if (symmetry != Symmetry.none) 'sym': symmetry.name,
        'seed': seed,
        // Flat list x,y,p — small and quick to read back.
        'pts': [for (final q in points) ...[_r(q.x), _r(q.y), _r(q.p)]],
      };

  static Stroke fromJson(Map<String, Object?> j) {
    final flat = (j['pts'] as List).cast<num>();
    return Stroke(
      brush: BrushKind.values.byName(j['b'] as String),
      color: j['c'] as int,
      size: (j['s'] as num).toDouble(),
      opacity: (j['o'] as num).toDouble(),
      clipRegion: j['clip'] as String?,
      symmetry: j['sym'] == null ? Symmetry.none : Symmetry.values.byName(j['sym'] as String),
      seed: (j['seed'] as int?) ?? 0,
      points: [
        for (var i = 0; i + 2 < flat.length; i += 3) StrokePoint(flat[i].toDouble(), flat[i + 1].toDouble(), flat[i + 2].toDouble()),
      ],
    );
  }
}

/// How an area is filled: one colour, or a soft top-to-bottom blend of two.
class Fill {
  const Fill(this.color, [this.color2]);
  final int color;
  final int? color2;
  bool get isGradient => color2 != null;

  @override
  bool operator ==(Object other) => other is Fill && other.color == color && other.color2 == color2;
  @override
  int get hashCode => Object.hash(color, color2);

  Object toJson() => color2 == null ? color : [color, color2];
  static Fill? fromJson(Object? j) => switch (j) {
        int c => Fill(c),
        [int a, int b] => Fill(a, b),
        _ => null,
      };
}

sealed class CanvasOp {
  const CanvasOp();
  Map<String, Object?> toJson();

  static CanvasOp fromJson(Map<String, Object?> j) => switch (j['op']) {
        'stroke' => StrokeOp(Stroke.fromJson((j['stroke'] as Map).cast())),
        'fill' => FillOp({for (final e in (j['areas'] as Map).entries) e.key as String: Fill.fromJson(e.value)}, magic: j['magic'] == true),
        'flood' => FloodOp((j['x'] as num).toDouble(), (j['y'] as num).toDouble(), j['c'] as int),
        'clear' => const ClearOp(),
        _ => throw FormatException('unknown step ${j['op']}'),
      };
}

class StrokeOp extends CanvasOp {
  const StrokeOp(this.stroke);
  final Stroke stroke;
  @override
  Map<String, Object?> toJson() => {'op': 'stroke', 'stroke': stroke.toJson()};
}

/// Coloring: set (or, with null, empty) one or more areas. Magic color is one
/// step that fills many, so a single undo takes it back.
class FillOp extends CanvasOp {
  const FillOp(this.areas, {this.magic = false});
  final Map<String, Fill?> areas;
  final bool magic;
  @override
  Map<String, Object?> toJson() => {
        'op': 'fill',
        'areas': {for (final e in areas.entries) e.key: e.value?.toJson()},
        if (magic) 'magic': true,
      };
}

/// Free painting: the paint bucket, poured at a point.
class FloodOp extends CanvasOp {
  const FloodOp(this.x, this.y, this.color);
  final double x, y;
  final int color;
  @override
  Map<String, Object?> toJson() => {'op': 'flood', 'x': _r(x), 'y': _r(y), 'c': color};
}

/// Clear the page. It is a step like any other, so it can be undone.
class ClearOp extends CanvasOp {
  const ClearOp();
  @override
  Map<String, Object?> toJson() => {'op': 'clear'};
}

/// The whole document, with undo and redo.
class CanvasDoc {
  CanvasDoc({List<CanvasOp>? ops, int? cursor, this.undoCount = 0}) : _ops = ops ?? [] {
    _cursor = cursor ?? _ops.length;
    _recount();
  }

  final List<CanvasOp> _ops;
  late int _cursor;

  /// Taken from the session, for the metrics.
  int undoCount;
  int _version = 0;
  Map<String, Fill> _fills = const {};

  List<CanvasOp> get ops => List.unmodifiable(_ops);
  int get cursor => _cursor;

  /// Changes whenever the picture does; renderers use it to know when to redraw.
  int get version => _version;

  /// Steps that are done (not undone).
  Iterable<CanvasOp> get done => _ops.take(_cursor);

  /// Steps after the last Clear: the ones that make the current picture.
  List<CanvasOp> get visible {
    final d = done.toList();
    final i = d.lastIndexWhere((o) => o is ClearOp);
    return i < 0 ? d : d.sublist(i + 1);
  }

  /// The visible picture is empty (nothing done, or cleared).
  bool get isBlank => visible.isEmpty;

  bool get canUndo => _cursor > 0;
  bool get canRedo => _cursor < _ops.length;

  void add(CanvasOp op) {
    if (op is ClearOp && isBlank) return;
    _ops.removeRange(_cursor, _ops.length);
    _ops.add(op);
    _cursor++;
    _recount();
  }

  bool undo() {
    if (!canUndo) return false;
    _cursor--;
    undoCount++;
    _recount();
    return true;
  }

  bool redo() {
    if (!canRedo) return false;
    _cursor++;
    _recount();
    return true;
  }

  /// Current area fills (coloring), after every visible step.
  Map<String, Fill> get fills => _fills;

  void _recount() {
    _version++;
    final f = <String, Fill>{};
    for (final op in visible) {
      if (op is FillOp) {
        for (final e in op.areas.entries) {
          if (e.value == null) {
            f.remove(e.key);
          } else {
            f[e.key] = e.value!;
          }
        }
      }
    }
    _fills = Map.unmodifiable(f);
  }

  // ---- numbers for the session metrics (never the picture itself) ----

  int get strokeCount => done.whereType<StrokeOp>().length;
  int get fillCount => done.fold(0, (n, o) => n + (o is FillOp ? o.areas.values.where((v) => v != null).length : o is FloodOp ? 1 : 0));

  /// Distinct colours that are in the picture now.
  Set<int> get colorsUsed => {
        for (final op in visible)
          ...switch (op) {
            StrokeOp(:final stroke) when stroke.brush != BrushKind.eraser => [stroke.color],
            FillOp(:final areas) => [
                for (final f in areas.values)
                  if (f != null) ...[f.color, if (f.color2 != null) f.color2!],
              ],
            FloodOp(:final color) => [color],
            _ => const <int>[],
          },
      };

  Map<String, Object?> toJson() => {
        'v': 1,
        'cursor': _cursor,
        'undo': undoCount,
        'ops': [for (final o in _ops) o.toJson()],
      };

  static CanvasDoc fromJson(Map<String, Object?> j) {
    final ops = [for (final o in (j['ops'] as List? ?? const [])) CanvasOp.fromJson((o as Map).cast())];
    final cursor = ((j['cursor'] as int?) ?? ops.length).clamp(0, ops.length);
    return CanvasDoc(ops: ops, cursor: cursor, undoCount: (j['undo'] as int?) ?? 0);
  }
}

double _r(double v) => (v * 100).roundToDouble() / 100;
