//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ListRecentlyPlayed200ResponseItemsInner {
  /// Returns a new [ListRecentlyPlayed200ResponseItemsInner] instance.
  ListRecentlyPlayed200ResponseItemsInner({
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
    required this.playedAt,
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
  ListRecentlyPlayed200ResponseItemsInnerSource_Enum source_;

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

  ListRecentlyPlayed200ResponseItemsInnerOpinionEnum? opinion;

  DateTime playedAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ListRecentlyPlayed200ResponseItemsInner &&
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
    other.opinion == opinion &&
    other.playedAt == playedAt;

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
    (opinion == null ? 0 : opinion!.hashCode) +
    (playedAt.hashCode);

  @override
  String toString() => 'ListRecentlyPlayed200ResponseItemsInner[id=$id, ref=$ref, available=$available, source_=$source_, externalId=$externalId, title=$title, artist=$artist, durationSec=$durationSec, artworkUrl=$artworkUrl, streamUrl=$streamUrl, licence=$licence, pageUrl=$pageUrl, moodTags=$moodTags, energy=$energy, instrumental=$instrumental, favourite=$favourite, opinion=$opinion, playedAt=$playedAt]';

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
      json[r'playedAt'] = this.playedAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [ListRecentlyPlayed200ResponseItemsInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ListRecentlyPlayed200ResponseItemsInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "ListRecentlyPlayed200ResponseItemsInner[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "ListRecentlyPlayed200ResponseItemsInner[id]" has a null value in JSON.');
        assert(json.containsKey(r'source'), 'Required key "ListRecentlyPlayed200ResponseItemsInner[source]" is missing from JSON.');
        assert(json[r'source'] != null, 'Required key "ListRecentlyPlayed200ResponseItemsInner[source]" has a null value in JSON.');
        assert(json.containsKey(r'externalId'), 'Required key "ListRecentlyPlayed200ResponseItemsInner[externalId]" is missing from JSON.');
        assert(json[r'externalId'] != null, 'Required key "ListRecentlyPlayed200ResponseItemsInner[externalId]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "ListRecentlyPlayed200ResponseItemsInner[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "ListRecentlyPlayed200ResponseItemsInner[title]" has a null value in JSON.');
        assert(json.containsKey(r'artist'), 'Required key "ListRecentlyPlayed200ResponseItemsInner[artist]" is missing from JSON.');
        assert(json[r'artist'] != null, 'Required key "ListRecentlyPlayed200ResponseItemsInner[artist]" has a null value in JSON.');
        assert(json.containsKey(r'moodTags'), 'Required key "ListRecentlyPlayed200ResponseItemsInner[moodTags]" is missing from JSON.');
        assert(json[r'moodTags'] != null, 'Required key "ListRecentlyPlayed200ResponseItemsInner[moodTags]" has a null value in JSON.');
        assert(json.containsKey(r'energy'), 'Required key "ListRecentlyPlayed200ResponseItemsInner[energy]" is missing from JSON.');
        assert(json[r'energy'] != null, 'Required key "ListRecentlyPlayed200ResponseItemsInner[energy]" has a null value in JSON.');
        assert(json.containsKey(r'instrumental'), 'Required key "ListRecentlyPlayed200ResponseItemsInner[instrumental]" is missing from JSON.');
        assert(json[r'instrumental'] != null, 'Required key "ListRecentlyPlayed200ResponseItemsInner[instrumental]" has a null value in JSON.');
        assert(json.containsKey(r'favourite'), 'Required key "ListRecentlyPlayed200ResponseItemsInner[favourite]" is missing from JSON.');
        assert(json[r'favourite'] != null, 'Required key "ListRecentlyPlayed200ResponseItemsInner[favourite]" has a null value in JSON.');
        assert(json.containsKey(r'opinion'), 'Required key "ListRecentlyPlayed200ResponseItemsInner[opinion]" is missing from JSON.');
        assert(json.containsKey(r'playedAt'), 'Required key "ListRecentlyPlayed200ResponseItemsInner[playedAt]" is missing from JSON.');
        assert(json[r'playedAt'] != null, 'Required key "ListRecentlyPlayed200ResponseItemsInner[playedAt]" has a null value in JSON.');
        return true;
      }());

      return ListRecentlyPlayed200ResponseItemsInner(
        id: mapValueOfType<String>(json, r'id')!,
        ref: mapValueOfType<String>(json, r'ref'),
        available: mapValueOfType<bool>(json, r'available'),
        source_: ListRecentlyPlayed200ResponseItemsInnerSource_Enum.fromJson(json[r'source'])!,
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
        opinion: ListRecentlyPlayed200ResponseItemsInnerOpinionEnum.fromJson(json[r'opinion']),
        playedAt: mapDateTime(json, r'playedAt', r'')!,
      );
    }
    return null;
  }

  static List<ListRecentlyPlayed200ResponseItemsInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ListRecentlyPlayed200ResponseItemsInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ListRecentlyPlayed200ResponseItemsInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ListRecentlyPlayed200ResponseItemsInner> mapFromJson(dynamic json) {
    final map = <String, ListRecentlyPlayed200ResponseItemsInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ListRecentlyPlayed200ResponseItemsInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ListRecentlyPlayed200ResponseItemsInner-objects as value to a dart map
  static Map<String, List<ListRecentlyPlayed200ResponseItemsInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ListRecentlyPlayed200ResponseItemsInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ListRecentlyPlayed200ResponseItemsInner.listFromJson(entry.value, growable: growable,);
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
    'playedAt',
  };
}

