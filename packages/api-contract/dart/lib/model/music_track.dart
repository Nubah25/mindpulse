//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicTrack {
  /// Returns a new [MusicTrack] instance.
  MusicTrack({
    required this.id,
    this.ref,
    this.available,
    required this.source_,
    required this.externalId,
    required this.title,
    required this.artist,
    this.durationSec,
    this.artworkUrl,
    this.streamUrl,
    this.licence,
    this.pageUrl,
    this.moodTags = const [],
    required this.energy,
    required this.instrumental,
    required this.favourite,
    required this.opinion,
  });

  String id;

  /// The song's catalogue reference (\"audius:D7KyD\", \"local:soft-morning\")
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? ref;

  /// False when the provider said the song is gone (shown greyed with Remove)
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? available;

  /// bundled = composed for MindPulse (CC0, shipped with the apps); jamendo = Creative Commons stream; audius = Audius (Open Music License); youtube = YouTube's own player only
  MusicTrackSource_Enum source_;

  /// Bundled file name, Jamendo track id, or YouTube video id
  String externalId;

  String title;

  String artist;

  int? durationSec;

  String? artworkUrl;

  /// Direct audio (null for YouTube); bundled tracks are relative to the web origin
  String? streamUrl;

  String? licence;

  String? pageUrl;

  List<MusicMood> moodTags;

  /// Minimum value: 0
  /// Maximum value: 4
  int energy;

  bool instrumental;

  bool favourite;

  MusicTrackOpinionEnum? opinion;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicTrack &&
    other.id == id &&
    other.ref == ref &&
    other.available == available &&
    other.source_ == source_ &&
    other.externalId == externalId &&
    other.title == title &&
    other.artist == artist &&
    other.durationSec == durationSec &&
    other.artworkUrl == artworkUrl &&
    other.streamUrl == streamUrl &&
    other.licence == licence &&
    other.pageUrl == pageUrl &&
    _deepEquality.equals(other.moodTags, moodTags) &&
    other.energy == energy &&
    other.instrumental == instrumental &&
    other.favourite == favourite &&
    other.opinion == opinion;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (ref == null ? 0 : ref!.hashCode) +
    (available == null ? 0 : available!.hashCode) +
    (source_.hashCode) +
    (externalId.hashCode) +
    (title.hashCode) +
    (artist.hashCode) +
    (durationSec == null ? 0 : durationSec!.hashCode) +
    (artworkUrl == null ? 0 : artworkUrl!.hashCode) +
    (streamUrl == null ? 0 : streamUrl!.hashCode) +
    (licence == null ? 0 : licence!.hashCode) +
    (pageUrl == null ? 0 : pageUrl!.hashCode) +
    (moodTags.hashCode) +
    (energy.hashCode) +
    (instrumental.hashCode) +
    (favourite.hashCode) +
    (opinion == null ? 0 : opinion!.hashCode);

  @override
  String toString() => 'MusicTrack[id=$id, ref=$ref, available=$available, source_=$source_, externalId=$externalId, title=$title, artist=$artist, durationSec=$durationSec, artworkUrl=$artworkUrl, streamUrl=$streamUrl, licence=$licence, pageUrl=$pageUrl, moodTags=$moodTags, energy=$energy, instrumental=$instrumental, favourite=$favourite, opinion=$opinion]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
    if (this.ref != null) {
      json[r'ref'] = this.ref;
    } else {
      json[r'ref'] = null;
    }
    if (this.available != null) {
      json[r'available'] = this.available;
    } else {
      json[r'available'] = null;
    }
      json[r'source'] = this.source_;
      json[r'externalId'] = this.externalId;
      json[r'title'] = this.title;
      json[r'artist'] = this.artist;
    if (this.durationSec != null) {
      json[r'durationSec'] = this.durationSec;
    } else {
      json[r'durationSec'] = null;
    }
    if (this.artworkUrl != null) {
      json[r'artworkUrl'] = this.artworkUrl;
    } else {
      json[r'artworkUrl'] = null;
    }
    if (this.streamUrl != null) {
      json[r'streamUrl'] = this.streamUrl;
    } else {
      json[r'streamUrl'] = null;
    }
    if (this.licence != null) {
      json[r'licence'] = this.licence;
    } else {
      json[r'licence'] = null;
    }
    if (this.pageUrl != null) {
      json[r'pageUrl'] = this.pageUrl;
    } else {
      json[r'pageUrl'] = null;
    }
      json[r'moodTags'] = this.moodTags;
      json[r'energy'] = this.energy;
      json[r'instrumental'] = this.instrumental;
      json[r'favourite'] = this.favourite;
    if (this.opinion != null) {
      json[r'opinion'] = this.opinion;
    } else {
      json[r'opinion'] = null;
    }
    return json;
  }

  /// Returns a new [MusicTrack] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicTrack? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "MusicTrack[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "MusicTrack[id]" has a null value in JSON.');
        assert(json.containsKey(r'source'), 'Required key "MusicTrack[source]" is missing from JSON.');
        assert(json[r'source'] != null, 'Required key "MusicTrack[source]" has a null value in JSON.');
        assert(json.containsKey(r'externalId'), 'Required key "MusicTrack[externalId]" is missing from JSON.');
        assert(json[r'externalId'] != null, 'Required key "MusicTrack[externalId]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "MusicTrack[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "MusicTrack[title]" has a null value in JSON.');
        assert(json.containsKey(r'artist'), 'Required key "MusicTrack[artist]" is missing from JSON.');
        assert(json[r'artist'] != null, 'Required key "MusicTrack[artist]" has a null value in JSON.');
        assert(json.containsKey(r'moodTags'), 'Required key "MusicTrack[moodTags]" is missing from JSON.');
        assert(json[r'moodTags'] != null, 'Required key "MusicTrack[moodTags]" has a null value in JSON.');
        assert(json.containsKey(r'energy'), 'Required key "MusicTrack[energy]" is missing from JSON.');
        assert(json[r'energy'] != null, 'Required key "MusicTrack[energy]" has a null value in JSON.');
        assert(json.containsKey(r'instrumental'), 'Required key "MusicTrack[instrumental]" is missing from JSON.');
        assert(json[r'instrumental'] != null, 'Required key "MusicTrack[instrumental]" has a null value in JSON.');
        assert(json.containsKey(r'favourite'), 'Required key "MusicTrack[favourite]" is missing from JSON.');
        assert(json[r'favourite'] != null, 'Required key "MusicTrack[favourite]" has a null value in JSON.');
        assert(json.containsKey(r'opinion'), 'Required key "MusicTrack[opinion]" is missing from JSON.');
        return true;
      }());

      return MusicTrack(
        id: mapValueOfType<String>(json, r'id')!,
        ref: mapValueOfType<String>(json, r'ref'),
        available: mapValueOfType<bool>(json, r'available'),
        source_: MusicTrackSource_Enum.fromJson(json[r'source'])!,
        externalId: mapValueOfType<String>(json, r'externalId')!,
        title: mapValueOfType<String>(json, r'title')!,
        artist: mapValueOfType<String>(json, r'artist')!,
        durationSec: mapValueOfType<int>(json, r'durationSec'),
        artworkUrl: mapValueOfType<String>(json, r'artworkUrl'),
        streamUrl: mapValueOfType<String>(json, r'streamUrl'),
        licence: mapValueOfType<String>(json, r'licence'),
        pageUrl: mapValueOfType<String>(json, r'pageUrl'),
        moodTags: MusicMood.listFromJson(json[r'moodTags']),
        energy: mapValueOfType<int>(json, r'energy')!,
        instrumental: mapValueOfType<bool>(json, r'instrumental')!,
        favourite: mapValueOfType<bool>(json, r'favourite')!,
        opinion: MusicTrackOpinionEnum.fromJson(json[r'opinion']),
      );
    }
    return null;
  }

  static List<MusicTrack> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicTrack>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicTrack.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicTrack> mapFromJson(dynamic json) {
    final map = <String, MusicTrack>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicTrack.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicTrack-objects as value to a dart map
  static Map<String, List<MusicTrack>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicTrack>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicTrack.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'source',
    'externalId',
    'title',
    'artist',
    'moodTags',
    'energy',
    'instrumental',
    'favourite',
    'opinion',
  };
}

