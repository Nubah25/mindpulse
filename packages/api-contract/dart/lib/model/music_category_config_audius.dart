//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicCategoryConfigAudius {
  /// Returns a new [MusicCategoryConfigAudius] instance.
  MusicCategoryConfigAudius({
    this.genres = const [],
    this.moods = const [],
    this.words = const [],
  });

  List<String> genres;

  List<String> moods;

  List<String> words;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicCategoryConfigAudius &&
    _deepEquality.equals(other.genres, genres) &&
    _deepEquality.equals(other.moods, moods) &&
    _deepEquality.equals(other.words, words);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (genres.hashCode) +
    (moods.hashCode) +
    (words.hashCode);

  @override
  String toString() => 'MusicCategoryConfigAudius[genres=$genres, moods=$moods, words=$words]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'genres'] = this.genres;
      json[r'moods'] = this.moods;
      json[r'words'] = this.words;
    return json;
  }

  /// Returns a new [MusicCategoryConfigAudius] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicCategoryConfigAudius? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'genres'), 'Required key "MusicCategoryConfigAudius[genres]" is missing from JSON.');
        assert(json[r'genres'] != null, 'Required key "MusicCategoryConfigAudius[genres]" has a null value in JSON.');
        assert(json.containsKey(r'moods'), 'Required key "MusicCategoryConfigAudius[moods]" is missing from JSON.');
        assert(json[r'moods'] != null, 'Required key "MusicCategoryConfigAudius[moods]" has a null value in JSON.');
        assert(json.containsKey(r'words'), 'Required key "MusicCategoryConfigAudius[words]" is missing from JSON.');
        assert(json[r'words'] != null, 'Required key "MusicCategoryConfigAudius[words]" has a null value in JSON.');
        return true;
      }());

      return MusicCategoryConfigAudius(
        genres: json[r'genres'] is Iterable
            ? (json[r'genres'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        moods: json[r'moods'] is Iterable
            ? (json[r'moods'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        words: json[r'words'] is Iterable
            ? (json[r'words'] as Iterable).cast<String>().toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<MusicCategoryConfigAudius> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicCategoryConfigAudius>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicCategoryConfigAudius.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicCategoryConfigAudius> mapFromJson(dynamic json) {
    final map = <String, MusicCategoryConfigAudius>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicCategoryConfigAudius.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicCategoryConfigAudius-objects as value to a dart map
  static Map<String, List<MusicCategoryConfigAudius>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicCategoryConfigAudius>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicCategoryConfigAudius.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'genres',
    'moods',
    'words',
  };
}

