//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicBlockedTrack {
  /// Returns a new [MusicBlockedTrack] instance.
  MusicBlockedTrack({
    required this.ref,
    this.title,
    this.artist,
    this.blockedAt,
  });

  String ref;

  String? title;

  String? artist;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  DateTime? blockedAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicBlockedTrack &&
    other.ref == ref &&
    other.title == title &&
    other.artist == artist &&
    other.blockedAt == blockedAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (ref.hashCode) +
    (title == null ? 0 : title!.hashCode) +
    (artist == null ? 0 : artist!.hashCode) +
    (blockedAt == null ? 0 : blockedAt!.hashCode);

  @override
  String toString() => 'MusicBlockedTrack[ref=$ref, title=$title, artist=$artist, blockedAt=$blockedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'ref'] = this.ref;
    if (this.title != null) {
      json[r'title'] = this.title;
    } else {
      json[r'title'] = null;
    }
    if (this.artist != null) {
      json[r'artist'] = this.artist;
    } else {
      json[r'artist'] = null;
    }
    if (this.blockedAt != null) {
      json[r'blockedAt'] = this.blockedAt!.toUtc().toIso8601String();
    } else {
      json[r'blockedAt'] = null;
    }
    return json;
  }

  /// Returns a new [MusicBlockedTrack] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicBlockedTrack? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'ref'), 'Required key "MusicBlockedTrack[ref]" is missing from JSON.');
        assert(json[r'ref'] != null, 'Required key "MusicBlockedTrack[ref]" has a null value in JSON.');
        return true;
      }());

      return MusicBlockedTrack(
        ref: mapValueOfType<String>(json, r'ref')!,
        title: mapValueOfType<String>(json, r'title'),
        artist: mapValueOfType<String>(json, r'artist'),
        blockedAt: mapDateTime(json, r'blockedAt', r''),
      );
    }
    return null;
  }

  static List<MusicBlockedTrack> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicBlockedTrack>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicBlockedTrack.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicBlockedTrack> mapFromJson(dynamic json) {
    final map = <String, MusicBlockedTrack>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicBlockedTrack.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicBlockedTrack-objects as value to a dart map
  static Map<String, List<MusicBlockedTrack>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicBlockedTrack>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicBlockedTrack.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'ref',
  };
}