/// bundled = composed for MindPulse (CC0, shipped with the apps); jamendo = Creative Commons stream; audius = Audius (Open Music License); youtube = YouTube's own player only
enum MusicTrackSource_Enum {
  bundled._(r'bundled'),
  jamendo._(r'jamendo'),
  audius._(r'audius'),
  youtube._(r'youtube'),
  ;

  /// Instantiate a new enum with the provided value.
  const MusicTrackSource_Enum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [MusicTrackSource_Enum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static MusicTrackSource_Enum? fromJson(dynamic value) => MusicTrackSource_EnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [MusicTrackSource_Enum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<MusicTrackSource_Enum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicTrackSource_Enum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicTrackSource_Enum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [MusicTrackSource_Enum] to String,
/// and [decode] dynamic data back to [MusicTrackSource_Enum].
class MusicTrackSource_EnumTypeTransformer {
  factory MusicTrackSource_EnumTypeTransformer() => _instance ??= const MusicTrackSource_EnumTypeTransformer._();

  const MusicTrackSource_EnumTypeTransformer._();

  String encode(MusicTrackSource_Enum data) => data._value;

  /// Returns the instance of [MusicTrackSource_Enum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  MusicTrackSource_Enum? decode(dynamic data, {bool allowNull = true}) {
    if (data is MusicTrackSource_Enum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'bundled': return MusicTrackSource_Enum.bundled;
        case r'jamendo': return MusicTrackSource_Enum.jamendo;
        case r'audius': return MusicTrackSource_Enum.audius;
        case r'youtube': return MusicTrackSource_Enum.youtube;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static MusicTrackSource_EnumTypeTransformer? _instance;
}



enum MusicTrackOpinionEnum {
  helped._(r'helped'),
  notForMe._(r'not_for_me'),
  ;

  /// Instantiate a new enum with the provided value.
  const MusicTrackOpinionEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [MusicTrackOpinionEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static MusicTrackOpinionEnum? fromJson(dynamic value) => MusicTrackOpinionEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [MusicTrackOpinionEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<MusicTrackOpinionEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicTrackOpinionEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicTrackOpinionEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [MusicTrackOpinionEnum] to String,
/// and [decode] dynamic data back to [MusicTrackOpinionEnum].
class MusicTrackOpinionEnumTypeTransformer {
  factory MusicTrackOpinionEnumTypeTransformer() => _instance ??= const MusicTrackOpinionEnumTypeTransformer._();

  const MusicTrackOpinionEnumTypeTransformer._();

  String encode(MusicTrackOpinionEnum data) => data._value;

  /// Returns the instance of [MusicTrackOpinionEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  MusicTrackOpinionEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is MusicTrackOpinionEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'helped': return MusicTrackOpinionEnum.helped;
        case r'not_for_me': return MusicTrackOpinionEnum.notForMe;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static MusicTrackOpinionEnumTypeTransformer? _instance;
}


