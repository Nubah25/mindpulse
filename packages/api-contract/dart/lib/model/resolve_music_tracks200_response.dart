//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ResolveMusicTracks200Response {
  /// Returns a new [ResolveMusicTracks200Response] instance.
  ResolveMusicTracks200Response({
    this.tracks = const [],
  });

  List<MusicTrack> tracks;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ResolveMusicTracks200Response &&
    _deepEquality.equals(other.tracks, tracks);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (tracks.hashCode);

  @override
  String toString() => 'ResolveMusicTracks200Response[tracks=$tracks]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'tracks'] = this.tracks;
    return json;
  }

  /// Returns a new [ResolveMusicTracks200Response] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ResolveMusicTracks200Response? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'tracks'), 'Required key "ResolveMusicTracks200Response[tracks]" is missing from JSON.');
        assert(json[r'tracks'] != null, 'Required key "ResolveMusicTracks200Response[tracks]" has a null value in JSON.');
        return true;
      }());

      return ResolveMusicTracks200Response(
        tracks: MusicTrack.listFromJson(json[r'tracks']),
      );
    }
    return null;
  }

  static List<ResolveMusicTracks200Response> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ResolveMusicTracks200Response>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ResolveMusicTracks200Response.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ResolveMusicTracks200Response> mapFromJson(dynamic json) {
    final map = <String, ResolveMusicTracks200Response>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ResolveMusicTracks200Response.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ResolveMusicTracks200Response-objects as value to a dart map
  static Map<String, List<ResolveMusicTracks200Response>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ResolveMusicTracks200Response>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ResolveMusicTracks200Response.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'tracks',
  };
}

