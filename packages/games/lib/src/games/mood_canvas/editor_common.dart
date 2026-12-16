// What both editors share: saving to My Gallery (auto-save every 10 seconds
// and on leaving), the session numbers, and the "picture done" actions.

import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import '../../common/artworks.dart';
import '../../common/host.dart';
import '../../core.dart';
import 'document.dart';

/// What one visit to an editor reports (never the picture, never a guess
/// about mood from colours).
class CanvasSessionInfo {
  CanvasSessionInfo({required this.mode, this.designId, this.category, this.difficulty, required this.palette});

  final String mode; // 'free' | 'coloring'
  final String? designId, category, difficulty;
  String palette;
  bool saved = false, exported = false, completed = false;
  final DateTime started = DateTime.now();

  GameResult result(CanvasDoc doc) => GameResult(
        completed: completed,
        mode: mode,
        metrics: {
          'mode': mode,
          if (designId != null) 'designId': designId!,
          if (category != null) 'category': category!,
          if (difficulty != null) 'difficulty': difficulty!,
          'sessionLengthS': DateTime.now().difference(started).inSeconds,
          'strokes': doc.strokeCount,
          'fills': doc.fillCount,
          'undoCount': doc.undoCount,
          'colorsUsedCount': doc.colorsUsed.length,
          'paletteUsed': palette,
          'completed': completed,
          'saved': saved,
          'exported': exported,
        },
      );
}

String newArtworkId() => 'art_${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}${Random().nextInt(1 << 20).toRadixString(36)}';

/// Keeps one picture saved: [save] writes it now; [startAuto] saves every
/// 10 seconds while something changed.
class ArtworkSaver {
  ArtworkSaver({required this.store, required this.makeMeta, required this.render, required this.state, ArtworkMeta? existing, this.onSaved}) : meta = existing;

  /// Told after each save that worked (the parent keeps the hub's "Continue" card up to date).
  final void Function(ArtworkMeta meta)? onSaved;

  final ArtworkStore store;

  /// Builds the meta for this save (the id and createdAt are kept).
  final ArtworkMeta Function(ArtworkMeta? previous, Uint8List thumb) makeMeta;

  /// The picture as PNG, [size] pixels on its long side.
  final Future<Uint8List> Function(int size) render;
  final Map<String, dynamic> Function() state;

  ArtworkMeta? meta;
  int _savedVersion = -1;
  Timer? _timer;
  Future<void>? _running;

  static const every = Duration(seconds: 10);

  void startAuto(CanvasDoc Function() doc) {
    _timer?.cancel();
    _timer = Timer.periodic(every, (_) {
      final d = doc();
      if (d.version != _savedVersion && !d.isBlank) save(d);
    });
  }

  /// The picture as it is now is already saved.
  bool isSaved(CanvasDoc doc) => doc.version == _savedVersion;

  Future<void> save(CanvasDoc doc) {
    if (_running != null) return _running!.then((_) => doc.version == _savedVersion ? null : save(doc));
    final version = doc.version;
    return _running = () async {
      try {
        final png = await render(1200);
        final thumb = await render(240);
        final m = makeMeta(meta, thumb);
        await store.save(Artwork(meta: m, png: png, state: state()));
        meta = m;
        _savedVersion = version;
        onSaved?.call(m);
      } catch (_) {
        // Storage full or unavailable: keep going; the next save tries again.
      } finally {
        _running = null;
      }
    }();
  }

  void dispose() => _timer?.cancel();
}

/// Builds the "picture done" actions the host can do (export / Safe Box / wallpaper).
class DoneActions {
  DoneActions(this.host);
  final GameHost host;
  bool get canSafeBox => host.onAddToSafeBox != null;
  bool get canWallpaper => host.onSetWallpaper != null;
  bool get canExport => host.onExportImage != null;
}

/// A file name for an exported picture: "moodcanvas-sunflower-2026-12-16".
String exportName(String title, DateTime when) {
  final slug = title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  final d = '${when.year}-${when.month.toString().padLeft(2, '0')}-${when.day.toString().padLeft(2, '0')}';
  return 'moodcanvas-${slug.isEmpty ? 'picture' : slug}-$d';
}

/// Size, in pixels, of the page shown in a [box] (used by the editors' painters).
Size fitted(Size doc, Size box) {
  final k = min(box.width / doc.width, box.height / doc.height);
  return doc * k;
}
