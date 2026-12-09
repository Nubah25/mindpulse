//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PlaylistList {
  /// Returns a new [PlaylistList] instance.
  PlaylistList({
    this.playlists = const [],
    this.starters = const [],
  });

  List<PlaylistSummary> playlists;

  List<StarterPlaylist> starters;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PlaylistList &&
    _deepEquality.equals(other.playlists, playlists) &&
    _deepEquality.equals(other.starters, starters);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (playlists.hashCode) +
    (starters.hashCode);

  @override
  String toString() => 'PlaylistList[playlists=$playlists, starters=$starters]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'playlists'] = this.playlists;
      json[r'starters'] = this.starters;
    return json;
  }

  /// Returns a new [PlaylistList] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PlaylistList? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'playlists'), 'Required key "PlaylistList[playlists]" is missing from JSON.');
        assert(json[r'playlists'] != null, 'Required key "PlaylistList[playlists]" has a null value in JSON.');
        assert(json.containsKey(r'starters'), 'Required key "PlaylistList[starters]" is missing from JSON.');
        assert(json[r'starters'] != null, 'Required key "PlaylistList[starters]" has a null value in JSON.');
        return true;
      }());

      return PlaylistList(
        playlists: PlaylistSummary.listFromJson(json[r'playlists']),
        starters: StarterPlaylist.listFromJson(json[r'starters']),
      );
    }
    return null;
  }

  static List<PlaylistList> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PlaylistList>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PlaylistList.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PlaylistList> mapFromJson(dynamic json) {
    final map = <String, PlaylistList>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PlaylistList.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PlaylistList-objects as value to a dart map
  static Map<String, List<PlaylistList>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PlaylistList>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PlaylistList.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'playlists',
    'starters',
  };
}

