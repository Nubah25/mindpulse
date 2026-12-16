// Free Painting: nine brushes, size and opacity, palettes and a full colour
// picker, eyedropper, eraser, paint bucket, undo/redo, clear, zoom/pan,
// symmetry, smoothing, pen pressure, palm rejection, papers, and auto-save.

import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../common/artworks.dart';
import '../../common/shell.dart';
import '../../core.dart';
import 'art.dart';
import 'brushes.dart';
import 'canvas_view.dart';
import 'document.dart';
import 'editor_common.dart';
import 'palettes.dart';
import 'raster.dart';
import 'tools_ui.dart';

enum PaintTool { brush, eraser, bucket, eyedropper }

const paperNames = <PaperKind, (String, String)>{
  PaperKind.white: ('White', 'সাদা'),
  PaperKind.cream: ('Cream', 'ক্রিম'),
  PaperKind.grid: ('Grid', 'ছক'),
  PaperKind.dots: ('Dots', 'বিন্দু'),
  PaperKind.lined: ('Lined', 'লাইন টানা'),
  PaperKind.pink: ('Soft pink', 'হালকা গোলাপি'),
  PaperKind.mint: ('Mint', 'পুদিনা সবুজ'),
  PaperKind.night: ('Night', 'রাত'),
};

const symmetryNames = <Symmetry, (String, String)>{
  Symmetry.none: ('Symmetry off', 'প্রতিসাম্য বন্ধ'),
  Symmetry.mirror: ('Mirror left and right', 'বাঁ-ডান আয়না'),
  Symmetry.radial4: ('4-way symmetry', '৪ দিকে প্রতিসাম্য'),
  Symmetry.radial6: ('6-way symmetry', '৬ দিকে প্রতিসাম্য'),
  Symmetry.radial8: ('8-way symmetry', '৮ দিকে প্রতিসাম্য'),
};

class PaintingScreen extends StatefulWidget {
  const PaintingScreen({super.key, required this.ctx, required this.shell, required this.store, required this.onClose, this.artwork, this.palette = 'default'});

  final GameContext ctx;
  final ShellController shell;
  final ArtworkStore store;
  final Artwork? artwork;
  final String palette;
  final void Function(GameResult result) onClose;

  static const docSize = Size(1000, 1000);

  @override
  State<PaintingScreen> createState() => PaintingScreenState();
}

class PaintingScreenState extends State<PaintingScreen> {
  late CanvasDoc doc;
  late final PaintLayer layer = PaintLayer(docSize: PaintingScreen.docSize, scale: 1);
  late final ArtworkSaver saver;
  late final CanvasSessionInfo info;
  final view = CanvasController();
  final repaint = ValueNotifier(0);

  PaintTool tool = PaintTool.brush;
  BrushKind brush = BrushKind.ink;
  late String paletteId = widget.palette;
  int color = 0xFF3E6FD8;
  double size = 12, eraserSize = 40, opacity = 1, smoothing = 0.5;
  Symmetry symmetry = Symmetry.none;
  PaperKind paper = PaperKind.white;
  List<int> recent = [];
  Stroke? live;
  List<Offset> _raw = [];
  Toast? toast;
  Timer? _toastTimer;
  bool busy = false;

  GameContext get c => widget.ctx;
  Size get docSize => PaintingScreen.docSize;

  @override
  void initState() {
    super.initState();
    final st = widget.artwork?.state;
    doc = st?['doc'] is Map ? CanvasDoc.fromJson(Map<String, Object?>.from(st!['doc'] as Map)) : CanvasDoc();
    if (st?['paper'] is String) paper = PaperKind.values.asNameMap()[st!['paper']] ?? PaperKind.white;
    if (st?['palette'] is String) paletteId = st!['palette'] as String;
    if (st?['recent'] is List) recent = [for (final v in st!['recent'] as List) if (v is int) v];
    info = CanvasSessionInfo(mode: 'free', palette: paletteId);
    saver = ArtworkSaver(
      store: widget.store,
      existing: widget.artwork?.meta,
      render: (px) => renderPng(docSize: docSize, size: px, paint: _paintAll),
      state: () => {'v': 1, 'doc': doc.toJson(), 'paper': paper.name, 'palette': paletteId, 'recent': recent},
      makeMeta: (prev, thumb) {
        final now = DateTime.now();
        return ArtworkMeta(
          id: prev?.id ?? newArtworkId(),
          mode: 'free',
          title: prev?.title ?? c.t('Painting', 'ছবি আঁকা'),
          createdAt: prev?.createdAt ?? now,
          updatedAt: now,
          thumb: thumb,
          synced: prev?.synced ?? false,
        );
      },
    );
    saver.startAuto(() => doc);
    _resync();
    widget.shell.setPartial(() => info.result(doc));
    widget.shell.paused.addListener(_onPause);
  }

