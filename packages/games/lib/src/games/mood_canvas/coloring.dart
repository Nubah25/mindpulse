// Mood Coloring: tap an area to fill it (with a soft ripple), or paint with a
// brush that stays inside the area where the stroke began. Two-colour blends,
// "Suggest colors", "Magic color", a progress ring, auto-save, and a gentle
// finished screen.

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
import 'catalog.dart';
import 'document.dart';
import 'editor_common.dart';
import 'palettes.dart';
import 'svg.dart';
import 'tools_ui.dart';

enum ColorTool { fill, brush, eraser }

class ColoringScreen extends StatefulWidget {
  const ColoringScreen({
    super.key,
    required this.ctx,
    required this.shell,
    required this.store,
    required this.entry,
    required this.design,
    required this.onClose,
    required this.onColorAnother,
    this.artwork,
    this.palette = 'calm',
    this.onSaved,
  });

  final GameContext ctx;
  final ShellController shell;
  final ArtworkStore store;
  final DesignEntry entry;
  final Design design;
  final Artwork? artwork;
  final String palette;

  /// Each time the picture is saved.
  final void Function(ArtworkMeta meta)? onSaved;

  /// Back to the MoodCanvas home (the session is logged by the parent).
  final void Function(GameResult result) onClose;
  final void Function(GameResult result) onColorAnother;

  @override
  State<ColoringScreen> createState() => ColoringScreenState();
}

class ColoringScreenState extends State<ColoringScreen> with TickerProviderStateMixin {
  late CanvasDoc doc;
  late final PaintLayer layer;
  late final ArtworkSaver saver;
  late final CanvasSessionInfo info;
  final view = CanvasController();
  final repaint = ValueNotifier(0);

  ColorTool tool = ColorTool.fill;
  late String paletteId = widget.palette;
  late int color = paletteById(paletteId).colors.first;
  int color2 = 0xFFFFFFFF;
  bool blend = false;
  bool editingSecond = false;
  bool stayInside = true;
  BrushKind brush = BrushKind.marker;
  double size = 16; // slider 1–100
  double opacity = 1;
  List<int> recent = [];
  Stroke? live;
  bool finished = false;
  Toast? toast;
  Timer? _toastTimer;

  // The fill ripple.
  late final AnimationController ripple = AnimationController(vsync: this, duration: const Duration(milliseconds: 380))..addListener(() => repaint.value++);
  String? rippleArea;
  Offset ripplePoint = Offset.zero;
  Fill? rippleBefore;

  // The finished screen's sparkle.
  late final AnimationController sparkle = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  GameContext get c => widget.ctx;
  Design get d => widget.design;
  Size get docSize => Size(d.viewBox.width, d.viewBox.height);

  double get progress => coloredShare(d, doc.fills.keys.toSet());

