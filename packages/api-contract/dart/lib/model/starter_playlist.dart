//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StarterPlaylist {
  /// Returns a new [StarterPlaylist] instance.
  StarterPlaylist({
    required this.key,
    required this.name,
    required this.nameBn,
    required this.coverEmoji,
    required this.mood,
    this.tracks = const [],
  });

  String key;

  String name;

  String nameBn;

  String coverEmoji;

  MusicMood mood;

  List<MusicTrack> tracks;

  @override
  bool operator ==(Object other) => identical(this, other) || other is StarterPlaylist &&
    other.key == key &&
    other.name == name &&
    other.nameBn == nameBn &&
    other.coverEmoji == coverEmoji &&
    other.mood == mood &&
    _deepEquality.equals(other.tracks, tracks);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (key.hashCode) +
    (name.hashCode) +
    (nameBn.hashCode) +
    (coverEmoji.hashCode) +
    (mood.hashCode) +
    (tracks.hashCode);

  @override
  String toString() => 'StarterPlaylist[key=$key, name=$name, nameBn=$nameBn, coverEmoji=$coverEmoji, mood=$mood, tracks=$tracks]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'key'] = this.key;
      json[r'name'] = this.name;
      json[r'nameBn'] = this.nameBn;
      json[r'coverEmoji'] = this.coverEmoji;
      json[r'mood'] = this.mood;
      json[r'tracks'] = this.tracks;
    return json;
  }

  /// Returns a new [StarterPlaylist] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StarterPlaylist? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'key'), 'Required key "StarterPlaylist[key]" is missing from JSON.');
        assert(json[r'key'] != null, 'Required key "StarterPlaylist[key]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "StarterPlaylist[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "StarterPlaylist[name]" has a null value in JSON.');
        assert(json.containsKey(r'nameBn'), 'Required key "StarterPlaylist[nameBn]" is missing from JSON.');
        assert(json[r'nameBn'] != null, 'Required key "StarterPlaylist[nameBn]" has a null value in JSON.');
        assert(json.containsKey(r'coverEmoji'), 'Required key "StarterPlaylist[coverEmoji]" is missing from JSON.');
        assert(json[r'coverEmoji'] != null, 'Required key "StarterPlaylist[coverEmoji]" has a null value in JSON.');
        assert(json.containsKey(r'mood'), 'Required key "StarterPlaylist[mood]" is missing from JSON.');
        assert(json[r'mood'] != null, 'Required key "StarterPlaylist[mood]" has a null value in JSON.');
        assert(json.containsKey(r'tracks'), 'Required key "StarterPlaylist[tracks]" is missing from JSON.');
        assert(json[r'tracks'] != null, 'Required key "StarterPlaylist[tracks]" has a null value in JSON.');
        return true;
      }());

      return StarterPlaylist(
        key: mapValueOfType<String>(json, r'key')!,
        name: mapValueOfType<String>(json, r'name')!,
        nameBn: mapValueOfType<String>(json, r'nameBn')!,
        coverEmoji: mapValueOfType<String>(json, r'coverEmoji')!,
        mood: MusicMood.fromJson(json[r'mood'])!,
        tracks: MusicTrack.listFromJson(json[r'tracks']),
      );
    }
    return null;
  }

  static List<StarterPlaylist> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <StarterPlaylist>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StarterPlaylist.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StarterPlaylist> mapFromJson(dynamic json) {
    final map = <String, StarterPlaylist>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StarterPlaylist.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StarterPlaylist-objects as value to a dart map
  static Map<String, List<StarterPlaylist>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<StarterPlaylist>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StarterPlaylist.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'key',
    'name',
    'nameBn',
    'coverEmoji',
    'mood',
    'tracks',
  };
}

