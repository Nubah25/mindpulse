//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


enum MusicMood {
  low._(r'low'),
  anxious._(r'anxious'),
  angry._(r'angry'),
  tired._(r'tired'),
  neutral._(r'neutral'),
  happy._(r'happy'),
  ;

  /// Instantiate a new enum with the provided value.
  const MusicMood._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [MusicMood] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static MusicMood? fromJson(dynamic value) => MusicMoodTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [MusicMood]
  /// that were successfully decoded from the passed [JSON][json].
  static List<MusicMood> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicMood>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicMood.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [MusicMood] to String,
/// and [decode] dynamic data back to [MusicMood].
class MusicMoodTypeTransformer {
  factory MusicMoodTypeTransformer() => _instance ??= const MusicMoodTypeTransformer._();

  const MusicMoodTypeTransformer._();

  /// Encodes this enum as a value suitable for JSON.
  String encode(MusicMood data) => data._value;

  /// Returns the instance of [MusicMood] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  MusicMood? decode(dynamic data, {bool allowNull = true}) {
    if (data is MusicMood) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'low': return MusicMood.low;
        case r'anxious': return MusicMood.anxious;
        case r'angry': return MusicMood.angry;
        case r'tired': return MusicMood.tired;
        case r'neutral': return MusicMood.neutral;
        case r'happy': return MusicMood.happy;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static MusicMoodTypeTransformer? _instance;
}

