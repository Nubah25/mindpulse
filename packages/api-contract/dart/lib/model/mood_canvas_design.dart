//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MoodCanvasDesign {
  /// Returns a new [MoodCanvasDesign] instance.
  MoodCanvasDesign({
    required this.id,
    required this.title,
    required this.category,
    required this.difficulty,
    required this.regions,
    required this.source_,
    required this.licence,
    this.svg,
  });

  String id;

  String title;

  MoodCanvasCategory category;

  MoodCanvasDifficulty difficulty;

  /// How many fillable areas the design has.
  int regions;

  String source_;

  String licence;

  /// Only for uploaded designs (built-in ones ship inside the app).
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? svg;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MoodCanvasDesign &&
    other.id == id &&
    other.title == title &&
    other.category == category &&
    other.difficulty == difficulty &&
    other.regions == regions &&
    other.source_ == source_ &&
    other.licence == licence &&
    other.svg == svg;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (title.hashCode) +
    (category.hashCode) +
    (difficulty.hashCode) +
    (regions.hashCode) +
    (source_.hashCode) +
    (licence.hashCode) +
    (svg == null ? 0 : svg!.hashCode);

  @override
  String toString() => 'MoodCanvasDesign[id=$id, title=$title, category=$category, difficulty=$difficulty, regions=$regions, source_=$source_, licence=$licence, svg=$svg]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'title'] = this.title;
      json[r'category'] = this.category;
      json[r'difficulty'] = this.difficulty;
      json[r'regions'] = this.regions;
      json[r'source'] = this.source_;
      json[r'licence'] = this.licence;
    if (this.svg != null) {
      json[r'svg'] = this.svg;
    } else {
      json[r'svg'] = null;
    }
    return json;
  }

  /// Returns a new [MoodCanvasDesign] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MoodCanvasDesign? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "MoodCanvasDesign[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "MoodCanvasDesign[id]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "MoodCanvasDesign[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "MoodCanvasDesign[title]" has a null value in JSON.');
        assert(json.containsKey(r'category'), 'Required key "MoodCanvasDesign[category]" is missing from JSON.');
        assert(json[r'category'] != null, 'Required key "MoodCanvasDesign[category]" has a null value in JSON.');
        assert(json.containsKey(r'difficulty'), 'Required key "MoodCanvasDesign[difficulty]" is missing from JSON.');
        assert(json[r'difficulty'] != null, 'Required key "MoodCanvasDesign[difficulty]" has a null value in JSON.');
        assert(json.containsKey(r'regions'), 'Required key "MoodCanvasDesign[regions]" is missing from JSON.');
        assert(json[r'regions'] != null, 'Required key "MoodCanvasDesign[regions]" has a null value in JSON.');
        assert(json.containsKey(r'source'), 'Required key "MoodCanvasDesign[source]" is missing from JSON.');
        assert(json[r'source'] != null, 'Required key "MoodCanvasDesign[source]" has a null value in JSON.');
        assert(json.containsKey(r'licence'), 'Required key "MoodCanvasDesign[licence]" is missing from JSON.');
        assert(json[r'licence'] != null, 'Required key "MoodCanvasDesign[licence]" has a null value in JSON.');
        return true;
      }());

      return MoodCanvasDesign(
        id: mapValueOfType<String>(json, r'id')!,
        title: mapValueOfType<String>(json, r'title')!,
        category: MoodCanvasCategory.fromJson(json[r'category'])!,
        difficulty: MoodCanvasDifficulty.fromJson(json[r'difficulty'])!,
        regions: mapValueOfType<int>(json, r'regions')!,
        source_: mapValueOfType<String>(json, r'source')!,
        licence: mapValueOfType<String>(json, r'licence')!,
        svg: mapValueOfType<String>(json, r'svg'),
      );
    }
    return null;
  }

  static List<MoodCanvasDesign> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MoodCanvasDesign>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MoodCanvasDesign.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MoodCanvasDesign> mapFromJson(dynamic json) {
    final map = <String, MoodCanvasDesign>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MoodCanvasDesign.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MoodCanvasDesign-objects as value to a dart map
  static Map<String, List<MoodCanvasDesign>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MoodCanvasDesign>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MoodCanvasDesign.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'title',
    'category',
    'difficulty',
    'regions',
    'source',
    'licence',
  };
}

