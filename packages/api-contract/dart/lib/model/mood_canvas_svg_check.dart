//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MoodCanvasSvgCheck {
  /// Returns a new [MoodCanvasSvgCheck] instance.
  MoodCanvasSvgCheck({
    required this.ok,
    required this.regions,
    this.regionIds = const [],
    this.title,
    this.category,
    this.difficulty,
    this.problems = const [],
  });

  bool ok;

  int regions;

  List<String> regionIds;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? title;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? category;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? difficulty;

  List<String> problems;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MoodCanvasSvgCheck &&
    other.ok == ok &&
    other.regions == regions &&
    _deepEquality.equals(other.regionIds, regionIds) &&
    other.title == title &&
    other.category == category &&
    other.difficulty == difficulty &&
    _deepEquality.equals(other.problems, problems);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (ok.hashCode) +
    (regions.hashCode) +
    (regionIds.hashCode) +
    (title == null ? 0 : title!.hashCode) +
    (category == null ? 0 : category!.hashCode) +
    (difficulty == null ? 0 : difficulty!.hashCode) +
    (problems.hashCode);

  @override
  String toString() => 'MoodCanvasSvgCheck[ok=$ok, regions=$regions, regionIds=$regionIds, title=$title, category=$category, difficulty=$difficulty, problems=$problems]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'ok'] = this.ok;
      json[r'regions'] = this.regions;
      json[r'regionIds'] = this.regionIds;
    if (this.title != null) {
      json[r'title'] = this.title;
    } else {
      json[r'title'] = null;
    }
    if (this.category != null) {
      json[r'category'] = this.category;
    } else {
      json[r'category'] = null;
    }
    if (this.difficulty != null) {
      json[r'difficulty'] = this.difficulty;
    } else {
      json[r'difficulty'] = null;
    }
      json[r'problems'] = this.problems;
    return json;
  }

  /// Returns a new [MoodCanvasSvgCheck] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MoodCanvasSvgCheck? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'ok'), 'Required key "MoodCanvasSvgCheck[ok]" is missing from JSON.');
        assert(json[r'ok'] != null, 'Required key "MoodCanvasSvgCheck[ok]" has a null value in JSON.');
        assert(json.containsKey(r'regions'), 'Required key "MoodCanvasSvgCheck[regions]" is missing from JSON.');
        assert(json[r'regions'] != null, 'Required key "MoodCanvasSvgCheck[regions]" has a null value in JSON.');
        assert(json.containsKey(r'regionIds'), 'Required key "MoodCanvasSvgCheck[regionIds]" is missing from JSON.');
        assert(json[r'regionIds'] != null, 'Required key "MoodCanvasSvgCheck[regionIds]" has a null value in JSON.');
        assert(json.containsKey(r'problems'), 'Required key "MoodCanvasSvgCheck[problems]" is missing from JSON.');
        assert(json[r'problems'] != null, 'Required key "MoodCanvasSvgCheck[problems]" has a null value in JSON.');
        return true;
      }());

      return MoodCanvasSvgCheck(
        ok: mapValueOfType<bool>(json, r'ok')!,
        regions: mapValueOfType<int>(json, r'regions')!,
        regionIds: json[r'regionIds'] is Iterable
            ? (json[r'regionIds'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        title: mapValueOfType<String>(json, r'title'),
        category: mapValueOfType<String>(json, r'category'),
        difficulty: mapValueOfType<String>(json, r'difficulty'),
        problems: json[r'problems'] is Iterable
            ? (json[r'problems'] as Iterable).cast<String>().toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<MoodCanvasSvgCheck> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MoodCanvasSvgCheck>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MoodCanvasSvgCheck.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MoodCanvasSvgCheck> mapFromJson(dynamic json) {
    final map = <String, MoodCanvasSvgCheck>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MoodCanvasSvgCheck.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MoodCanvasSvgCheck-objects as value to a dart map
  static Map<String, List<MoodCanvasSvgCheck>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MoodCanvasSvgCheck>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MoodCanvasSvgCheck.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'ok',
    'regions',
    'regionIds',
    'problems',
  };
}

