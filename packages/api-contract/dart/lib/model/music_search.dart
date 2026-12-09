//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicSearch {
  /// Returns a new [MusicSearch] instance.
  MusicSearch({
    required this.source_,
    this.tracks = const [],
  });

  MusicSearchSource_Enum source_;

  List<MusicTrack> tracks;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicSearch &&
    other.source_ == source_ &&
    _deepEquality.equals(other.tracks, tracks);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (source_.hashCode) +
    (tracks.hashCode);

  @override
  String toString() => 'MusicSearch[source_=$source_, tracks=$tracks]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'source'] = this.source_;
      json[r'tracks'] = this.tracks;
    return json;
  }

  /// Returns a new [MusicSearch] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicSearch? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'source'), 'Required key "MusicSearch[source]" is missing from JSON.');
        assert(json[r'source'] != null, 'Required key "MusicSearch[source]" has a null value in JSON.');
        assert(json.containsKey(r'tracks'), 'Required key "MusicSearch[tracks]" is missing from JSON.');
        assert(json[r'tracks'] != null, 'Required key "MusicSearch[tracks]" has a null value in JSON.');
        return true;
      }());

      return MusicSearch(
        source_: MusicSearchSource_Enum.fromJson(json[r'source'])!,
        tracks: MusicTrack.listFromJson(json[r'tracks']),
      );
    }
    return null;
  }

  static List<MusicSearch> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicSearch>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicSearch.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicSearch> mapFromJson(dynamic json) {
    final map = <String, MusicSearch>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicSearch.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicSearch-objects as value to a dart map
  static Map<String, List<MusicSearch>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicSearch>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicSearch.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'source',
    'tracks',
  };
}


enum MusicSearchSource_Enum {
  live._(r'live'),
  fallback._(r'fallback'),
  ;

  /// Instantiate a new enum with the provided value.
  const MusicSearchSource_Enum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [MusicSearchSource_Enum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static MusicSearchSource_Enum? fromJson(dynamic value) => MusicSearchSource_EnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [MusicSearchSource_Enum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<MusicSearchSource_Enum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicSearchSource_Enum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicSearchSource_Enum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [MusicSearchSource_Enum] to String,
/// and [decode] dynamic data back to [MusicSearchSource_Enum].
class MusicSearchSource_EnumTypeTransformer {
  factory MusicSearchSource_EnumTypeTransformer() => _instance ??= const MusicSearchSource_EnumTypeTransformer._();

  const MusicSearchSource_EnumTypeTransformer._();

  String encode(MusicSearchSource_Enum data) => data._value;

  /// Returns the instance of [MusicSearchSource_Enum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  MusicSearchSource_Enum? decode(dynamic data, {bool allowNull = true}) {
    if (data is MusicSearchSource_Enum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'live': return MusicSearchSource_Enum.live;
        case r'fallback': return MusicSearchSource_Enum.fallback;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static MusicSearchSource_EnumTypeTransformer? _instance;
}


