// The coloring designs: which exist, which are switched on, and their pictures.
//
// The 101 built-in designs ship inside the app (assets/mood_canvas), so coloring
// works offline. The game's config from GET /games lists the designs that are
// switched on; designs an admin uploaded come with their SVG in that list.

import 'dart:convert';

import 'package:flutter/services.dart';

import 'svg.dart';

class DesignEntry {
  const DesignEntry({
    required this.id,
    required this.title,
    required this.category,
    required this.difficulty,
    required this.regions,
    this.svg,
    this.source = 'MindPulse team',
    this.licence = 'CC0-1.0',
  });

  final String id, title, category, difficulty;
  final int regions;

  /// Inline SVG (designs uploaded by an admin); null: bundled with the app.
  final String? svg;
  final String source, licence;

  factory DesignEntry.fromJson(Map<String, dynamic> j) => DesignEntry(
        id: '${j['id']}',
        title: '${j['title'] ?? j['id']}',
        category: '${j['category'] ?? ''}',
        difficulty: _difficulty(j['difficulty']),
        regions: (j['regions'] as num?)?.toInt() ?? 0,
        svg: j['svg'] is String && (j['svg'] as String).isNotEmpty ? j['svg'] as String : null,
        source: '${j['source'] ?? 'MindPulse team'}',
        licence: '${j['licence'] ?? 'CC0-1.0'}',
      );
}

String _difficulty(Object? v) => const {'simple', 'medium', 'detailed'}.contains(v) ? v as String : 'medium';

/// The ten categories, in the order the grid shows them, with their names.
const designCategories = <String, (String, String)>{
  'mandala': ('Mandalas', 'মান্ডালা'),
  'flowers': ('Flowers', 'ফুল'),
  'landscapes': ('Landscapes', 'প্রকৃতির দৃশ্য'),
  'animals': ('Animals', 'প্রাণী'),
  'ocean': ('Ocean', 'সমুদ্র'),
  'space': ('Space', 'মহাকাশ'),
  'butterflies': ('Butterflies', 'প্রজাপতি'),
  'cozy': ('Cozy', 'আরামের কোণ'),
  'happy': ('Happy things', 'আনন্দের জিনিস'),
  'inspirational': ('Kind words', 'ভালো কথা'),
};

const difficultyNames = <String, (String, String)>{
  'simple': ('Simple', 'সহজ'),
  'medium': ('Medium', 'মাঝারি'),
  'detailed': ('Detailed', 'বিস্তারিত'),
};

const _assetRoot = 'packages/mindpulse_games/assets/mood_canvas';

class DesignCatalog {
  DesignCatalog(this.entries, {AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final List<DesignEntry> entries;
  final AssetBundle _bundle;
  final Map<String, Design> _cache = {};

  /// From the config's `designs` list when there is one (the server's list of
  /// switched-on designs); otherwise (offline, no config yet) every bundled design.
  static Future<DesignCatalog> load(Map<String, dynamic> config, {AssetBundle? bundle}) async {
    final b = bundle ?? rootBundle;
    final fromConfig = config['designs'];
    if (fromConfig is List) {
      return DesignCatalog(_known([for (final e in fromConfig) if (e is Map) DesignEntry.fromJson(Map<String, dynamic>.from(e))]), bundle: b);
    }
    final index = jsonDecode(await b.loadString('$_assetRoot/index.json', cache: false)) as Map;
    return DesignCatalog(_known([for (final e in index['designs'] as List) DesignEntry.fromJson(Map<String, dynamic>.from(e as Map))]), bundle: b);
  }

  /// Each design shows in its own category only: one with no category or an unknown one is left out (never
  /// shown somewhere it doesn't belong), and a repeated id keeps its first entry.
  static List<DesignEntry> _known(List<DesignEntry> all) {
    final seen = <String>{};
    return [for (final e in all) if (designCategories.containsKey(e.category) && seen.add(e.id)) e];
  }

  DesignEntry? byId(String id) {
    for (final e in entries) {
      if (e.id == id) return e;
    }
    return null;
  }

  List<DesignEntry> inCategory(String category, {String? difficulty}) =>
      [for (final e in entries) if (e.category == category && (difficulty == null || e.difficulty == difficulty)) e];

  /// Categories that have at least one design, in display order.
  List<String> get categories => [for (final c in designCategories.keys) if (entries.any((e) => e.category == c)) c];

  /// The parsed picture (read once, then kept).
  Future<Design> design(String id) async {
    final hit = _cache[id];
    if (hit != null) return hit;
    final e = byId(id);
    if (e == null) throw StateError('no design $id');
    final svg = e.svg ?? await _bundle.loadString('$_assetRoot/designs/$id.svg', cache: false);
    return _cache[id] = parseDesign(svg);
  }
}
