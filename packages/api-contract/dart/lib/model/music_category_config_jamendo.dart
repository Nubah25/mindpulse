//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicCategoryConfigJamendo {
  /// Returns a new [MusicCategoryConfigJamendo] instance.
  MusicCategoryConfigJamendo({
    this.tags = const [],
    this.words = const [],
  });

  List<String> tags;

  /// Search words, for music Jamendo's tags don't describe
  List<String> words;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicCategoryConfigJamendo &&
    _deepEquality.equals(other.tags, tags) &&
    _deepEquality.equals(other.words, words);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (tags.hashCode) +
    (words.hashCode);

  @override
  String toString() => 'MusicCategoryConfigJamendo[tags=$tags, words=$words]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'tags'] = this.tags;
      json[r'words'] = this.words;
    return json;
  }

  /// Returns a new [MusicCategoryConfigJamendo] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicCategoryConfigJamendo? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'tags'), 'Required key "MusicCategoryConfigJamendo[tags]" is missing from JSON.');
        assert(json[r'tags'] != null, 'Required key "MusicCategoryConfigJamendo[tags]" has a null value in JSON.');
        return true;
      }());

      return MusicCategoryConfigJamendo(
        tags: json[r'tags'] is Iterable
            ? (json[r'tags'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        words: json[r'words'] is Iterable
            ? (json[r'words'] as Iterable).cast<String>().toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<MusicCategoryConfigJamendo> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicCategoryConfigJamendo>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicCategoryConfigJamendo.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicCategoryConfigJamendo> mapFromJson(dynamic json) {
    final map = <String, MusicCategoryConfigJamendo>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicCategoryConfigJamendo.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicCategoryConfigJamendo-objects as value to a dart map
  static Map<String, List<MusicCategoryConfigJamendo>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicCategoryConfigJamendo>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicCategoryConfigJamendo.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'tags',
  };
}

