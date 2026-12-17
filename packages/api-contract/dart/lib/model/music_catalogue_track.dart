//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicCatalogueTrack {
  /// Returns a new [MusicCatalogueTrack] instance.
  MusicCatalogueTrack({
    required this.ref,
    required this.title,
    required this.artist,
    required this.artworkUrl,
    required this.artworkUrlLarge,
    required this.durationSec,
    required this.genre,
    required this.mood,
    required this.providerName,
    required this.providerUrl,
    required this.licence,
    required this.inLibrary,
  });

  /// provider:id, e.g. audius:D7KyD, jamendo:1234, local:calm-morning
  String ref;

  String title;

  String artist;

  String? artworkUrl;

  String? artworkUrlLarge;

  int durationSec;

  String? genre;

  String? mood;

  String providerName;

  /// The song's page at the provider (attribution link)
  String providerUrl;

  MusicLicence? licence;

  bool inLibrary;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicCatalogueTrack &&
    other.ref == ref &&
    other.title == title &&
    other.artist == artist &&
    other.artworkUrl == artworkUrl &&
    other.artworkUrlLarge == artworkUrlLarge &&
    other.durationSec == durationSec &&
    other.genre == genre &&
    other.mood == mood &&
    other.providerName == providerName &&
    other.providerUrl == providerUrl &&
    other.licence == licence &&
    other.inLibrary == inLibrary;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (ref.hashCode) +
    (title.hashCode) +
    (artist.hashCode) +
    (artworkUrl == null ? 0 : artworkUrl!.hashCode) +
    (artworkUrlLarge == null ? 0 : artworkUrlLarge!.hashCode) +
    (durationSec.hashCode) +
    (genre == null ? 0 : genre!.hashCode) +
    (mood == null ? 0 : mood!.hashCode) +
    (providerName.hashCode) +
    (providerUrl.hashCode) +
    (licence == null ? 0 : licence!.hashCode) +
    (inLibrary.hashCode);

  @override
  String toString() => 'MusicCatalogueTrack[ref=$ref, title=$title, artist=$artist, artworkUrl=$artworkUrl, artworkUrlLarge=$artworkUrlLarge, durationSec=$durationSec, genre=$genre, mood=$mood, providerName=$providerName, providerUrl=$providerUrl, licence=$licence, inLibrary=$inLibrary]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'ref'] = this.ref;
      json[r'title'] = this.title;
      json[r'artist'] = this.artist;
    if (this.artworkUrl != null) {
      json[r'artworkUrl'] = this.artworkUrl;
    } else {
      json[r'artworkUrl'] = null;
    }
    if (this.artworkUrlLarge != null) {
      json[r'artworkUrlLarge'] = this.artworkUrlLarge;
    } else {
      json[r'artworkUrlLarge'] = null;
    }
      json[r'durationSec'] = this.durationSec;
    if (this.genre != null) {
      json[r'genre'] = this.genre;
    } else {
      json[r'genre'] = null;
    }
    if (this.mood != null) {
      json[r'mood'] = this.mood;
    } else {
      json[r'mood'] = null;
    }
      json[r'providerName'] = this.providerName;
      json[r'providerUrl'] = this.providerUrl;
    if (this.licence != null) {
      json[r'licence'] = this.licence;
    } else {
      json[r'licence'] = null;
    }
      json[r'inLibrary'] = this.inLibrary;
    return json;
  }

  /// Returns a new [MusicCatalogueTrack] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicCatalogueTrack? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'ref'), 'Required key "MusicCatalogueTrack[ref]" is missing from JSON.');
        assert(json[r'ref'] != null, 'Required key "MusicCatalogueTrack[ref]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "MusicCatalogueTrack[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "MusicCatalogueTrack[title]" has a null value in JSON.');
        assert(json.containsKey(r'artist'), 'Required key "MusicCatalogueTrack[artist]" is missing from JSON.');
        assert(json[r'artist'] != null, 'Required key "MusicCatalogueTrack[artist]" has a null value in JSON.');
        assert(json.containsKey(r'artworkUrl'), 'Required key "MusicCatalogueTrack[artworkUrl]" is missing from JSON.');
        assert(json.containsKey(r'artworkUrlLarge'), 'Required key "MusicCatalogueTrack[artworkUrlLarge]" is missing from JSON.');
        assert(json.containsKey(r'durationSec'), 'Required key "MusicCatalogueTrack[durationSec]" is missing from JSON.');
        assert(json[r'durationSec'] != null, 'Required key "MusicCatalogueTrack[durationSec]" has a null value in JSON.');
        assert(json.containsKey(r'genre'), 'Required key "MusicCatalogueTrack[genre]" is missing from JSON.');
        assert(json.containsKey(r'mood'), 'Required key "MusicCatalogueTrack[mood]" is missing from JSON.');
        assert(json.containsKey(r'providerName'), 'Required key "MusicCatalogueTrack[providerName]" is missing from JSON.');
        assert(json[r'providerName'] != null, 'Required key "MusicCatalogueTrack[providerName]" has a null value in JSON.');
        assert(json.containsKey(r'providerUrl'), 'Required key "MusicCatalogueTrack[providerUrl]" is missing from JSON.');
        assert(json[r'providerUrl'] != null, 'Required key "MusicCatalogueTrack[providerUrl]" has a null value in JSON.');
        assert(json.containsKey(r'licence'), 'Required key "MusicCatalogueTrack[licence]" is missing from JSON.');
        assert(json.containsKey(r'inLibrary'), 'Required key "MusicCatalogueTrack[inLibrary]" is missing from JSON.');
        assert(json[r'inLibrary'] != null, 'Required key "MusicCatalogueTrack[inLibrary]" has a null value in JSON.');
        return true;
      }());

      return MusicCatalogueTrack(
        ref: mapValueOfType<String>(json, r'ref')!,
        title: mapValueOfType<String>(json, r'title')!,
        artist: mapValueOfType<String>(json, r'artist')!,
        artworkUrl: mapValueOfType<String>(json, r'artworkUrl'),
        artworkUrlLarge: mapValueOfType<String>(json, r'artworkUrlLarge'),
        durationSec: mapValueOfType<int>(json, r'durationSec')!,
        genre: mapValueOfType<String>(json, r'genre'),
        mood: mapValueOfType<String>(json, r'mood'),
        providerName: mapValueOfType<String>(json, r'providerName')!,
        providerUrl: mapValueOfType<String>(json, r'providerUrl')!,
        licence: MusicLicence.fromJson(json[r'licence']),
        inLibrary: mapValueOfType<bool>(json, r'inLibrary')!,
      );
    }
    return null;
  }

  static List<MusicCatalogueTrack> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicCatalogueTrack>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicCatalogueTrack.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicCatalogueTrack> mapFromJson(dynamic json) {
    final map = <String, MusicCatalogueTrack>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicCatalogueTrack.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicCatalogueTrack-objects as value to a dart map
  static Map<String, List<MusicCatalogueTrack>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicCatalogueTrack>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicCatalogueTrack.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'ref',
    'title',
    'artist',
    'artworkUrl',
    'artworkUrlLarge',
    'durationSec',
    'genre',
    'mood',
    'providerName',
    'providerUrl',
    'licence',
    'inLibrary',
  };
}

