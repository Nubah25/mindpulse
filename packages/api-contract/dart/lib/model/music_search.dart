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
    this.items = const [],
    this.nextCursor,
    this.partial,
    this.support,
    this.source_,
    this.tracks = const [],
  });

  List<MusicCatalogueTrack> items;

  String? nextCursor;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? partial;

  /// A crisis or concern phrase was searched; show the support card (no songs for a crisis phrase)
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? support;

  MusicSearchSource_Enum? source_;

  List<MusicTrack> tracks;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicSearch &&
    _deepEquality.equals(other.items, items) &&
    other.nextCursor == nextCursor &&
    other.partial == partial &&
    other.support == support &&
    other.source_ == source_ &&
    _deepEquality.equals(other.tracks, tracks);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (items.hashCode) +
    (nextCursor == null ? 0 : nextCursor!.hashCode) +
    (partial == null ? 0 : partial!.hashCode) +
    (support == null ? 0 : support!.hashCode) +
    (source_ == null ? 0 : source_!.hashCode) +
    (tracks.hashCode);

  @override
  String toString() => 'MusicSearch[items=$items, nextCursor=$nextCursor, partial=$partial, support=$support, source_=$source_, tracks=$tracks]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'items'] = this.items;
    if (this.nextCursor != null) {
      json[r'nextCursor'] = this.nextCursor;
    } else {
      json[r'nextCursor'] = null;
    }
    if (this.partial != null) {
      json[r'partial'] = this.partial;
    } else {
      json[r'partial'] = null;
    }
    if (this.support != null) {
      json[r'support'] = this.support;
    } else {
      json[r'support'] = null;
    }
    if (this.source_ != null) {
      json[r'source'] = this.source_;
    } else {
      json[r'source'] = null;
    }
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
        return true;
      }());

      return MusicSearch(
        items: MusicCatalogueTrack.listFromJson(json[r'items']),
        nextCursor: mapValueOfType<String>(json, r'nextCursor'),
        partial: mapValueOfType<bool>(json, r'partial'),
        support: mapValueOfType<bool>(json, r'support'),
        source_: MusicSearchSource_Enum.fromJson(json[r'source']),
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


