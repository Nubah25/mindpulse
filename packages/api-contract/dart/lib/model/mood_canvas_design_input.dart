//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MoodCanvasDesignInput {
  /// Returns a new [MoodCanvasDesignInput] instance.
  MoodCanvasDesignInput({
    required this.title,
    required this.category,
    required this.difficulty,
    required this.source_,
    required this.licence,
    required this.svg,
  });

  String title;

  MoodCanvasCategory category;

  MoodCanvasDifficulty difficulty;

  String source_;

  String licence;

  String svg;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MoodCanvasDesignInput &&
    other.title == title &&
    other.category == category &&
    other.difficulty == difficulty &&
    other.source_ == source_ &&
    other.licence == licence &&
    other.svg == svg;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (title.hashCode) +
    (category.hashCode) +
    (difficulty.hashCode) +
    (source_.hashCode) +
    (licence.hashCode) +
    (svg.hashCode);

  @override
  String toString() => 'MoodCanvasDesignInput[title=$title, category=$category, difficulty=$difficulty, source_=$source_, licence=$licence, svg=$svg]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'title'] = this.title;
      json[r'category'] = this.category;
      json[r'difficulty'] = this.difficulty;
      json[r'source'] = this.source_;
      json[r'licence'] = this.licence;
      json[r'svg'] = this.svg;
    return json;
  }

  /// Returns a new [MoodCanvasDesignInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MoodCanvasDesignInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'title'), 'Required key "MoodCanvasDesignInput[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "MoodCanvasDesignInput[title]" has a null value in JSON.');
        assert(json.containsKey(r'category'), 'Required key "MoodCanvasDesignInput[category]" is missing from JSON.');
        assert(json[r'category'] != null, 'Required key "MoodCanvasDesignInput[category]" has a null value in JSON.');
        assert(json.containsKey(r'difficulty'), 'Required key "MoodCanvasDesignInput[difficulty]" is missing from JSON.');
        assert(json[r'difficulty'] != null, 'Required key "MoodCanvasDesignInput[difficulty]" has a null value in JSON.');
        assert(json.containsKey(r'source'), 'Required key "MoodCanvasDesignInput[source]" is missing from JSON.');
        assert(json[r'source'] != null, 'Required key "MoodCanvasDesignInput[source]" has a null value in JSON.');
        assert(json.containsKey(r'licence'), 'Required key "MoodCanvasDesignInput[licence]" is missing from JSON.');
        assert(json[r'licence'] != null, 'Required key "MoodCanvasDesignInput[licence]" has a null value in JSON.');
        assert(json.containsKey(r'svg'), 'Required key "MoodCanvasDesignInput[svg]" is missing from JSON.');
        assert(json[r'svg'] != null, 'Required key "MoodCanvasDesignInput[svg]" has a null value in JSON.');
        return true;
      }());

      return MoodCanvasDesignInput(
        title: mapValueOfType<String>(json, r'title')!,
        category: MoodCanvasCategory.fromJson(json[r'category'])!,
        difficulty: MoodCanvasDifficulty.fromJson(json[r'difficulty'])!,
        source_: mapValueOfType<String>(json, r'source')!,
        licence: mapValueOfType<String>(json, r'licence')!,
        svg: mapValueOfType<String>(json, r'svg')!,
      );
    }
    return null;
  }

  static List<MoodCanvasDesignInput> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MoodCanvasDesignInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MoodCanvasDesignInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MoodCanvasDesignInput> mapFromJson(dynamic json) {
    final map = <String, MoodCanvasDesignInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MoodCanvasDesignInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MoodCanvasDesignInput-objects as value to a dart map
  static Map<String, List<MoodCanvasDesignInput>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MoodCanvasDesignInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MoodCanvasDesignInput.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'title',
    'category',
    'difficulty',
    'source',
    'licence',
    'svg',
  };
}