  /// Pausing comes before leaving (and before the app goes to the background): save now.
  void _onPause() {
    if (widget.shell.paused.value && !doc.isBlank && !saver.isSaved(doc)) saver.save(doc);
  }

  @override
  void dispose() {
    widget.shell.paused.removeListener(_onPause);
    saver.dispose();
    // Leaving without a pause first (e.g. Emergency Support takes over): save the picture, then let the layer go.
    final last = doc.isBlank || saver.isSaved(doc) ? null : saver.save(doc);
    if (last == null) {
      layer.dispose();
    } else {
      last.whenComplete(layer.dispose);
    }
    view.dispose();
    repaint.dispose();
    _toastTimer?.cancel();
    super.dispose();
  }

  Future<void> _resync() async {
    await layer.sync(doc);
    if (mounted) {
      repaint.value++;
      setState(() => busy = false);
    }
  }

  void _changed() {
    setState(() {});
    _resync();
  }

  void _say(Toast t) {
    _toastTimer?.cancel();
    setState(() => toast = t);
    _toastTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => toast = null);
    });
  }

  // ---- touches ----

  void _strokeStart(StrokePoint p) {
    final eraser = tool == PaintTool.eraser;
    _raw = [p.offset];
    live = Stroke(
      brush: eraser ? BrushKind.eraser : brush,
      color: color,
      size: eraser ? eraserSize : size,
      opacity: eraser ? 1 : opacity,
      symmetry: symmetry,
      seed: Random().nextInt(1 << 30),
      points: [p],
    );
    repaint.value++;
  }

  void _strokeUpdate(StrokePoint p) {
    final s = live;
    if (s == null) return;
    _raw.add(p.offset);
    // Smooth as you go: the last few points settle, the newest follows the finger.
    final sm = smoothPoints(_raw, smoothing);
    s.points
      ..clear()
      ..addAll([for (var i = 0; i < sm.length; i++) StrokePoint(sm[i].dx, sm[i].dy, i < s.points.length ? s.points[i].p : p.p)]);
    repaint.value++;
  }

  void _strokeEnd() {
    final s = live;
    live = null;
    if (s == null) return;
    doc.add(StrokeOp(s));
    if (s.brush != BrushKind.eraser) recent = pushRecent(recent, s.color);
    _changed();
  }

  void _strokeCancel() {
    live = null;
    repaint.value++;
  }

  Future<void> _tap(Offset p) async {
    if (p.dx < 0 || p.dy < 0 || p.dx >= docSize.width || p.dy >= docSize.height) return;
    if (tool == PaintTool.bucket) {
      setState(() => busy = true);
      doc.add(FloodOp(p.dx, p.dy, color));
      widget.shell.sound.play('fx_pop');
      recent = pushRecent(recent, color);
      _changed();
    } else if (tool == PaintTool.eyedropper) {
      final picked = await layer.colorAt(p) ?? _paperColor;
      if (!mounted) return;
      setState(() {
        color = picked;
        recent = pushRecent(recent, picked);
        tool = PaintTool.brush;
      });
      _say(Toast(c.t('Picked ${colorName(picked)}.', '${colorName(picked)} রং নেওয়া হলো।')));
    }
  }

  int get _paperColor => switch (paper) {
        PaperKind.cream => 0xFFFBF5E6,
        PaperKind.night => 0xFF1B2238,
        PaperKind.pink => 0xFFFCE8EE,
        PaperKind.mint => 0xFFE6F5EE,
        _ => 0xFFFFFFFF,
      };

  // ---- painting ----

  void _paintAll(Canvas cv) {
    paintPaper(cv, docSize, paper);
    final img = layer.image;
    if (img != null) cv.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), Offset.zero & docSize, Paint()..filterQuality = FilterQuality.medium);
  }

  void _paint(Canvas cv, Size size) {
    paintPaper(cv, size, paper);
    final img = layer.image;
    cv.saveLayer(Offset.zero & size, Paint());
    if (img != null) cv.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), Offset.zero & size, Paint()..filterQuality = FilterQuality.medium);
    if (live != null) layer.drawStroke(cv, live!);
    cv.restore();
    if (symmetry != Symmetry.none) {
      // Faint guides so the mirror lines are easy to see.
      final g = Paint()
        ..color = const Color(0x332F6F6A)
        ..strokeWidth = 2;
      final ctr = Offset(size.width / 2, size.height / 2);
      final n = symmetry == Symmetry.mirror ? 1 : symmetryCopies(symmetry);
      for (var i = 0; i < n; i++) {
        final a = symmetry == Symmetry.mirror ? pi / 2 : pi * i / n;
        final d = Offset(cos(a), sin(a)) * size.width;
        cv.drawLine(ctr - d, ctr + d, g);
      }
    }
  }

  // ---- actions ----

  void _undo() {
    if (doc.undo()) _changed();
  }

  void _redo() {
    if (doc.redo()) _changed();
  }

  void _clear() {
    if (doc.isBlank) return;
    doc.add(const ClearOp());
    _changed();
    _say(Toast(c.t('Page cleared.', 'পাতা পরিষ্কার হয়েছে।'), action: c.t('Undo', 'আগের মতো'), onAction: () {
      _undo();
      setState(() => toast = null);
    }));
  }

  Future<void> _pickBrush() async {
    if (tool != PaintTool.brush) return setState(() => tool = PaintTool.brush);
    final b = await pickBrush(context, c, current: brush, color: color);
    if (b != null) setState(() => brush = b);
  }

  Future<void> _customColor() async {
    final picked = await pickColor(context, c, initial: color, recent: recent, eyedropper: true);
    if (picked == null) return;
    if (picked == eyedropperPicked) {
      setState(() => tool = PaintTool.eyedropper);
      _say(Toast(c.t('Tap the picture to take a colour.', 'রং নিতে ছবিতে ছুঁয়ে দিন।')));
      return;
    }
    _pick(picked);
  }

  void _pick(int col) => setState(() {
        color = col;
        if (tool == PaintTool.eraser || tool == PaintTool.eyedropper) tool = PaintTool.brush;
      });

  Future<void> _sizeSheet() async {
    final eraser = tool == PaintTool.eraser;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
        void both(VoidCallback f) {
          set(f);
          setState(() {});
        }

        final shown = (eraser ? eraserSize : size) * min(1.0, 48 / 100);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (eraser)
                LabeledSlider(bn: c.bn, label: c.t('Eraser', 'ইরেজার'), value: eraserSize, min: 1, max: 100, onChanged: (v) => both(() => eraserSize = v), preview: SizeDot(size: shown, color: 0xFF9AA0A6, opacity: 0.5))
              else ...[
                LabeledSlider(bn: c.bn, label: c.t('Size', 'আকার'), value: size, min: 1, max: 100, onChanged: (v) => both(() => size = v), preview: SizeDot(size: shown, color: color, opacity: opacity)),
                LabeledSlider(bn: c.bn, label: c.t('Opacity', 'ঘনত্ব'), value: opacity * 100, min: 5, max: 100, format: (v) => '${v.round()}%', onChanged: (v) => both(() => opacity = v / 100)),
                const SizedBox(height: 4),
                BrushPreview(brush: brush, color: color, size: max(2, size / 3), opacity: opacity, width: 260, height: 56),
              ],
              LabeledSlider(
                bn: c.bn,
                label: c.t('Smooth', 'মসৃণ'),
                value: smoothing * 100,
                min: 0,
                max: 100,
                format: (v) => v < 1 ? c.t('Off', 'বন্ধ') : '${v.round()}%',
                onChanged: (v) => both(() => smoothing = v / 100),
              ),
            ]),
          ),
        );
      }),
    );
  }

  Future<void> _more() async {
    final hasArt = !doc.isBlank;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(c.t('Paper', 'কাগজ'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Calm.ink)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final p in PaperKind.values)
                ChoiceChip(label: Text(c.bn ? paperNames[p]!.$2 : paperNames[p]!.$1), selected: p == paper, onSelected: (_) => Navigator.pop(ctx, 'paper:${p.name}')),
            ]),
            const SizedBox(height: 12),
            ListTile(leading: const Icon(Icons.photo_library_outlined), title: Text(c.t('Save to Gallery', 'গ্যালারিতে রাখুন')), enabled: hasArt, onTap: () => Navigator.pop(ctx, 'save')),
            if (c.host.onExportImage != null) ListTile(leading: const Icon(Icons.download_rounded), title: Text(c.t('Export PNG', 'PNG হিসেবে রাখুন')), enabled: hasArt, onTap: () => Navigator.pop(ctx, 'export')),
            if (c.host.onAddToSafeBox != null) ListTile(leading: const Icon(Icons.lock_outline_rounded), title: Text(c.t('Add to Safe Box', 'সেফ বক্সে রাখুন')), enabled: hasArt, onTap: () => Navigator.pop(ctx, 'safebox')),
            if (c.host.onSetWallpaper != null) ListTile(leading: const Icon(Icons.wallpaper_rounded), title: Text(c.t('Set as wallpaper', 'ওয়ালপেপার করুন')), enabled: hasArt, onTap: () => Navigator.pop(ctx, 'wallpaper')),
            ListTile(leading: const Icon(Icons.layers_clear_outlined), title: Text(c.t('Clear the page', 'পাতা পরিষ্কার করুন')), subtitle: Text(c.t('You can undo this.', 'এটি ফিরিয়ে আনা যায়।')), enabled: hasArt, onTap: () => Navigator.pop(ctx, 'clear')),
          ]),
        ),
      ),
    );
    if (choice == null) return;
    if (choice.startsWith('paper:')) {
      setState(() => paper = PaperKind.values.byName(choice.substring(6)));
      repaint.value++;
      return;
    }
    switch (choice) {
      case 'save':
        await saver.save(doc);
        info.saved = true;
        widget.shell.sound.play('fx_tap');
        _say(Toast(c.t('Saved to My Gallery.', 'আমার গ্যালারিতে রাখা হয়েছে।')));
      case 'export':
        final ok = await c.host.onExportImage!(await _png(), exportName(c.t('painting', 'painting'), DateTime.now()));
        if (ok) info.exported = true;
        _say(Toast(ok ? c.t('Picture saved as an image.', 'ছবিটি ইমেজ হিসেবে রাখা হয়েছে।') : c.t("Couldn't save the image. Please try again.", 'ইমেজ রাখা গেল না। আবার চেষ্টা করুন।')));
      case 'safebox':
        final ok = await c.host.onAddToSafeBox!(await _png(), c.t('My painting', 'আমার আঁকা ছবি'));
        _say(Toast(ok ? c.t('Added to your Safe Box.', 'আপনার সেফ বক্সে রাখা হয়েছে।') : c.t("Couldn't add it to the Safe Box.", 'সেফ বক্সে রাখা গেল না।')));
      case 'wallpaper':
        final ok = await c.host.onSetWallpaper!(await _png());
        _say(Toast(ok ? c.t('Set as your wallpaper.', 'ওয়ালপেপার হিসেবে বসানো হয়েছে।') : c.t("Couldn't set the wallpaper.", 'ওয়ালপেপার বসানো গেল না।')));
      case 'clear':
        _clear();
    }
  }

  Future<Uint8List> _png() => renderPng(docSize: docSize, size: 1600, paint: _paintAll);

  Future<void> leave() async {
    if (!doc.isBlank) {
      await saver.save(doc);
      info.saved = true;
    }
    widget.onClose(info.result(doc));
  }

  void _cycleSymmetry() => setState(() {
        symmetry = Symmetry.values[(symmetry.index + 1) % Symmetry.values.length];
        repaint.value++;
      });

  // ---- layout ----

  @override
  Widget build(BuildContext context) {
    final drawing = tool == PaintTool.brush || tool == PaintTool.eraser;
    return Stack(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _topRow(),
        Expanded(
          child: CanvasView(
            docSize: docSize,
            controller: view,
            repaint: repaint,
            painter: _paint,
            semanticsLabel: c.t('Painting page. ${doc.strokeCount} strokes.', 'আঁকার পাতা। ${doc.strokeCount}টি টান।'),
            onTap: drawing ? null : _tap,
            onStrokeStart: drawing ? _strokeStart : null,
            onStrokeUpdate: _strokeUpdate,
            onStrokeEnd: _strokeEnd,
            onStrokeCancel: _strokeCancel,
          ),
        ),
        _toolRow(),
        _paletteRow(),
      ]),
      if (busy) const Positioned(top: 60, right: 16, child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Calm.sage))),
      if (toast != null) Positioned(left: 12, right: 12, top: 60, child: Center(child: ToastBar(toast!))),
    ]);
  }

  Widget _topRow() => Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
        child: Row(children: [
          ToolButton(icon: Icons.grid_view_rounded, label: c.t('Back to MoodCanvas', 'মুডক্যানভাসে ফিরুন'), onTap: leave),
          const SizedBox(width: 4),
          Expanded(child: Text(c.t('Free painting', 'মুক্ত আঁকা'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Calm.ink))),
          ToolButton(icon: Icons.undo_rounded, label: c.t('Undo', 'আগের মতো'), onTap: doc.canUndo ? _undo : null),
          ToolButton(icon: Icons.redo_rounded, label: c.t('Redo', 'আবার করুন'), onTap: doc.canRedo ? _redo : null),
          ToolButton(
            icon: symmetry == Symmetry.none ? Icons.flip_outlined : Icons.flare_rounded,
            label: c.bn ? symmetryNames[symmetry]!.$2 : symmetryNames[symmetry]!.$1,
            selected: symmetry != Symmetry.none,
            onTap: _cycleSymmetry,
          ),
          if (view.zoom > 1) ToolButton(icon: Icons.fit_screen_rounded, label: c.t('Fit to screen', 'পর্দায় মানিয়ে নিন'), onTap: () => setState(view.reset)),
          ToolButton(icon: Icons.more_horiz_rounded, label: c.t('More: paper, save, export, clear', 'আরও: কাগজ, রাখা, এক্সপোর্ট, পরিষ্কার'), onTap: _more),
        ]),
      );

  Widget _toolRow() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Row(children: [
          ToolButton(
            icon: Icons.brush_rounded,
            label: c.t('Brush: ${brushNames[brush]!.$1}', 'ব্রাশ: ${brushNames[brush]!.$2}'),
            selected: tool == PaintTool.brush,
            onTap: _pickBrush,
          ),
          ToolButton(icon: Icons.auto_fix_normal_rounded, label: c.t('Eraser', 'ইরেজার'), selected: tool == PaintTool.eraser, onTap: () => setState(() => tool = PaintTool.eraser)),
          ToolButton(icon: Icons.format_color_fill_rounded, label: c.t('Paint bucket', 'রঙের বালতি'), selected: tool == PaintTool.bucket, onTap: () => setState(() => tool = PaintTool.bucket)),
          ToolButton(icon: Icons.colorize_rounded, label: c.t('Eyedropper', 'আইড্রপার'), selected: tool == PaintTool.eyedropper, onTap: () => setState(() => tool = PaintTool.eyedropper)),
          ToolButton(
            icon: Icons.line_weight_rounded,
            label: tool == PaintTool.eraser ? c.t('Eraser size ${eraserSize.round()}', 'ইরেজারের আকার ${eraserSize.round()}') : c.t('Size ${size.round()}, opacity ${(opacity * 100).round()}%', 'আকার ${size.round()}, ঘনত্ব ${(opacity * 100).round()}%'),
            onTap: _sizeSheet,
            child: SizeDot(size: max(4, min(30, (tool == PaintTool.eraser ? eraserSize : size) * 0.3)), color: tool == PaintTool.eraser ? 0xFF9AA0A6 : color, opacity: tool == PaintTool.eraser ? 0.6 : max(0.25, opacity), box: 32),
          ),
          ToolButton(icon: Icons.palette_outlined, label: c.t('Palettes', 'রংমালা'), onTap: _palettes),
        ]),
      );

  Future<void> _palettes() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          for (final p in [defaultPalette, ...moodPalettes])
            ListTile(
              selected: p.id == paletteId,
              title: Text(p.name),
              subtitle: Row(children: [for (final col in p.colors.take(12)) Expanded(child: Container(height: 18, color: Color(col)))]),
              onTap: () => Navigator.pop(ctx, p.id),
            ),
        ]),
      ),
    );
    if (picked != null) {
      setState(() {
        paletteId = picked;
        info.palette = picked;
      });
    }
  }

  Widget _paletteRow() {
    final p = paletteById(paletteId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: PaletteRow(
        ctx: c,
        colors: [...recent.where((r) => !p.colors.contains(r)), ...p.colors],
        selected: tool == PaintTool.eraser ? null : color,
        onPick: _pick,
        leading: [
          Swatch(color: color, selected: false, size: 44, label: c.t('Current colour ${colorName(color)}. Open the colour picker', 'এখনকার রং ${colorName(color)}। রং বাছাই খুলুন'), onTap: _customColor),
          const VerticalDivider(width: 12, indent: 12, endIndent: 12),
        ],
      ),
    );
  }
}
