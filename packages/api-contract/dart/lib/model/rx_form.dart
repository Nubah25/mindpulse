//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


enum RxForm {
  tablet._(r'tablet'),
  capsule._(r'capsule'),
  syrup._(r'syrup'),
  drops._(r'drops'),
  injection._(r'injection'),
  cream._(r'cream'),
  other._(r'other'),
  ;

  /// Instantiate a new enum with the provided value.
  const RxForm._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [RxForm] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static RxForm? fromJson(dynamic value) => RxFormTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [RxForm]
  /// that were successfully decoded from the passed [JSON][json].
  static List<RxForm> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RxForm>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RxForm.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [RxForm] to String,
/// and [decode] dynamic data back to [RxForm].
class RxFormTypeTransformer {
  factory RxFormTypeTransformer() => _instance ??= const RxFormTypeTransformer._();

  const RxFormTypeTransformer._();

  /// Encodes this enum as a value suitable for JSON.
  String encode(RxForm data) => data._value;

  /// Returns the instance of [RxForm] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  RxForm? decode(dynamic data, {bool allowNull = true}) {
    if (data is RxForm) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'tablet': return RxForm.tablet;
        case r'capsule': return RxForm.capsule;
        case r'syrup': return RxForm.syrup;
        case r'drops': return RxForm.drops;
        case r'injection': return RxForm.injection;
        case r'cream': return RxForm.cream;
        case r'other': return RxForm.other;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static RxFormTypeTransformer? _instance;
}

