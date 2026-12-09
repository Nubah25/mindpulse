//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PlaylistInput {
  /// Returns a new [PlaylistInput] instance.
  PlaylistInput({
    required this.name,
    this.description,
    this.mood,
    this.coverEmoji,
    this.fromStarter,
    this.trackIds = const [],
  });

  String name;

  String? description;

  MusicMood? mood;

  String? coverEmoji;

  /// Copy a starter playlist by key
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? fromStarter;

  /// Initial tracks, in order (e.g. \"save this mix as a playlist\")
  List<String> trackIds;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PlaylistInput &&
    other.name == name &&
    other.description == description &&
    other.mood == mood &&
    other.coverEmoji == coverEmoji &&
    other.fromStarter == fromStarter &&
    _deepEquality.equals(other.trackIds, trackIds);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (name.hashCode) +
    (description == null ? 0 : description!.hashCode) +
    (mood == null ? 0 : mood!.hashCode) +
    (coverEmoji == null ? 0 : coverEmoji!.hashCode) +
    (fromStarter == null ? 0 : fromStarter!.hashCode) +
    (trackIds.hashCode);

  @override
  String toString() => 'PlaylistInput[name=$name, description=$description, mood=$mood, coverEmoji=$coverEmoji, fromStarter=$fromStarter, trackIds=$trackIds]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'name'] = this.name;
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
    if (this.fromStarter != null) {
      json[r'fromStarter'] = this.fromStarter;
    } else {
      json[r'fromStarter'] = null;
    }
      json[r'trackIds'] = this.trackIds;
    return json;
  }

  /// Returns a new [PlaylistInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PlaylistInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'name'), 'Required key "PlaylistInput[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "PlaylistInput[name]" has a null value in JSON.');
        return true;
      }());

      return PlaylistInput(
        name: mapValueOfType<String>(json, r'name')!,
        description: mapValueOfType<String>(json, r'description'),
        mood: MusicMood.fromJson(json[r'mood']),
        coverEmoji: mapValueOfType<String>(json, r'coverEmoji'),
        fromStarter: mapValueOfType<String>(json, r'fromStarter'),
        trackIds: json[r'trackIds'] is Iterable
            ? (json[r'trackIds'] as Iterable).cast<String>().toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<PlaylistInput> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PlaylistInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PlaylistInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PlaylistInput> mapFromJson(dynamic json) {
    final map = <String, PlaylistInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PlaylistInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PlaylistInput-objects as value to a dart map
  static Map<String, List<PlaylistInput>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PlaylistInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PlaylistInput.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
  };
}

