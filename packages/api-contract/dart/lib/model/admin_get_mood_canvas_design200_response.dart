//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AdminGetMoodCanvasDesign200Response {
  /// Returns a new [AdminGetMoodCanvasDesign200Response] instance.
  AdminGetMoodCanvasDesign200Response({
    required this.id,
    required this.title,
    required this.category,
    required this.difficulty,
    required this.regions,
    required this.builtIn,
    required this.source_,
    required this.licence,
    required this.isActive,
    required this.updatedAt,
    required this.svg,
  });

  String id;

  String title;

  MoodCanvasCategory category;

  MoodCanvasDifficulty difficulty;

  int regions;

  bool builtIn;

  String source_;

  String licence;

  bool isActive;

  DateTime updatedAt;

  String svg;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AdminGetMoodCanvasDesign200Response &&
    other.id == id &&
    other.title == title &&
    other.category == category &&
    other.difficulty == difficulty &&
    other.regions == regions &&
    other.builtIn == builtIn &&
    other.source_ == source_ &&
    other.licence == licence &&
    other.isActive == isActive &&
    other.updatedAt == updatedAt &&
    other.svg == svg;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (title.hashCode) +
    (category.hashCode) +
    (difficulty.hashCode) +
    (regions.hashCode) +
    (builtIn.hashCode) +
    (source_.hashCode) +
    (licence.hashCode) +
    (isActive.hashCode) +
    (updatedAt.hashCode) +
    (svg.hashCode);

  @override
  String toString() => 'AdminGetMoodCanvasDesign200Response[id=$id, title=$title, category=$category, difficulty=$difficulty, regions=$regions, builtIn=$builtIn, source_=$source_, licence=$licence, isActive=$isActive, updatedAt=$updatedAt, svg=$svg]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'title'] = this.title;
      json[r'category'] = this.category;
      json[r'difficulty'] = this.difficulty;
      json[r'regions'] = this.regions;
      json[r'builtIn'] = this.builtIn;
      json[r'source'] = this.source_;
      json[r'licence'] = this.licence;
      json[r'isActive'] = this.isActive;
      json[r'updatedAt'] = this.updatedAt.toUtc().toIso8601String();
      json[r'svg'] = this.svg;
    return json;
  }

  /// Returns a new [AdminGetMoodCanvasDesign200Response] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AdminGetMoodCanvasDesign200Response? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "AdminGetMoodCanvasDesign200Response[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "AdminGetMoodCanvasDesign200Response[id]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "AdminGetMoodCanvasDesign200Response[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "AdminGetMoodCanvasDesign200Response[title]" has a null value in JSON.');
        assert(json.containsKey(r'category'), 'Required key "AdminGetMoodCanvasDesign200Response[category]" is missing from JSON.');
        assert(json[r'category'] != null, 'Required key "AdminGetMoodCanvasDesign200Response[category]" has a null value in JSON.');
        assert(json.containsKey(r'difficulty'), 'Required key "AdminGetMoodCanvasDesign200Response[difficulty]" is missing from JSON.');
        assert(json[r'difficulty'] != null, 'Required key "AdminGetMoodCanvasDesign200Response[difficulty]" has a null value in JSON.');
        assert(json.containsKey(r'regions'), 'Required key "AdminGetMoodCanvasDesign200Response[regions]" is missing from JSON.');
        assert(json[r'regions'] != null, 'Required key "AdminGetMoodCanvasDesign200Response[regions]" has a null value in JSON.');
        assert(json.containsKey(r'builtIn'), 'Required key "AdminGetMoodCanvasDesign200Response[builtIn]" is missing from JSON.');
        assert(json[r'builtIn'] != null, 'Required key "AdminGetMoodCanvasDesign200Response[builtIn]" has a null value in JSON.');
        assert(json.containsKey(r'source'), 'Required key "AdminGetMoodCanvasDesign200Response[source]" is missing from JSON.');
        assert(json[r'source'] != null, 'Required key "AdminGetMoodCanvasDesign200Response[source]" has a null value in JSON.');
        assert(json.containsKey(r'licence'), 'Required key "AdminGetMoodCanvasDesign200Response[licence]" is missing from JSON.');
        assert(json[r'licence'] != null, 'Required key "AdminGetMoodCanvasDesign200Response[licence]" has a null value in JSON.');
        assert(json.containsKey(r'isActive'), 'Required key "AdminGetMoodCanvasDesign200Response[isActive]" is missing from JSON.');
        assert(json[r'isActive'] != null, 'Required key "AdminGetMoodCanvasDesign200Response[isActive]" has a null value in JSON.');
        assert(json.containsKey(r'updatedAt'), 'Required key "AdminGetMoodCanvasDesign200Response[updatedAt]" is missing from JSON.');
        assert(json[r'updatedAt'] != null, 'Required key "AdminGetMoodCanvasDesign200Response[updatedAt]" has a null value in JSON.');
        assert(json.containsKey(r'svg'), 'Required key "AdminGetMoodCanvasDesign200Response[svg]" is missing from JSON.');
        assert(json[r'svg'] != null, 'Required key "AdminGetMoodCanvasDesign200Response[svg]" has a null value in JSON.');
        return true;
      }());

      return AdminGetMoodCanvasDesign200Response(
        id: mapValueOfType<String>(json, r'id')!,
        title: mapValueOfType<String>(json, r'title')!,
        category: MoodCanvasCategory.fromJson(json[r'category'])!,
        difficulty: MoodCanvasDifficulty.fromJson(json[r'difficulty'])!,
        regions: mapValueOfType<int>(json, r'regions')!,
        builtIn: mapValueOfType<bool>(json, r'builtIn')!,
        source_: mapValueOfType<String>(json, r'source')!,
        licence: mapValueOfType<String>(json, r'licence')!,
        isActive: mapValueOfType<bool>(json, r'isActive')!,
        updatedAt: mapDateTime(json, r'updatedAt', r'')!,
        svg: mapValueOfType<String>(json, r'svg')!,
      );
    }
    return null;
  }

  static List<AdminGetMoodCanvasDesign200Response> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AdminGetMoodCanvasDesign200Response>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AdminGetMoodCanvasDesign200Response.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AdminGetMoodCanvasDesign200Response> mapFromJson(dynamic json) {
    final map = <String, AdminGetMoodCanvasDesign200Response>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AdminGetMoodCanvasDesign200Response.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AdminGetMoodCanvasDesign200Response-objects as value to a dart map
  static Map<String, List<AdminGetMoodCanvasDesign200Response>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AdminGetMoodCanvasDesign200Response>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AdminGetMoodCanvasDesign200Response.listFromJson(entry.value, growable: growable,);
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
    'builtIn',
    'source',
    'licence',
    'isActive',
    'updatedAt',
    'svg',
  };
}

