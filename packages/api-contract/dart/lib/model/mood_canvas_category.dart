//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


enum MoodCanvasCategory {
  flowers._(r'flowers'),
  landscapes._(r'landscapes'),
  animals._(r'animals'),
  space._(r'space'),
  butterflies._(r'butterflies'),
  cozy._(r'cozy'),
  ocean._(r'ocean'),
  happy._(r'happy'),
  mandala._(r'mandala'),
  inspirational._(r'inspirational'),
  ;

  /// Instantiate a new enum with the provided value.
  const MoodCanvasCategory._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [MoodCanvasCategory] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static MoodCanvasCategory? fromJson(dynamic value) => MoodCanvasCategoryTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [MoodCanvasCategory]
  /// that were successfully decoded from the passed [JSON][json].
  static List<MoodCanvasCategory> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MoodCanvasCategory>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MoodCanvasCategory.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [MoodCanvasCategory] to String,
/// and [decode] dynamic data back to [MoodCanvasCategory].
class MoodCanvasCategoryTypeTransformer {
  factory MoodCanvasCategoryTypeTransformer() => _instance ??= const MoodCanvasCategoryTypeTransformer._();

  const MoodCanvasCategoryTypeTransformer._();

  /// Encodes this enum as a value suitable for JSON.
  String encode(MoodCanvasCategory data) => data._value;

  /// Returns the instance of [MoodCanvasCategory] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  MoodCanvasCategory? decode(dynamic data, {bool allowNull = true}) {
    if (data is MoodCanvasCategory) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'flowers': return MoodCanvasCategory.flowers;
        case r'landscapes': return MoodCanvasCategory.landscapes;
        case r'animals': return MoodCanvasCategory.animals;
        case r'space': return MoodCanvasCategory.space;
        case r'butterflies': return MoodCanvasCategory.butterflies;
        case r'cozy': return MoodCanvasCategory.cozy;
        case r'ocean': return MoodCanvasCategory.ocean;
        case r'happy': return MoodCanvasCategory.happy;
        case r'mandala': return MoodCanvasCategory.mandala;
        case r'inspirational': return MoodCanvasCategory.inspirational;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static MoodCanvasCategoryTypeTransformer? _instance;
}

