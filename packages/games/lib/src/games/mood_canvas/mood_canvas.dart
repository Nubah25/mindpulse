// MoodCanvas: Free Painting, Mood Coloring and My Gallery.
//
// Pictures stay on the person's device (the host's ArtworkStore). They go to
// the server only when "Keep my artwork in sync" is on, and then privately;
// nothing ever looks at the pictures or reads mood from the colours.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../common/artworks.dart';
import '../../common/look.dart';
import '../../common/shell.dart';
import '../../core.dart';
import 'art.dart';
import 'catalog.dart';
import 'coloring.dart';
import 'painting.dart';
import 'palettes.dart';
import 'svg.dart';
import 'tools_ui.dart';

class MoodCanvasGame extends StatelessWidget {
  const MoodCanvasGame(this.ctx, {super.key});
  final GameContext ctx;

  @override
  Widget build(BuildContext context) {
    final c = ctx;
    return GameShell(
      ctx: ctx,
      gameId: 'mood_canvas',
      title: 'MoodCanvas',
      mode: ctx.mode,
      background: Calm.sand,
      toggles: {'canvasSync': c.t('Keep my artwork in sync (private)', 'আমার ছবি সিঙ্ক রাখুন (ব্যক্তিগত)')},
      howToPlay: c.t(
        'Paint freely, or colour a calm picture: pick a colour and tap an area to fill it. Use a brush for soft shading — it stays inside the area you start in. '
            'Pinch (or scroll) to zoom. Undo is always there. Your pictures save by themselves to My Gallery on this device.',
        'মন খুলে আঁকুন, বা একটি শান্ত ছবিতে রং করুন: একটি রং বেছে কোনো জায়গায় ছুঁয়ে দিন। হালকা ছায়ার জন্য ব্রাশ নিন — যেখানে শুরু করেন, সেই জায়গার ভেতরেই থাকে। '
            'বড় করতে দুই আঙুলে টানুন (বা স্ক্রল করুন)। আগের মতো করার বোতাম সবসময় আছে। আপনার ছবি নিজে থেকেই এই ডিভাইসে আমার গ্যালারিতে জমা হয়।',
      ),
      builder: (context, shell) => _MoodCanvasApp(ctx: ctx, shell: shell),
    );
  }
}

enum _Screen { home, pick, coloring, painting, gallery }

class _MoodCanvasApp extends StatefulWidget {
  const _MoodCanvasApp({required this.ctx, required this.shell});
  final GameContext ctx;
  final ShellController shell;

  @override
  State<_MoodCanvasApp> createState() => _MoodCanvasAppState();
}

class _MoodCanvasAppState extends State<_MoodCanvasApp> {
  late final ArtworkStore store = widget.ctx.host.artworks ?? MemoryArtworkStore();
  DesignCatalog? catalog;
  Object? loadError;
  _Screen screen = _Screen.home;
  List<ArtworkMeta> gallery = const [];

  // The design picker.
  String category = 'mandala';
  String? difficulty;
  String palette = 'calm';

  // What the editor is showing.
  DesignEntry? entry;
  Design? design;
  Artwork? opening;
  final _coloringKey = GlobalKey<ColoringScreenState>();
  final _paintingKey = GlobalKey<PaintingScreenState>();
  Toast? toast;
  Timer? _toastTimer;

  GameContext get c => widget.ctx;