  @override
  void initState() {
    super.initState();
    final st = widget.artwork?.state;
    doc = st?['doc'] is Map ? CanvasDoc.fromJson(Map<String, Object?>.from(st!['doc'] as Map)) : CanvasDoc();
    if (st?['palette'] is String) paletteId = st!['palette'] as String;
    if (st?['recent'] is List) recent = [for (final v in st!['recent'] as List) if (v is int) v];
    final regions = {for (final r in d.regions) r.id: r.path};
    layer = PaintLayer(docSize: docSize, scale: 2, clipFor: (id) => regions[id]);
    info = CanvasSessionInfo(mode: 'coloring', designId: widget.entry.id, category: widget.entry.category, difficulty: widget.entry.difficulty, palette: paletteId);
    saver = ArtworkSaver(
      onSaved: widget.onSaved,
      store: widget.store,
      existing: widget.artwork?.meta,
      render: (px) => renderPng(docSize: docSize, size: px, paint: (cv) => paintColoringPage(cv, d, doc, layer)),
      state: () => {'v': 1, 'doc': doc.toJson(), 'palette': paletteId, 'recent': recent},
      makeMeta: (prev, thumb) {
        final now = DateTime.now();
        return ArtworkMeta(
          id: prev?.id ?? newArtworkId(),
          mode: 'coloring',
          title: widget.entry.title,
          createdAt: prev?.createdAt ?? now,
          updatedAt: now,
          designId: widget.entry.id,
          category: widget.entry.category,
          difficulty: widget.entry.difficulty,
          completed: finished || (prev?.completed ?? false),
          progress: progress,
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
    ripple.dispose();
    sparkle.dispose();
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
    if (mounted) repaint.value++;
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

  Fill get _currentFill => blend ? Fill(color, color2) : Fill(color);

  // ---- touches ----

  void _tap(Offset p) {
    final r = d.regionAt(p);
    if (r == null) return;
    if (tool == ColorTool.eraser) {
      if (!doc.fills.containsKey(r.id)) return;
      _fill(r.id, null, p);
      return;
    }
    if (doc.fills[r.id] == _currentFill) return;
    _fill(r.id, _currentFill, p);
  }

  void _fill(String id, Fill? f, Offset p) {
    final before = doc.fills[id];
    doc.add(FillOp({id: f}));
    rippleArea = f == null ? null : id;
    rippleBefore = before;
    ripplePoint = p;
    if (f != null && !MediaQuery.disableAnimationsOf(context)) ripple.forward(from: 0); // reduce motion: the colour just appears
    widget.shell.sound.play('fx_pop');
    widget.shell.haptics.tick();
    if (f != null) recent = pushRecent(recent, f.color);
    _changed();
  }

  void _strokeStart(StrokePoint p) {
    final area = stayInside ? d.regionAt(p.offset)?.id : null;
    final eraser = tool == ColorTool.eraser;
    live = Stroke(
      brush: eraser ? BrushKind.eraser : brush,
      color: color,
      size: max(1, size * (docSize.width / 1000) * 2.5),
      opacity: eraser ? 1 : opacity,
      clipRegion: area,
      seed: Random().nextInt(1 << 30),
      points: [p],
    );
    repaint.value++;
  }

  void _strokeUpdate(StrokePoint p) {
    live?.points.add(p);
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

  // ---- painting the page ----

  void _paint(Canvas cv, Size size) {
    cv.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final fills = rippleArea != null && ripple.isAnimating ? ({...doc.fills}..[rippleArea!] = rippleBefore ?? const Fill(0xFFFFFFFF)) : doc.fills;
    if (rippleBefore == null && rippleArea != null && ripple.isAnimating) fills.remove(rippleArea);
    paintFills(cv, d, fills);
    if (rippleArea != null && ripple.isAnimating) {
      final region = d.regions.firstWhere((r) => r.id == rippleArea);
      final t = Curves.easeOutCubic.transform(ripple.value);
      cv.save();
      cv.clipPath(region.path);
      cv.clipPath(Path()..addOval(Rect.fromCircle(center: ripplePoint, radius: max(1, farCorner(region.bounds, ripplePoint) * t))));
      paintFills(cv, Design(viewBox: d.viewBox, regions: [region], lines: const [], texts: const [], title: '', category: '', difficulty: '', lineWidth: d.lineWidth), {region.id: doc.fills[region.id] ?? const Fill(0xFFFFFFFF)});
      cv.restore();
    }
    final img = layer.image;
    if (img != null || live != null) {
      cv.saveLayer(Offset.zero & size, Paint());
      if (img != null) cv.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), Offset.zero & size, Paint()..filterQuality = FilterQuality.medium);
      if (live != null) layer.drawStroke(cv, live!);
      cv.restore();
    }
    paintLineArt(cv, d);
  }

  // ---- actions ----

  void _undo() {
    if (doc.undo()) _changed();
  }

  void _redo() {
    if (doc.redo()) _changed();
  }

  void _magic() {
    final fills = magicFills(d, paletteById(paletteId), doc.fills, seed: Random().nextInt(1 << 30));
    if (fills.isEmpty) {
      _say(Toast(c.t('Every area already has colour.', 'সব জায়গায় রং আছে।')));
      return;
    }
    doc.add(FillOp(fills, magic: true));
    widget.shell.sound.play('fx_shimmer');
    _changed();
    _say(Toast(c.t('Magic colour filled ${fills.length} areas.', 'ম্যাজিক রং ${fills.length}টি জায়গা ভরেছে।'), action: c.t('Undo', 'আগের মতো'), onAction: () {
      _undo();
      setState(() => toast = null);
    }));
  }

  Future<void> _suggest() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          Text(c.t('Colours that suit this page', 'এই ছবির সাথে মানানসই রং'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Calm.ink)),
          const SizedBox(height: 8),
          for (final p in [...suggestedPalettes(widget.entry.category), ...moodPalettes.where((m) => !suggestedPalettes(widget.entry.category).contains(m))])
            _paletteTile(ctx, p),
        ]),
      ),
    );
    if (picked == null) return;
    setState(() {
      paletteId = picked;
      info.palette = picked;
      color = paletteById(picked).colors.first;
    });
  }

  Widget _paletteTile(BuildContext ctx, Palette p) => Semantics(
        button: true,
        selected: p.id == paletteId,
        label: c.t('${p.name} palette', '${p.name} রংমালা'),
        onTap: () => Navigator.pop(ctx, p.id),
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.pop(ctx, p.id),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: p.id == paletteId ? Calm.sage : Calm.sageLight, width: p.id == paletteId ? 3 : 1.5)),
            child: Row(children: [
              SizedBox(width: 90, child: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700, color: Calm.ink))),
              for (final col in p.colors) Expanded(child: Container(height: 28, color: Color(col))),
            ]),
          ),
        ),
      );

  Future<void> _customColor() async {
    final picked = await pickColor(context, c, initial: editingSecond ? color2 : color, recent: recent);
    if (picked == null || picked == eyedropperPicked) return;
    _pick(picked);
  }

  void _pick(int col) => setState(() {
        if (blend && editingSecond) {
          color2 = col;
        } else {
          color = col;
        }
        if (tool == ColorTool.eraser) tool = ColorTool.fill;
      });

  Future<void> _brushSettings() async {
    final b = await pickBrush(context, c, current: brush, color: color);
    if (b != null) setState(() => brush = b);
  }

  Future<void> _sizeSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
        void both(VoidCallback f) {
          set(f);
          setState(() {});
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              LabeledSlider(bn: c.bn, label: c.t('Size', 'আকার'), value: size, min: 1, max: 100, onChanged: (v) => both(() => size = v), preview: SizeDot(size: size * 0.5, color: color, opacity: opacity)),
              LabeledSlider(bn: c.bn, label: c.t('Opacity', 'ঘনত্ব'), value: opacity * 100, min: 5, max: 100, format: (v) => '${v.round()}%', onChanged: (v) => both(() => opacity = v / 100)),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(c.t('Stay inside the area', 'জায়গার ভেতরে থাকুন')),
                subtitle: Text(c.t('The brush colours only the area where the stroke starts.', 'যেখানে টান শুরু, ব্রাশ শুধু সেই জায়গায় রং করে।')),
                value: stayInside,
                onChanged: (v) => both(() => stayInside = v),
              ),
            ]),
          ),
        );
      }),
    );
  }

  Future<void> leave() async {
    if (!doc.isBlank) await saver.save(doc);
    widget.onClose(info.result(doc));
  }

  Future<void> _finish() async {
    finished = true;
    info.completed = progress >= 0.999;
    if (!MediaQuery.disableAnimationsOf(context)) sparkle.forward(from: 0);
    widget.shell.sound.play('fx_sparkle');
    widget.shell.haptics.bump();
    setState(() {});
    await saver.save(doc);
  }

  Future<Uint8List> _png() => renderPng(docSize: docSize, size: 1600, paint: (cv) => paintColoringPage(cv, d, doc, layer));

  Future<void> _saveToGallery() async {
    await saver.save(doc);
    info.saved = true;
    widget.shell.sound.play('fx_tap');
    _say(Toast(c.t('Saved to My Gallery.', 'আমার গ্যালারিতে রাখা হয়েছে।')));
  }

  Future<void> _export() async {
    final h = c.host.onExportImage;
    if (h == null) return;
    final ok = await h(await _png(), exportName(widget.entry.title, DateTime.now()));
    if (ok) info.exported = true;
    if (mounted) _say(Toast(ok ? c.t('Picture saved as an image.', 'ছবিটি ইমেজ হিসেবে রাখা হয়েছে।') : c.t("Couldn't save the image. Please try again.", 'ইমেজ রাখা গেল না। আবার চেষ্টা করুন।')));
  }

  Future<void> _safeBox() async {
    final h = c.host.onAddToSafeBox;
    if (h == null) return;
    final ok = await h(await _png(), widget.entry.title);
    if (mounted) _say(Toast(ok ? c.t('Added to your Safe Box.', 'আপনার সেফ বক্সে রাখা হয়েছে।') : c.t("Couldn't add it to the Safe Box.", 'সেফ বক্সে রাখা গেল না।')));
  }

  Future<void> _wallpaper() async {
    final h = c.host.onSetWallpaper;
    if (h == null) return;
    final ok = await h(await _png());
    if (mounted) _say(Toast(ok ? c.t('Set as your wallpaper.', 'ওয়ালপেপার হিসেবে বসানো হয়েছে।') : c.t("Couldn't set the wallpaper.", 'ওয়ালপেপার বসানো গেল না।')));
  }

  Future<void> _colorAnother() async {
    await saver.save(doc);
    widget.onColorAnother(info.result(doc));
  }

  // ---- layout ----

  @override
  Widget build(BuildContext context) {
    final filled = doc.fills.length, total = d.regions.length;
    return Stack(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _topRow(filled, total),
        Expanded(
          child: CanvasView(
            docSize: docSize,
            controller: view,
            repaint: repaint,
            painter: _paint,
            semanticsLabel: c.t('Coloring page: ${widget.entry.title}. $filled of $total areas coloured.', 'রং করার ছবি: ${widget.entry.title}। $total-এর মধ্যে $filled জায়গায় রং হয়েছে।'),
            // Fill: taps. Brush: strokes (a tap leaves a dot). Eraser: a tap empties an area, a stroke rubs out brush paint.
            onTap: tool != ColorTool.brush ? _tap : null,
            onStrokeStart: tool != ColorTool.fill ? _strokeStart : null,
            onStrokeUpdate: _strokeUpdate,
            onStrokeEnd: _strokeEnd,
            onStrokeCancel: _strokeCancel,
          ),
        ),
        if (progress >= 0.999 && !finished) _allDoneBanner(),
        _toolRow(),
        _paletteRow(),
      ]),
      if (finished) Positioned.fill(child: _finishedScreen()),
      if (toast != null) Positioned(left: 12, right: 12, top: finished ? 8 : 60, // on the finished screen: above the heading, clear of the buttons
          child: Center(child: ToastBar(toast!))),
    ]);
  }

  Widget _topRow(int filled, int total) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
        child: Row(children: [
          ToolButton(icon: Icons.grid_view_rounded, label: c.t('Back to MoodCanvas', 'মুডক্যানভাসে ফিরুন'), onTap: leave),
          const SizedBox(width: 4),
          Semantics(
            label: c.t('$filled of $total areas coloured', '$total-এর মধ্যে $filled জায়গায় রং'),
            excludeSemantics: true,
            child: SizedBox(width: 34, height: 34, child: CircularProgressIndicator(value: progress, strokeWidth: 5, backgroundColor: Calm.sageLight, color: Calm.sage)),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(widget.entry.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Calm.ink))),
          ToolButton(icon: Icons.undo_rounded, label: c.t('Undo', 'আগের মতো'), onTap: doc.canUndo ? _undo : null),
          ToolButton(icon: Icons.redo_rounded, label: c.t('Redo', 'আবার করুন'), onTap: doc.canRedo ? _redo : null),
          if (view.zoom > 1) ToolButton(icon: Icons.fit_screen_rounded, label: c.t('Fit to screen', 'পর্দায় মানিয়ে নিন'), onTap: () => setState(view.reset)),
          ToolButton(icon: Icons.check_circle_outline_rounded, label: c.t('Finish', 'শেষ করুন'), onTap: doc.isBlank ? null : _finish),
        ]),
      );

  Widget _allDoneBanner() => Container(
        margin: const EdgeInsets.fromLTRB(12, 4, 12, 0),
        padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
        decoration: BoxDecoration(color: Calm.sageLight, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          Expanded(child: Text(c.t('Every area has colour. Lovely!', 'সব জায়গায় রং হয়েছে। চমৎকার!'), style: const TextStyle(fontWeight: FontWeight.w600, color: Calm.sageDeep))),
          TextButton(onPressed: _finish, child: Text(c.t("I'm done", 'শেষ'))),
        ]),
      );

  Widget _toolRow() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Row(children: [
          ToolButton(icon: Icons.format_color_fill_rounded, label: c.t('Fill: tap an area', 'ভরাট: কোনো জায়গায় ছুঁয়ে দিন'), selected: tool == ColorTool.fill, onTap: () => setState(() => tool = ColorTool.fill)),
          ToolButton(
            icon: Icons.brush_rounded,
            label: c.t('Brush: ${brushNames[brush]!.$1}', 'ব্রাশ: ${brushNames[brush]!.$2}'),
            selected: tool == ColorTool.brush,
            onTap: () => tool == ColorTool.brush ? _brushSettings() : setState(() => tool = ColorTool.brush),
          ),
          ToolButton(icon: Icons.auto_fix_normal_rounded, label: c.t('Eraser', 'ইরেজার'), selected: tool == ColorTool.eraser, onTap: () => setState(() => tool = ColorTool.eraser)),
          ToolButton(icon: Icons.tune_rounded, label: c.t('Brush size and opacity', 'ব্রাশের আকার ও ঘনত্ব'), onTap: _sizeSheet),
          ToolButton(
            icon: Icons.gradient_rounded,
            label: blend ? c.t('Blend of two colours: on', 'দুই রঙের মিশ্রণ: চালু') : c.t('Blend of two colours: off', 'দুই রঙের মিশ্রণ: বন্ধ'),
            selected: blend,
            onTap: () => setState(() {
              blend = !blend;
              editingSecond = false;
            }),
          ),
          ToolButton(icon: Icons.palette_outlined, label: c.t('Suggest colours', 'রঙের পরামর্শ'), onTap: _suggest),
          ToolButton(icon: Icons.auto_awesome_rounded, label: c.t('Magic colour: fill the empty areas', 'ম্যাজিক রং: খালি জায়গা ভরুন'), onTap: _magic),
        ]),
      );

  Widget _paletteRow() {
    final p = paletteById(paletteId);
    final colors = [...p.colors, for (final r in recent) if (!p.colors.contains(r)) r];
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: PaletteRow(
        ctx: c,
        colors: colors,
        selected: blend && editingSecond ? color2 : color,
        onPick: _pick,
        leading: [
          if (blend) ...[
            Swatch(color: color, selected: !editingSecond, label: c.t('First colour, ${colorName(color)}', 'প্রথম রং, ${colorName(color)}'), onTap: () => setState(() => editingSecond = false), size: 44),
            Swatch(color: color2, selected: editingSecond, label: c.t('Second colour, ${colorName(color2)}', 'দ্বিতীয় রং, ${colorName(color2)}'), onTap: () => setState(() => editingSecond = true), size: 44),
            Swatch(color: color, color2: color2, selected: false, label: c.t('Blend preview', 'মিশ্রণের নমুনা'), onTap: () {}, size: 32),
          ],
          ToolButton(icon: Icons.add_rounded, label: c.t('More colours', 'আরও রং'), onTap: _customColor),
          const VerticalDivider(width: 12, indent: 12, endIndent: 12),
        ],
      ),
    );
  }

  Widget _finishedScreen() {
    final canExport = c.host.onExportImage != null, canSafe = c.host.onAddToSafeBox != null, canWall = c.host.onSetWallpaper != null;
    return Container(
      color: Calm.sand,
      child: SafeArea(
        child: LayoutBuilder(builder: (context, box) {
          final pic = min(box.maxWidth - 48, box.maxHeight * 0.5);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              Semantics(header: true, child: Text(c.t('Beautiful work', 'চমৎকার কাজ'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Calm.sageDeep))),
              const SizedBox(height: 4),
              Text(c.t('You gave yourself a calm moment. Here is your picture.', 'নিজেকে একটু শান্ত সময় দিলেন। এই আপনার ছবি।'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: Calm.ink)),
              const SizedBox(height: 16),
              SizedBox(
                width: pic,
                height: pic,
                child: Stack(children: [
                  Positioned.fill(
                    child: Semantics(
                      image: true,
                      label: c.t('Your finished picture: ${widget.entry.title}', 'আপনার শেষ করা ছবি: ${widget.entry.title}'),
                      child: ClipRRect(borderRadius: BorderRadius.circular(16), child: CustomPaint(painter: _PagePainter(this))),
                    ),
                  ),
                  Positioned.fill(child: IgnorePointer(child: AnimatedBuilder(animation: sparkle, builder: (_, __) => CustomPaint(painter: _SparklePainter(sparkle.value))))),
                ]),
              ),
              const SizedBox(height: 20),
              Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
                _action(Icons.photo_library_outlined, c.t('Save to Gallery', 'গ্যালারিতে রাখুন'), _saveToGallery),
                if (canExport) _action(Icons.download_rounded, c.t('Export PNG', 'PNG হিসেবে রাখুন'), _export),
                if (canWall) _action(Icons.wallpaper_rounded, c.t('Set as wallpaper', 'ওয়ালপেপার করুন'), _wallpaper),
                if (canSafe) _action(Icons.lock_outline_rounded, c.t('Add to Safe Box', 'সেফ বক্সে রাখুন'), _safeBox),
              ]),
              const SizedBox(height: 16),
              CalmButton(label: c.t('Color another', 'আরেকটি রং করুন'), icon: Icons.palette_rounded, onPressed: _colorAnother),
              const SizedBox(height: 8),
              CalmButton(label: c.t('Keep coloring', 'রং করা চালিয়ে যান'), secondary: true, onPressed: () => setState(() => finished = false)),
            ]),
          );
        }),
      ),
    );
  }

  Widget _action(IconData icon, String label, Future<void> Function() onTap) => OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon),
        label: Text(label),
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48), foregroundColor: Calm.sageDeep, side: const BorderSide(color: Calm.sageLight, width: 2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
      );
}

