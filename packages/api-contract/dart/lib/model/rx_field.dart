//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


enum RxField {
  name._(r'name'),
  strength._(r'strength'),
  form._(r'form'),
  dose._(r'dose'),
  frequency._(r'frequency'),
  meal._(r'meal'),
  duration._(r'duration'),
  weekday._(r'weekday'),
  ;

  /// Instantiate a new enum with the provided value.
  const RxField._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [RxField] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static RxField? fromJson(dynamic value) => RxFieldTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [RxField]
  /// that were successfully decoded from the passed [JSON][json].
  static List<RxField> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RxField>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RxField.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [RxField] to String,
/// and [decode] dynamic data back to [RxField].
class RxFieldTypeTransformer {
  factory RxFieldTypeTransformer() => _instance ??= const RxFieldTypeTransformer._();

  const RxFieldTypeTransformer._();

  /// Encodes this enum as a value suitable for JSON.
  String encode(RxField data) => data._value;

  /// Returns the instance of [RxField] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  RxField? decode(dynamic data, {bool allowNull = true}) {
    if (data is RxField) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'name': return RxField.name;
        case r'strength': return RxField.strength;
        case r'form': return RxField.form;
        case r'dose': return RxField.dose;
        case r'frequency': return RxField.frequency;
        case r'meal': return RxField.meal;
        case r'duration': return RxField.duration;
        case r'weekday': return RxField.weekday;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static RxFieldTypeTransformer? _instance;
}