  @override
  void initState() {
    super.initState();
    _load();
    // Nothing to log from the home, picker or gallery.
    widget.shell.setPartial(() => null);
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final cat = await DesignCatalog.load(c.config);
      await _refreshGallery();
      if (!mounted) return;
      setState(() {
        catalog = cat;
        if (!cat.categories.contains(category) && cat.categories.isNotEmpty) category = cat.categories.first;
      });
      // The mode picked before starting (the hub's "Stressed → coloring").
      if (c.mode == 'free') _openPainting();
      if (c.mode == 'coloring') setState(() => screen = _Screen.pick);
      // No mode: opened from the hub's Continue card. Straight back to that picture.
      if (c.mode == null) await _continueFromHub();
    } catch (e) {
      if (mounted) setState(() => loadError = e);
    }
  }

  /// The hub's "Continue: MoodCanvas, Butterfly Garden": the newest unfinished coloring page saved on this device.
  /// Only the title and ids go into the synced progress, never the picture. It changes only when this device saves,
  /// finishes or deletes a picture, so a device without that picture never clears another device's card.
  void _onSaved(ArtworkMeta m) {
    if (m.mode != 'coloring') return;
    final current = widget.shell.savedProgress?['artworkId'];
    if (m.completed) {
      if (current == m.id) widget.shell.saveProgress(const {});
    } else if (current != m.id || widget.shell.savedProgress?['resume']?['label'] != m.title) {
      widget.shell.saveProgress({
        'resume': {'label': m.title, 'labelBn': m.title},
        'artworkId': m.id,
        if (m.designId != null) 'designId': m.designId,
      });
    }
  }

  Future<void> _continueFromHub() async {
    final id = widget.shell.savedProgress?['artworkId'];
    if (id is! String) return;
    final m = gallery.where((g) => g.id == id).firstOrNull;
    if (m != null) return _open(m);
    _say(Toast(c.t(
      'That picture is kept on the device you coloured it on. Turn on "Keep my artwork in sync" there to carry on here.',
      'ছবিটি যে ডিভাইসে রং করেছেন সেখানেই রাখা আছে। এখানে চালিয়ে যেতে সেখানে "আমার ছবি সিঙ্ক রাখুন" চালু করুন।',
    )));
  }

  Future<void> _refreshGallery() async {
    try {
      final list = await store.list();
      if (mounted) setState(() => gallery = list);
    } catch (_) {}
  }

  void _say(Toast t) {
    _toastTimer?.cancel();
    setState(() => toast = t);
    _toastTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => toast = null);
    });
  }

  // ---- moving between screens ----

  void _home() {
    widget.shell.setPartial(() => null);
    setState(() {
      screen = _Screen.home;
      opening = null;
    });
    _refreshGallery();
  }

  void _editorClosed(GameResult r, {bool pickNext = false}) {
    // One session per visit to an editor (only if something was done).
    final m = r.metrics;
    if ((m['strokes'] as int? ?? 0) + (m['fills'] as int? ?? 0) > 0 || r.completed) widget.shell.logSession(r);
    widget.shell.setPartial(() => null);
    setState(() {
      screen = pickNext ? _Screen.pick : _Screen.home;
      opening = null;
    });
    _refreshGallery();
  }

  Future<void> _openDesign(DesignEntry e, {Artwork? artwork}) async {
    try {
      final d = await catalog!.design(e.id);
      if (!mounted) return;
      widget.shell.sound.play('fx_tap');
      setState(() {
        entry = e;
        design = d;
        opening = artwork;
        screen = _Screen.coloring;
      });
    } catch (_) {
      _say(Toast(c.t("This picture couldn't be opened.", 'ছবিটি খোলা গেল না।')));
    }
  }

  void _openPainting({Artwork? artwork}) => setState(() {
        opening = artwork;
        screen = _Screen.painting;
      });

  Future<void> _open(ArtworkMeta m) async {
    final a = await store.load(m.id);
    if (a == null || !mounted) return;
    if (m.mode == 'coloring') {
      final e = catalog?.byId(m.designId ?? '');
      if (e == null) {
        _say(Toast(c.t('This coloring page is no longer available.', 'এই রং করার ছবিটি আর নেই।')));
        return;
      }
      await _openDesign(e, artwork: a);
    } else {
      _openPainting(artwork: a);
    }
  }

  /// Unfinished coloring pages, newest first.
  List<ArtworkMeta> get _inProgress => [for (final g in gallery) if (g.mode == 'coloring' && !g.completed) g];

  @override
  Widget build(BuildContext context) {
    if (loadError != null) {
      return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(c.t("MoodCanvas couldn't load. Please try again later.", 'মুডক্যানভাস খোলা গেল না। পরে আবার চেষ্টা করুন।'), textAlign: TextAlign.center)));
    }
    if (catalog == null) return const Center(child: CircularProgressIndicator(color: Calm.sage));
    final body = switch (screen) {
      _Screen.home => _homeScreen(),
      _Screen.pick => _pickScreen(),
      _Screen.gallery => _galleryScreen(),
      _Screen.coloring => ColoringScreen(
          key: _coloringKey,
          ctx: c,
          shell: widget.shell,
          store: store,
          entry: entry!,
          design: design!,
          artwork: opening,
          palette: palette,
          onClose: _editorClosed,
          onColorAnother: (r) => _editorClosed(r, pickNext: true),
          onSaved: _onSaved,
        ),
      _Screen.painting => PaintingScreen(key: _paintingKey, ctx: c, shell: widget.shell, store: store, artwork: opening, onClose: _editorClosed),
    };
    return Stack(children: [
      Positioned.fill(child: body),
      if (toast != null) Positioned(left: 12, right: 12, bottom: 24, child: Center(child: ToastBar(toast!))),
    ]);
  }

  // ---- home ----

  Widget _homeScreen() {
    final look = GameLook.of('mood_canvas');
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      Semantics(header: true, child: Text(c.t('What would you like to do?', 'আপনি কী করতে চান?'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Calm.ink))),
      const SizedBox(height: 12),
      _bigCard(Icons.brush_rounded, c.t('Free Painting', 'মুক্ত আঁকা'), c.t('A blank page, nine brushes, any colour.', 'ফাঁকা পাতা, নয়টি ব্রাশ, যেকোনো রং।'), look, _openPainting),
      _bigCard(Icons.palette_rounded, c.t('Mood Coloring', 'মুড কালারিং'), c.t('Tap to fill calm pictures — mandalas, flowers, the sea…', 'শান্ত ছবিতে ছুঁয়ে রং ভরুন — মান্ডালা, ফুল, সমুদ্র…'), look, () => setState(() => screen = _Screen.pick)),
      _bigCard(Icons.photo_library_rounded, c.t('My Gallery', 'আমার গ্যালারি'), gallery.isEmpty ? c.t('Your pictures will be kept here, on this device.', 'আপনার ছবি এখানে, এই ডিভাইসেই থাকবে।') : c.t('${gallery.length} pictures', '${gallery.length}টি ছবি'), look, () => setState(() => screen = _Screen.gallery)),
      const SizedBox(height: 16),
      Text(c.t('How are you feeling? We can suggest a page.', 'কেমন লাগছে? আমরা একটি ছবি বেছে দিতে পারি।'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Calm.ink)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final m in moodSuggestions)
          ActionChip(
            label: Text(c.bn ? _moodBn[m.mood]! : m.label),
            onPressed: () => setState(() {
              category = catalog!.categories.contains(m.category) ? m.category : category;
              palette = m.palette;
              difficulty = null;
              screen = _Screen.pick;
            }),
          ),
      ]),
      if (_inProgress.isNotEmpty) ...[
        const SizedBox(height: 20),
        Text(c.t('Continue coloring', 'রং করা চালিয়ে যান'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Calm.ink)),
        const SizedBox(height: 8),
        SizedBox(
          height: 150,
          child: ListView(scrollDirection: Axis.horizontal, children: [for (final a in _inProgress.take(10)) _continueTile(a)]),
        ),
      ],
    ]);
  }

  static const _moodBn = {'stressed': 'চাপে আছি', 'anxious': 'উদ্বিগ্ন', 'sad': 'মন খারাপ', 'tired': 'ক্লান্ত', 'okay': 'মোটামুটি', 'happy': 'ভালো আছি'};

  Widget _bigCard(IconData icon, String title, String sub, GameLook look, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Semantics(
          button: true,
          label: '$title. $sub',
          onTap: onTap,
          excludeSemantics: true,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onTap,
              child: Ink(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), gradient: look.tint(Colors.white, amount: 0.22), border: Border.all(color: Colors.white, width: 2)),
                child: Row(children: [
                  Container(width: 52, height: 52, decoration: BoxDecoration(gradient: look.gradient, borderRadius: BorderRadius.circular(16)), child: Icon(icon, color: look.ink, size: 28)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Calm.ink)),
                      const SizedBox(height: 2),
                      Text(sub, style: const TextStyle(fontSize: 14, color: Calm.ink)),
                    ]),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Calm.sageDeep),
                ]),
              ),
            ),
          ),
        ),
      );

  Widget _continueTile(ArtworkMeta a) => Padding(
        padding: const EdgeInsets.only(right: 10),
        child: Semantics(
          button: true,
          label: c.t('Continue ${a.title}, ${(a.progress * 100).round()}% coloured', '${a.title} চালিয়ে যান, ${(a.progress * 100).round()}% রং হয়েছে'),
          onTap: () => _open(a),
          excludeSemantics: true,
          child: GestureDetector(
            onTap: () => _open(a),
            child: SizedBox(
              width: 120,
              child: Column(children: [
                Stack(children: [
                  _thumb(a, 110),
                  Positioned(right: 4, bottom: 4, child: _ring(a.progress, 30)),
                ]),
                const SizedBox(height: 4),
                Text(a.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Calm.ink)),
              ]),
            ),
          ),
        ),
      );

  Widget _thumb(ArtworkMeta a, double size) => ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: size,
          height: size,
          color: Colors.white,
          child: a.thumb == null ? const Icon(Icons.image_outlined, color: Calm.sageLight) : Image.memory(a.thumb!, fit: BoxFit.cover, gaplessPlayback: true),
        ),
      );

  Widget _ring(double v, double size) => Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(3),
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: CircularProgressIndicator(value: v, strokeWidth: 3.5, backgroundColor: Calm.sageLight, color: Calm.sage),
      );

  Widget _backRow(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
        child: Row(children: [
          ToolButton(icon: Icons.arrow_back_rounded, label: c.t('Back to MoodCanvas', 'মুডক্যানভাসে ফিরুন'), onTap: _home),
          const SizedBox(width: 4),
          Expanded(child: Semantics(header: true, child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Calm.ink)))),
        ]),
      );

  // ---- choosing a coloring page ----

  Widget _pickScreen() {
    final cat = catalog!;
    final designs = cat.inCategory(category, difficulty: difficulty);
    final progressFor = <String, ArtworkMeta>{};
    for (final g in _inProgress) {
      if (g.designId != null) progressFor.putIfAbsent(g.designId!, () => g);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _backRow(c.t('Mood Coloring', 'মুড কালারিং')),
      SizedBox(
        height: 52,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            for (final k in cat.categories)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: _Visible(
                  show: k == category,
                  child: ChoiceChip(label: Text(c.bn ? designCategories[k]!.$2 : designCategories[k]!.$1), selected: k == category, onSelected: (_) => setState(() => category = k)),
                ),
              ),
          ]),
        ),
      ),
      SizedBox(
        height: 48,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
          Padding(padding: const EdgeInsets.only(right: 6), child: FilterChip(label: Text(c.t('All', 'সব')), selected: difficulty == null, onSelected: (_) => setState(() => difficulty = null))),
          for (final e in difficultyNames.entries)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: FilterChip(label: Text(c.bn ? e.value.$2 : e.value.$1), selected: difficulty == e.key, onSelected: (_) => setState(() => difficulty = difficulty == e.key ? null : e.key)),
            ),
        ]),
      ),
      Expanded(
        child: designs.isEmpty
            ? Center(child: Text(c.t('No pages here yet — try another level.', 'এখানে এখনও ছবি নেই — অন্য স্তর দেখুন।')))
            : GridView.builder(
                // A new grid for each category and level (back at the top), and each tile tied to its design: a
                // tile is never reused for another design with the old one's picture still in it.
                key: ValueKey('designs/$category/$difficulty'),
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.82),
                itemCount: designs.length,
                itemBuilder: (_, i) => KeyedSubtree(key: ValueKey(designs[i].id), child: _designTile(designs[i], progressFor[designs[i].id])),
              ),
      ),
    ]);
  }

  Widget _designTile(DesignEntry e, ArtworkMeta? saved) {
    final level = c.bn ? difficultyNames[e.difficulty]!.$2 : difficultyNames[e.difficulty]!.$1;
    void open() async {
      if (saved != null) {
        final a = await store.load(saved.id);
        await _openDesign(e, artwork: a);
      } else {
        await _openDesign(e);
      }
    }

    return Semantics(
      button: true,
      label: saved == null ? '${e.title}, $level' : c.t('${e.title}, $level, ${(saved.progress * 100).round()}% coloured — continue', '${e.title}, $level, ${(saved.progress * 100).round()}% রং হয়েছে — চালিয়ে যান'),
      onTap: open,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: open,
        child: Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: Calm.sageLight, width: 1.5)),
          padding: const EdgeInsets.all(8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: Stack(children: [
                Positioned.fill(child: saved?.thumb != null ? Image.memory(saved!.thumb!, fit: BoxFit.contain, gaplessPlayback: true) : DesignThumb(catalog: catalog!, id: e.id)),
                if (saved != null) Positioned(right: 0, bottom: 0, child: _ring(saved.progress, 28)),
              ]),
            ),
            const SizedBox(height: 4),
            Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: Calm.ink)),
            Text(level, style: const TextStyle(fontSize: 12, color: Calm.sageDeep)),
          ]),
        ),
      ),
    );
  }

  // ---- My Gallery ----

  Widget _galleryScreen() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _backRow(c.t('My Gallery', 'আমার গ্যালারি')),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
        child: Text(
          c.t('Kept on this device. They go to MindPulse only if you turn on "Keep my artwork in sync", and stay private.', 'এই ডিভাইসেই থাকে। "সিঙ্ক রাখুন" চালু করলে শুধু তখনই মাইন্ডপালসে যায়, আর ব্যক্তিগত থাকে।'),
          style: const TextStyle(fontSize: 13, color: Calm.sageDeep),
        ),
      ),
      Expanded(
        child: gallery.isEmpty
            ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(c.t('No pictures yet. Anything you paint or colour will appear here.', 'এখনও কোনো ছবি নেই। যা আঁকবেন বা রং করবেন, এখানে দেখা যাবে।'), textAlign: TextAlign.center)))
            : GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.8),
                itemCount: gallery.length,
                itemBuilder: (_, i) => _galleryTile(gallery[i]),
              ),
      ),
    ]);
  }

  String _date(DateTime d) {
    const en = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const bn = ['জানু', 'ফেব্রু', 'মার্চ', 'এপ্রি', 'মে', 'জুন', 'জুলাই', 'আগ', 'সেপ্টে', 'অক্টো', 'নভে', 'ডিসে'];
    return c.digits('${d.day} ${(c.bn ? bn : en)[d.month - 1]} ${d.year}');
  }

  String _kind(ArtworkMeta a) => a.mode == 'free'
      ? c.t('Painting', 'আঁকা ছবি')
      : a.completed
          ? c.t('Coloring', 'রং করা ছবি')
          : c.t('Coloring · ${(a.progress * 100).round()}%', 'রং করা · ${(a.progress * 100).round()}%');

  Widget _galleryTile(ArtworkMeta a) => Semantics(
        button: true,
        label: '${a.title}, ${_kind(a)}, ${_date(a.updatedAt)}',
        onTap: () => _galleryActions(a),
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => _galleryActions(a),
          child: Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: Calm.sageLight, width: 1.5)),
            padding: const EdgeInsets.all(8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: LayoutBuilder(builder: (_, b) => Center(child: _thumb(a, b.biggest.shortestSide)))),
              const SizedBox(height: 4),
              Text(a.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: Calm.ink)),
              Text('${_kind(a)} · ${_date(a.updatedAt)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Calm.sageDeep)),
            ]),
          ),
        ),
      );

  Future<void> _galleryActions(ArtworkMeta a) async {
    final open = a.mode == 'coloring' && !a.completed ? c.t('Continue coloring', 'রং করা চালিয়ে যান') : c.t('Open', 'খুলুন');
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (a.thumb != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: _thumb(a, 140)),
          Text(a.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Calm.ink)),
          ListTile(leading: const Icon(Icons.edit_rounded), title: Text(open), onTap: () => Navigator.pop(ctx, 'open')),
          if (c.host.onExportImage != null) ListTile(leading: const Icon(Icons.download_rounded), title: Text(c.t('Export PNG', 'PNG হিসেবে রাখুন')), onTap: () => Navigator.pop(ctx, 'export')),
          ListTile(leading: const Icon(Icons.copy_rounded), title: Text(c.t('Duplicate', 'কপি করুন')), onTap: () => Navigator.pop(ctx, 'duplicate')),
          ListTile(leading: const Icon(Icons.delete_outline_rounded), title: Text(c.t('Delete', 'মুছে ফেলুন')), onTap: () => Navigator.pop(ctx, 'delete')),
        ]),
      ),
    );
    switch (choice) {
      case 'open':
        await _open(a);
      case 'export':
        final art = await store.load(a.id);
        if (art == null) return;
        final ok = await c.host.onExportImage!(art.png, _exportName(a));
        _say(Toast(ok ? c.t('Picture saved as an image.', 'ছবিটি ইমেজ হিসেবে রাখা হয়েছে।') : c.t("Couldn't save the image. Please try again.", 'ইমেজ রাখা গেল না। আবার চেষ্টা করুন।')));
      case 'duplicate':
        final art = await store.load(a.id);
        if (art == null) return;
        final now = DateTime.now();
        await store.save(Artwork(
          meta: art.meta.copyWith(id: 'art_${now.millisecondsSinceEpoch.toRadixString(36)}d', title: c.t('${a.title} (copy)', '${a.title} (কপি)'), createdAt: now, updatedAt: now, synced: false),
          png: art.png,
          state: art.state,
        ));
        await _refreshGallery();
        _say(Toast(c.t('Copy made.', 'কপি করা হয়েছে।')));
      case 'delete':
        final art = await store.load(a.id);
        await store.delete(a.id);
        if (widget.shell.savedProgress?['artworkId'] == a.id) widget.shell.saveProgress(const {}); // no Continue card for it
        await _refreshGallery();
        _say(Toast(c.t('Picture deleted.', 'ছবিটি মুছে ফেলা হয়েছে।'), action: c.t('Undo', 'ফিরিয়ে আনুন'), onAction: () async {
          if (art != null) await store.save(art);
          await _refreshGallery();
          if (mounted) setState(() => toast = null);
        }));
    }
  }

  String _exportName(ArtworkMeta a) {
    final slug = a.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    return 'moodcanvas-${slug.isEmpty ? 'picture' : slug}-${a.updatedAt.toIso8601String().substring(0, 10)}';
  }
}