class _PagePainter extends CustomPainter {
  _PagePainter(this.s) : super(repaint: s.repaint);
  final ColoringScreenState s;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / s.docSize.width;
    canvas.scale(k);
    s._paint(canvas, s.docSize);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

/// Soft golden sparkles that drift up and fade (the finished screen).
class _SparklePainter extends CustomPainter {
  _SparklePainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final r = Random(11);
    for (var i = 0; i < 26; i++) {
      final x = r.nextDouble() * size.width;
      final y0 = size.height * (0.4 + r.nextDouble() * 0.6);
      final delay = r.nextDouble() * 0.4;
      final local = ((t - delay) / 0.6).clamp(0.0, 1.0);
      if (local <= 0 || local >= 1) continue;
      final y = y0 - local * size.height * 0.45;
      final a = sin(local * pi);
      final s = 4 + r.nextDouble() * 7;
      final p = Paint()..color = Color.lerp(Calm.gold, Colors.white, r.nextDouble() * 0.5)!.withValues(alpha: a);
      final path = Path();
      for (var k = 0; k < 8; k++) {
        final rr = k.isEven ? s : s * 0.35;
        final ang = k * pi / 4 + local * 2;
        final q = Offset(x + cos(ang) * rr, y + sin(ang) * rr);
        k == 0 ? path.moveTo(q.dx, q.dy) : path.lineTo(q.dx, q.dy);
      }
      canvas.drawPath(path..close(), p);
    }
  }

  @override
  bool shouldRepaint(covariant _SparklePainter old) => old.t != t;
}
