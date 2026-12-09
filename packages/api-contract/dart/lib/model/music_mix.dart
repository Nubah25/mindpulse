//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicMix {
  /// Returns a new [MusicMix] instance.
  MusicMix({
    required this.mood,
    required this.instrumental,
    required this.source_,
    this.tracks = const [],
    required this.support,
  });

  MusicMood mood;

  bool instrumental;

  MusicMixSource_Enum source_;

  List<MusicTrack> tracks;

  MusicMixSupport? support;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicMix &&
    other.mood == mood &&
    other.instrumental == instrumental &&
    other.source_ == source_ &&
    _deepEquality.equals(other.tracks, tracks) &&
    other.support == support;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (mood.hashCode) +
    (instrumental.hashCode) +
    (source_.hashCode) +
    (tracks.hashCode) +
    (support == null ? 0 : support!.hashCode);

  @override
  String toString() => 'MusicMix[mood=$mood, instrumental=$instrumental, source_=$source_, tracks=$tracks, support=$support]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'mood'] = this.mood;
      json[r'instrumental'] = this.instrumental;
      json[r'source'] = this.source_;
      json[r'tracks'] = this.tracks;
    if (this.support != null) {
      json[r'support'] = this.support;
    } else {
      json[r'support'] = null;
    }
    return json;
  }

  /// Returns a new [MusicMix] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicMix? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'mood'), 'Required key "MusicMix[mood]" is missing from JSON.');
        assert(json[r'mood'] != null, 'Required key "MusicMix[mood]" has a null value in JSON.');
        assert(json.containsKey(r'instrumental'), 'Required key "MusicMix[instrumental]" is missing from JSON.');
        assert(json[r'instrumental'] != null, 'Required key "MusicMix[instrumental]" has a null value in JSON.');
        assert(json.containsKey(r'source'), 'Required key "MusicMix[source]" is missing from JSON.');
        assert(json[r'source'] != null, 'Required key "MusicMix[source]" has a null value in JSON.');
        assert(json.containsKey(r'tracks'), 'Required key "MusicMix[tracks]" is missing from JSON.');
        assert(json[r'tracks'] != null, 'Required key "MusicMix[tracks]" has a null value in JSON.');
        assert(json.containsKey(r'support'), 'Required key "MusicMix[support]" is missing from JSON.');
        return true;
      }());

      return MusicMix(
        mood: MusicMood.fromJson(json[r'mood'])!,
        instrumental: mapValueOfType<bool>(json, r'instrumental')!,
        source_: MusicMixSource_Enum.fromJson(json[r'source'])!,
        tracks: MusicTrack.listFromJson(json[r'tracks']),
        support: MusicMixSupport.fromJson(json[r'support']),
      );
    }
    return null;
  }

  static List<MusicMix> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicMix>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicMix.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicMix> mapFromJson(dynamic json) {
    final map = <String, MusicMix>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicMix.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicMix-objects as value to a dart map
  static Map<String, List<MusicMix>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicMix>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicMix.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'mood',
    'instrumental',
    'source',
    'tracks',
    'support',
  };
}


enum MusicMixSource_Enum {
  live._(r'live'),
  fallback._(r'fallback'),
  ;

  /// Instantiate a new enum with the provided value.
  const MusicMixSource_Enum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [MusicMixSource_Enum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static MusicMixSource_Enum? fromJson(dynamic value) => MusicMixSource_EnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [MusicMixSource_Enum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<MusicMixSource_Enum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicMixSource_Enum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicMixSource_Enum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [MusicMixSource_Enum] to String,
/// and [decode] dynamic data back to [MusicMixSource_Enum].
class MusicMixSource_EnumTypeTransformer {
  factory MusicMixSource_EnumTypeTransformer() => _instance ??= const MusicMixSource_EnumTypeTransformer._();

  const MusicMixSource_EnumTypeTransformer._();

  String encode(MusicMixSource_Enum data) => data._value;

  /// Returns the instance of [MusicMixSource_Enum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  MusicMixSource_Enum? decode(dynamic data, {bool allowNull = true}) {
    if (data is MusicMixSource_Enum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'live': return MusicMixSource_Enum.live;
        case r'fallback': return MusicMixSource_Enum.fallback;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static MusicMixSource_EnumTypeTransformer? _instance;
}


