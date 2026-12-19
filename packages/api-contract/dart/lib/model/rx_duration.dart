//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RxDuration {
  /// Returns a new [RxDuration] instance.
  RxDuration({
    required this.n,
    required this.unit,
  });

  /// Minimum value: 1
  /// Maximum value: 366
  int n;

  RxDurationUnitEnum unit;

  @override
  bool operator ==(Object other) => identical(this, other) || other is RxDuration &&
    other.n == n &&
    other.unit == unit;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (n.hashCode) +
    (unit.hashCode);

  @override
  String toString() => 'RxDuration[n=$n, unit=$unit]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'n'] = this.n;
      json[r'unit'] = this.unit;
    return json;
  }

  /// Returns a new [RxDuration] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RxDuration? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'n'), 'Required key "RxDuration[n]" is missing from JSON.');
        assert(json[r'n'] != null, 'Required key "RxDuration[n]" has a null value in JSON.');
        assert(json.containsKey(r'unit'), 'Required key "RxDuration[unit]" is missing from JSON.');
        assert(json[r'unit'] != null, 'Required key "RxDuration[unit]" has a null value in JSON.');
        return true;
      }());

      return RxDuration(
        n: mapValueOfType<int>(json, r'n')!,
        unit: RxDurationUnitEnum.fromJson(json[r'unit'])!,
      );
    }
    return null;
  }

  static List<RxDuration> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RxDuration>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RxDuration.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RxDuration> mapFromJson(dynamic json) {
    final map = <String, RxDuration>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RxDuration.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RxDuration-objects as value to a dart map
  static Map<String, List<RxDuration>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<RxDuration>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RxDuration.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'n',
    'unit',
  };
}


enum RxDurationUnitEnum {
  day._(r'day'),
  week._(r'week'),
  month._(r'month'),
  ;

  /// Instantiate a new enum with the provided value.
  const RxDurationUnitEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [RxDurationUnitEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static RxDurationUnitEnum? fromJson(dynamic value) => RxDurationUnitEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [RxDurationUnitEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<RxDurationUnitEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RxDurationUnitEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RxDurationUnitEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [RxDurationUnitEnum] to String,
/// and [decode] dynamic data back to [RxDurationUnitEnum].
class RxDurationUnitEnumTypeTransformer {
  factory RxDurationUnitEnumTypeTransformer() => _instance ??= const RxDurationUnitEnumTypeTransformer._();

  const RxDurationUnitEnumTypeTransformer._();

  String encode(RxDurationUnitEnum data) => data._value;

  /// Returns the instance of [RxDurationUnitEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  RxDurationUnitEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is RxDurationUnitEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'day': return RxDurationUnitEnum.day;
        case r'week': return RxDurationUnitEnum.week;
        case r'month': return RxDurationUnitEnum.month;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static RxDurationUnitEnumTypeTransformer? _instance;
}