/// A design's line art, small (the picker grid). Always the picture of [id]: if the tile is given another design,
/// it loads that one, and a picture that arrives late for a design it no longer shows is dropped.
class DesignThumb extends StatefulWidget {
  const DesignThumb({super.key, required this.catalog, required this.id});
  final DesignCatalog catalog;
  final String id;

  @override
  State<DesignThumb> createState() => DesignThumbState();
}

@visibleForTesting
class DesignThumbState extends State<DesignThumb> {
  Design? d;

  /// The design whose picture is showing (null while it loads).
  String? shownId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(DesignThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id || oldWidget.catalog != widget.catalog) {
      d = null;
      shownId = null;
      _load();
    }
  }

  void _load() {
    final id = widget.id;
    widget.catalog.design(id).then((v) {
      if (mounted && widget.id == id) {
        setState(() {
          d = v;
          shownId = id;
        });
      }
    }, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) => d == null ? const SizedBox.shrink() : ExcludeSemantics(child: CustomPaint(painter: _ThumbPainter(d!)));
}

class _ThumbPainter extends CustomPainter {
  _ThumbPainter(this.d);
  final Design d;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.shortestSide / d.viewBox.longestSide;
    canvas.translate((size.width - d.viewBox.width * k) / 2, (size.height - d.viewBox.height * k) / 2);
    canvas.scale(k);
    canvas.translate(-d.viewBox.left, -d.viewBox.top);
    paintFills(canvas, d, const {});
    paintLineArt(canvas, d);
  }

  @override
  bool shouldRepaint(covariant _ThumbPainter old) => old.d != d;
}

/// Scrolls its child into view when [show] is set (the chosen category chip).
class _Visible extends StatefulWidget {
  const _Visible({required this.show, required this.child});
  final bool show;
  final Widget child;

  @override
  State<_Visible> createState() => _VisibleState();
}

class _VisibleState extends State<_Visible> {
  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(covariant _Visible old) {
    super.didUpdateWidget(old);
    if (widget.show && !old.show) _reveal();
  }

  void _reveal() {
    if (!widget.show) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context, alignment: 0.5, duration: const Duration(milliseconds: 250));
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
