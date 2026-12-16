import 'dart:convert';
import 'dart:typed_data';

/// One saved picture in My Gallery, without its pixels (the list view).
class ArtworkMeta {
  const ArtworkMeta({
    required this.id,
    required this.mode,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.designId,
    this.category,
    this.difficulty,
    this.completed = false,
    this.progress = 0,
    this.thumb,
    this.synced = false,
  });

  final String id;

  /// 'free' or 'coloring'.
  final String mode;
  final String title;
  final DateTime createdAt, updatedAt;
  final String? designId, category, difficulty;

  /// Coloring: every area filled and the person said "Done".
  final bool completed;

  /// Coloring: share of areas filled, 0–1.
  final double progress;

  /// A small PNG for the grid.
  final Uint8List? thumb;

  /// Also kept (privately) on the MindPulse server, because "Keep my artwork in sync" is on.
  final bool synced;

  ArtworkMeta copyWith({String? id, String? title, DateTime? createdAt, DateTime? updatedAt, bool? completed, double? progress, Uint8List? thumb, bool? synced}) => ArtworkMeta(
        id: id ?? this.id,
        mode: mode,
        title: title ?? this.title,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        designId: designId,
        category: category,
        difficulty: difficulty,
        completed: completed ?? this.completed,
        progress: progress ?? this.progress,
        thumb: thumb ?? this.thumb,
        synced: synced ?? this.synced,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'mode': mode,
        'title': title,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        if (designId != null) 'designId': designId,
        if (category != null) 'category': category,
        if (difficulty != null) 'difficulty': difficulty,
        'completed': completed,
        'progress': progress,
        if (thumb != null) 'thumb': base64Encode(thumb!),
        'synced': synced,
      };

  factory ArtworkMeta.fromJson(Map<String, dynamic> j) => ArtworkMeta(
        id: j['id'] as String,
        mode: j['mode'] == 'coloring' ? 'coloring' : 'free',
        title: (j['title'] as String?) ?? '',
        createdAt: DateTime.tryParse('${j['createdAt']}')?.toLocal() ?? DateTime.now(),
        updatedAt: DateTime.tryParse('${j['updatedAt']}')?.toLocal() ?? DateTime.now(),
        designId: j['designId'] as String?,
        category: j['category'] as String?,
        difficulty: j['difficulty'] as String?,
        completed: j['completed'] == true,
        progress: (j['progress'] as num?)?.toDouble() ?? 0,
        thumb: j['thumb'] is String ? base64Decode(j['thumb'] as String) : null,
        synced: j['synced'] == true,
      );
}

/// A whole saved picture: its meta, the full PNG, and the steps to keep editing it.
class Artwork {
  const Artwork({required this.meta, required this.png, required this.state});
  final ArtworkMeta meta;
  final Uint8List png;

  /// The document (MoodCanvas `CanvasDoc.toJson()` plus tool settings).
  final Map<String, dynamic> state;

  Map<String, Object?> toJson() => {'meta': meta.toJson(), 'png': base64Encode(png), 'state': state};

  factory Artwork.fromJson(Map<String, dynamic> j) => Artwork(
        meta: ArtworkMeta.fromJson(Map<String, dynamic>.from(j['meta'] as Map)),
        png: base64Decode(j['png'] as String),
        state: Map<String, dynamic>.from(j['state'] as Map),
      );
}

/// Where My Gallery lives. The host decides: on the phone, files on the device;
/// on the web, the browser's storage. Pictures stay on the device unless the
/// person turns on sync; then the host also keeps a private copy on the server.
abstract class ArtworkStore {
  Future<List<ArtworkMeta>> list();
  Future<Artwork?> load(String id);
  Future<void> save(Artwork artwork);
  Future<void> delete(String id);
}

/// Kept in memory only (tests, and hosts that have no storage).
class MemoryArtworkStore implements ArtworkStore {
  final Map<String, Artwork> items = {};

  @override
  Future<List<ArtworkMeta>> list() async => (items.values.map((a) => a.meta).toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)));
  @override
  Future<Artwork?> load(String id) async => items[id];
  @override
  Future<void> save(Artwork artwork) async => items[artwork.meta.id] = artwork;
  @override
  Future<void> delete(String id) async => items.remove(id);
}
