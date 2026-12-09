//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PlaylistPatch {
  /// Returns a new [PlaylistPatch] instance.
  PlaylistPatch({
    this.name,
    this.description,
    this.mood,
    this.coverEmoji,
  });

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? name;

  String? description;

  MusicMood? mood;

  String? coverEmoji;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PlaylistPatch &&
    other.name == name &&
    other.description == description &&
    other.mood == mood &&
    other.coverEmoji == coverEmoji;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (name == null ? 0 : name!.hashCode) +
    (description == null ? 0 : description!.hashCode) +
    (mood == null ? 0 : mood!.hashCode) +
    (coverEmoji == null ? 0 : coverEmoji!.hashCode);

  @override
  String toString() => 'PlaylistPatch[name=$name, description=$description, mood=$mood, coverEmoji=$coverEmoji]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.name != null) {
      json[r'name'] = this.name;
    } else {
      json[r'name'] = null;
    }
    if (this.description != null) {
      json[r'description'] = this.description;
    } else {
      json[r'description'] = null;
    }
    if (this.mood != null) {
      json[r'mood'] = this.mood;
    } else {
      json[r'mood'] = null;
    }
    if (this.coverEmoji != null) {
      json[r'coverEmoji'] = this.coverEmoji;
    } else {
      json[r'coverEmoji'] = null;
    }
    return json;
  }

  /// Returns a new [PlaylistPatch] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PlaylistPatch? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return PlaylistPatch(
        name: mapValueOfType<String>(json, r'name'),
        description: mapValueOfType<String>(json, r'description'),
        mood: MusicMood.fromJson(json[r'mood']),
        coverEmoji: mapValueOfType<String>(json, r'coverEmoji'),
      );
    }
    return null;
  }

  static List<PlaylistPatch> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PlaylistPatch>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PlaylistPatch.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PlaylistPatch> mapFromJson(dynamic json) {
    final map = <String, PlaylistPatch>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PlaylistPatch.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PlaylistPatch-objects as value to a dart map
  static Map<String, List<PlaylistPatch>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PlaylistPatch>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PlaylistPatch.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}

