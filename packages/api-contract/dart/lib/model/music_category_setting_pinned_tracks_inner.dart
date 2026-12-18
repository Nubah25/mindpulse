//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicCategorySettingPinnedTracksInner {
  /// Returns a new [MusicCategorySettingPinnedTracksInner] instance.
  MusicCategorySettingPinnedTracksInner({
    required this.ref,
    required this.title,
    required this.artist,
    required this.providerName,
    required this.available,
  });

  String ref;

  String? title;

  String? artist;

  String? providerName;

  bool available;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicCategorySettingPinnedTracksInner &&
    other.ref == ref &&
    other.title == title &&
    other.artist == artist &&
    other.providerName == providerName &&
    other.available == available;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (ref.hashCode) +
    (title == null ? 0 : title!.hashCode) +
    (artist == null ? 0 : artist!.hashCode) +
    (providerName == null ? 0 : providerName!.hashCode) +
    (available.hashCode);

  @override
  String toString() => 'MusicCategorySettingPinnedTracksInner[ref=$ref, title=$title, artist=$artist, providerName=$providerName, available=$available]';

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
    if (this.providerName != null) {
      json[r'providerName'] = this.providerName;
    } else {
      json[r'providerName'] = null;
    }
      json[r'available'] = this.available;
    return json;
  }

  /// Returns a new [MusicCategorySettingPinnedTracksInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicCategorySettingPinnedTracksInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'ref'), 'Required key "MusicCategorySettingPinnedTracksInner[ref]" is missing from JSON.');
        assert(json[r'ref'] != null, 'Required key "MusicCategorySettingPinnedTracksInner[ref]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "MusicCategorySettingPinnedTracksInner[title]" is missing from JSON.');
        assert(json.containsKey(r'artist'), 'Required key "MusicCategorySettingPinnedTracksInner[artist]" is missing from JSON.');
        assert(json.containsKey(r'providerName'), 'Required key "MusicCategorySettingPinnedTracksInner[providerName]" is missing from JSON.');
        assert(json.containsKey(r'available'), 'Required key "MusicCategorySettingPinnedTracksInner[available]" is missing from JSON.');
        assert(json[r'available'] != null, 'Required key "MusicCategorySettingPinnedTracksInner[available]" has a null value in JSON.');
        return true;
      }());

      return MusicCategorySettingPinnedTracksInner(
        ref: mapValueOfType<String>(json, r'ref')!,
        title: mapValueOfType<String>(json, r'title'),
        artist: mapValueOfType<String>(json, r'artist'),
        providerName: mapValueOfType<String>(json, r'providerName'),
        available: mapValueOfType<bool>(json, r'available')!,
      );
    }
    return null;
  }

  static List<MusicCategorySettingPinnedTracksInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicCategorySettingPinnedTracksInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicCategorySettingPinnedTracksInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicCategorySettingPinnedTracksInner> mapFromJson(dynamic json) {
    final map = <String, MusicCategorySettingPinnedTracksInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicCategorySettingPinnedTracksInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicCategorySettingPinnedTracksInner-objects as value to a dart map
  static Map<String, List<MusicCategorySettingPinnedTracksInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicCategorySettingPinnedTracksInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicCategorySettingPinnedTracksInner.listFromJson(entry.value, growable: growable,);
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
    'available',
  };
}

