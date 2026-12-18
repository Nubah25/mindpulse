//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


enum MusicCategoryId {
  calm._(r'calm'),
  sleep._(r'sleep'),
  focus._(r'focus'),
  happy._(r'happy'),
  meditation._(r'meditation'),
  stress._(r'stress'),
  bangla._(r'bangla'),
  ;

  /// Instantiate a new enum with the provided value.
  const MusicCategoryId._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [MusicCategoryId] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static MusicCategoryId? fromJson(dynamic value) => MusicCategoryIdTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [MusicCategoryId]
  /// that were successfully decoded from the passed [JSON][json].
  static List<MusicCategoryId> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicCategoryId>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicCategoryId.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [MusicCategoryId] to String,
/// and [decode] dynamic data back to [MusicCategoryId].
class MusicCategoryIdTypeTransformer {
  factory MusicCategoryIdTypeTransformer() => _instance ??= const MusicCategoryIdTypeTransformer._();

  const MusicCategoryIdTypeTransformer._();

  /// Encodes this enum as a value suitable for JSON.
  String encode(MusicCategoryId data) => data._value;

  /// Returns the instance of [MusicCategoryId] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  MusicCategoryId? decode(dynamic data, {bool allowNull = true}) {
    if (data is MusicCategoryId) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'calm': return MusicCategoryId.calm;
        case r'sleep': return MusicCategoryId.sleep;
        case r'focus': return MusicCategoryId.focus;
        case r'happy': return MusicCategoryId.happy;
        case r'meditation': return MusicCategoryId.meditation;
        case r'stress': return MusicCategoryId.stress;
        case r'bangla': return MusicCategoryId.bangla;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static MusicCategoryIdTypeTransformer? _instance;
}