/// bundled = composed for MindPulse (CC0, shipped with the apps); jamendo = Creative Commons stream; audius = Audius (Open Music License); youtube = YouTube's own player only
enum ListRecentlyPlayed200ResponseItemsInnerSource_Enum {
  bundled._(r'bundled'),
  jamendo._(r'jamendo'),
  audius._(r'audius'),
  youtube._(r'youtube'),
  ;

  /// Instantiate a new enum with the provided value.
  const ListRecentlyPlayed200ResponseItemsInnerSource_Enum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [ListRecentlyPlayed200ResponseItemsInnerSource_Enum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static ListRecentlyPlayed200ResponseItemsInnerSource_Enum? fromJson(dynamic value) => ListRecentlyPlayed200ResponseItemsInnerSource_EnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [ListRecentlyPlayed200ResponseItemsInnerSource_Enum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<ListRecentlyPlayed200ResponseItemsInnerSource_Enum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ListRecentlyPlayed200ResponseItemsInnerSource_Enum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ListRecentlyPlayed200ResponseItemsInnerSource_Enum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [ListRecentlyPlayed200ResponseItemsInnerSource_Enum] to String,
/// and [decode] dynamic data back to [ListRecentlyPlayed200ResponseItemsInnerSource_Enum].
class ListRecentlyPlayed200ResponseItemsInnerSource_EnumTypeTransformer {
  factory ListRecentlyPlayed200ResponseItemsInnerSource_EnumTypeTransformer() => _instance ??= const ListRecentlyPlayed200ResponseItemsInnerSource_EnumTypeTransformer._();

  const ListRecentlyPlayed200ResponseItemsInnerSource_EnumTypeTransformer._();

  String encode(ListRecentlyPlayed200ResponseItemsInnerSource_Enum data) => data._value;

  /// Returns the instance of [ListRecentlyPlayed200ResponseItemsInnerSource_Enum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  ListRecentlyPlayed200ResponseItemsInnerSource_Enum? decode(dynamic data, {bool allowNull = true}) {
    if (data is ListRecentlyPlayed200ResponseItemsInnerSource_Enum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'bundled': return ListRecentlyPlayed200ResponseItemsInnerSource_Enum.bundled;
        case r'jamendo': return ListRecentlyPlayed200ResponseItemsInnerSource_Enum.jamendo;
        case r'audius': return ListRecentlyPlayed200ResponseItemsInnerSource_Enum.audius;
        case r'youtube': return ListRecentlyPlayed200ResponseItemsInnerSource_Enum.youtube;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static ListRecentlyPlayed200ResponseItemsInnerSource_EnumTypeTransformer? _instance;
}



enum ListRecentlyPlayed200ResponseItemsInnerOpinionEnum {
  helped._(r'helped'),
  notForMe._(r'not_for_me'),
  ;

  /// Instantiate a new enum with the provided value.
  const ListRecentlyPlayed200ResponseItemsInnerOpinionEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [ListRecentlyPlayed200ResponseItemsInnerOpinionEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static ListRecentlyPlayed200ResponseItemsInnerOpinionEnum? fromJson(dynamic value) => ListRecentlyPlayed200ResponseItemsInnerOpinionEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [ListRecentlyPlayed200ResponseItemsInnerOpinionEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<ListRecentlyPlayed200ResponseItemsInnerOpinionEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ListRecentlyPlayed200ResponseItemsInnerOpinionEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ListRecentlyPlayed200ResponseItemsInnerOpinionEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [ListRecentlyPlayed200ResponseItemsInnerOpinionEnum] to String,
/// and [decode] dynamic data back to [ListRecentlyPlayed200ResponseItemsInnerOpinionEnum].
class ListRecentlyPlayed200ResponseItemsInnerOpinionEnumTypeTransformer {
  factory ListRecentlyPlayed200ResponseItemsInnerOpinionEnumTypeTransformer() => _instance ??= const ListRecentlyPlayed200ResponseItemsInnerOpinionEnumTypeTransformer._();

  const ListRecentlyPlayed200ResponseItemsInnerOpinionEnumTypeTransformer._();

  String encode(ListRecentlyPlayed200ResponseItemsInnerOpinionEnum data) => data._value;

  /// Returns the instance of [ListRecentlyPlayed200ResponseItemsInnerOpinionEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  ListRecentlyPlayed200ResponseItemsInnerOpinionEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is ListRecentlyPlayed200ResponseItemsInnerOpinionEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'helped': return ListRecentlyPlayed200ResponseItemsInnerOpinionEnum.helped;
        case r'not_for_me': return ListRecentlyPlayed200ResponseItemsInnerOpinionEnum.notForMe;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static ListRecentlyPlayed200ResponseItemsInnerOpinionEnumTypeTransformer? _instance;
}


