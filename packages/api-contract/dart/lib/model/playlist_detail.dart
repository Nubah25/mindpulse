//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PlaylistDetail {
  /// Returns a new [PlaylistDetail] instance.
  PlaylistDetail({
    required this.id,
    required this.name,
    this.description,
    this.mood,
    this.coverEmoji,
    required this.trackCount,
    this.createdAt,
    this.updatedAt,
    this.support,
    this.hasSong,
    this.tracks = const [],
  });

  String id;

  String name;

  String? description;

  MusicMood? mood;

  String? coverEmoji;

  int trackCount;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  DateTime? createdAt;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  DateTime? updatedAt;

  /// Create / rename only — the name contains a crisis keyword; offer support
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? support;

  /// Only with `?ref=` — the song is already in this playlist
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? hasSong;

  List<MusicTrack> tracks;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PlaylistDetail &&
    other.id == id &&
    other.name == name &&
    other.description == description &&
    other.mood == mood &&
    other.coverEmoji == coverEmoji &&
    other.trackCount == trackCount &&
    other.createdAt == createdAt &&
    other.updatedAt == updatedAt &&
    other.support == support &&
    other.hasSong == hasSong &&
    _deepEquality.equals(other.tracks, tracks);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (description == null ? 0 : description!.hashCode) +
    (mood == null ? 0 : mood!.hashCode) +
    (coverEmoji == null ? 0 : coverEmoji!.hashCode) +
    (trackCount.hashCode) +
    (createdAt == null ? 0 : createdAt!.hashCode) +
    (updatedAt == null ? 0 : updatedAt!.hashCode) +
    (support == null ? 0 : support!.hashCode) +
    (hasSong == null ? 0 : hasSong!.hashCode) +
    (tracks.hashCode);

  @override
  String toString() => 'PlaylistDetail[id=$id, name=$name, description=$description, mood=$mood, coverEmoji=$coverEmoji, trackCount=$trackCount, createdAt=$createdAt, updatedAt=$updatedAt, support=$support, hasSong=$hasSong, tracks=$tracks]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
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
      json[r'trackCount'] = this.trackCount;
    if (this.createdAt != null) {
      json[r'createdAt'] = this.createdAt!.toUtc().toIso8601String();
    } else {
      json[r'createdAt'] = null;
    }
    if (this.updatedAt != null) {
      json[r'updatedAt'] = this.updatedAt!.toUtc().toIso8601String();
    } else {
      json[r'updatedAt'] = null;
    }
    if (this.support != null) {
      json[r'support'] = this.support;
    } else {
      json[r'support'] = null;
    }
    if (this.hasSong != null) {
      json[r'hasSong'] = this.hasSong;
    } else {
      json[r'hasSong'] = null;
    }
      json[r'tracks'] = this.tracks;
    return json;
  }

  /// Returns a new [PlaylistDetail] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PlaylistDetail? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "PlaylistDetail[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "PlaylistDetail[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "PlaylistDetail[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "PlaylistDetail[name]" has a null value in JSON.');
        assert(json.containsKey(r'trackCount'), 'Required key "PlaylistDetail[trackCount]" is missing from JSON.');
        assert(json[r'trackCount'] != null, 'Required key "PlaylistDetail[trackCount]" has a null value in JSON.');
        assert(json.containsKey(r'tracks'), 'Required key "PlaylistDetail[tracks]" is missing from JSON.');
        assert(json[r'tracks'] != null, 'Required key "PlaylistDetail[tracks]" has a null value in JSON.');
        return true;
      }());

      return PlaylistDetail(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        description: mapValueOfType<String>(json, r'description'),
        mood: MusicMood.fromJson(json[r'mood']),
        coverEmoji: mapValueOfType<String>(json, r'coverEmoji'),
        trackCount: mapValueOfType<int>(json, r'trackCount')!,
        createdAt: mapDateTime(json, r'createdAt', r''),
        updatedAt: mapDateTime(json, r'updatedAt', r''),
        support: mapValueOfType<bool>(json, r'support'),
        hasSong: mapValueOfType<bool>(json, r'hasSong'),
        tracks: MusicTrack.listFromJson(json[r'tracks']),
      );
    }
    return null;
  }

  static List<PlaylistDetail> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PlaylistDetail>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PlaylistDetail.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PlaylistDetail> mapFromJson(dynamic json) {
    final map = <String, PlaylistDetail>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PlaylistDetail.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PlaylistDetail-objects as value to a dart map
  static Map<String, List<PlaylistDetail>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PlaylistDetail>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PlaylistDetail.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'name',
    'trackCount',
    'tracks',
  };
}

