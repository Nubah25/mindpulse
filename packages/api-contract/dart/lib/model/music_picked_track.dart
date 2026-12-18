//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicPickedTrack {
  /// Returns a new [MusicPickedTrack] instance.
  MusicPickedTrack({
    required this.ref,
    required this.title,
    required this.artist,
    required this.providerName,
    required this.durationSec,
  });

  String ref;

  String title;

  String artist;

  String providerName;

  int durationSec;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicPickedTrack &&
    other.ref == ref &&
    other.title == title &&
    other.artist == artist &&
    other.providerName == providerName &&
    other.durationSec == durationSec;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (ref.hashCode) +
    (title.hashCode) +
    (artist.hashCode) +
    (providerName.hashCode) +
    (durationSec.hashCode);

  @override
  String toString() => 'MusicPickedTrack[ref=$ref, title=$title, artist=$artist, providerName=$providerName, durationSec=$durationSec]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'ref'] = this.ref;
      json[r'title'] = this.title;
      json[r'artist'] = this.artist;
      json[r'providerName'] = this.providerName;
      json[r'durationSec'] = this.durationSec;
    return json;
  }

  /// Returns a new [MusicPickedTrack] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicPickedTrack? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'ref'), 'Required key "MusicPickedTrack[ref]" is missing from JSON.');
        assert(json[r'ref'] != null, 'Required key "MusicPickedTrack[ref]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "MusicPickedTrack[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "MusicPickedTrack[title]" has a null value in JSON.');
        assert(json.containsKey(r'artist'), 'Required key "MusicPickedTrack[artist]" is missing from JSON.');
        assert(json[r'artist'] != null, 'Required key "MusicPickedTrack[artist]" has a null value in JSON.');
        assert(json.containsKey(r'providerName'), 'Required key "MusicPickedTrack[providerName]" is missing from JSON.');
        assert(json[r'providerName'] != null, 'Required key "MusicPickedTrack[providerName]" has a null value in JSON.');
        assert(json.containsKey(r'durationSec'), 'Required key "MusicPickedTrack[durationSec]" is missing from JSON.');
        assert(json[r'durationSec'] != null, 'Required key "MusicPickedTrack[durationSec]" has a null value in JSON.');
        return true;
      }());

      return MusicPickedTrack(
        ref: mapValueOfType<String>(json, r'ref')!,
        title: mapValueOfType<String>(json, r'title')!,
        artist: mapValueOfType<String>(json, r'artist')!,
        providerName: mapValueOfType<String>(json, r'providerName')!,
        durationSec: mapValueOfType<int>(json, r'durationSec')!,
      );
    }
    return null;
  }

  static List<MusicPickedTrack> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicPickedTrack>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicPickedTrack.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicPickedTrack> mapFromJson(dynamic json) {
    final map = <String, MusicPickedTrack>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicPickedTrack.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicPickedTrack-objects as value to a dart map
  static Map<String, List<MusicPickedTrack>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicPickedTrack>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicPickedTrack.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'ref',
    'title',
    'artist',
    'providerName',
    'durationSec',
  };
}

