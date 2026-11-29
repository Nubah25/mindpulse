//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CheckinResultCheckin {
  /// Returns a new [CheckinResultCheckin] instance.
  CheckinResultCheckin({
    required this.id,
    required this.kind,
    required this.submittedAt,
    this.trend,
  });

  String id;

  String kind;

  DateTime submittedAt;

  CheckinResultCheckinTrendEnum? trend;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CheckinResultCheckin &&
    other.id == id &&
    other.kind == kind &&
    other.submittedAt == submittedAt &&
    other.trend == trend;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (kind.hashCode) +
    (submittedAt.hashCode) +
    (trend == null ? 0 : trend!.hashCode);

  @override
  String toString() => 'CheckinResultCheckin[id=$id, kind=$kind, submittedAt=$submittedAt, trend=$trend]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'kind'] = this.kind;
      json[r'submittedAt'] = this.submittedAt.toUtc().toIso8601String();
    if (this.trend != null) {
      json[r'trend'] = this.trend;
    } else {
      json[r'trend'] = null;
    }
    return json;
  }

  /// Returns a new [CheckinResultCheckin] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CheckinResultCheckin? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "CheckinResultCheckin[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "CheckinResultCheckin[id]" has a null value in JSON.');
        assert(json.containsKey(r'kind'), 'Required key "CheckinResultCheckin[kind]" is missing from JSON.');
        assert(json[r'kind'] != null, 'Required key "CheckinResultCheckin[kind]" has a null value in JSON.');
        assert(json.containsKey(r'submittedAt'), 'Required key "CheckinResultCheckin[submittedAt]" is missing from JSON.');
        assert(json[r'submittedAt'] != null, 'Required key "CheckinResultCheckin[submittedAt]" has a null value in JSON.');
        return true;
      }());

      return CheckinResultCheckin(
        id: mapValueOfType<String>(json, r'id')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        submittedAt: mapDateTime(json, r'submittedAt', r'')!,
        trend: CheckinResultCheckinTrendEnum.fromJson(json[r'trend']),
      );
    }
    return null;
  }

  static List<CheckinResultCheckin> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CheckinResultCheckin>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CheckinResultCheckin.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CheckinResultCheckin> mapFromJson(dynamic json) {
    final map = <String, CheckinResultCheckin>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CheckinResultCheckin.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CheckinResultCheckin-objects as value to a dart map
  static Map<String, List<CheckinResultCheckin>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CheckinResultCheckin>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CheckinResultCheckin.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'kind',
    'submittedAt',
  };
}


enum CheckinResultCheckinTrendEnum {
  improving._(r'improving'),
  stable._(r'stable'),
  worsening._(r'worsening'),
  ;

  /// Instantiate a new enum with the provided value.
  const CheckinResultCheckinTrendEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [CheckinResultCheckinTrendEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static CheckinResultCheckinTrendEnum? fromJson(dynamic value) => CheckinResultCheckinTrendEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [CheckinResultCheckinTrendEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<CheckinResultCheckinTrendEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CheckinResultCheckinTrendEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CheckinResultCheckinTrendEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CheckinResultCheckinTrendEnum] to String,
/// and [decode] dynamic data back to [CheckinResultCheckinTrendEnum].
class CheckinResultCheckinTrendEnumTypeTransformer {
  factory CheckinResultCheckinTrendEnumTypeTransformer() => _instance ??= const CheckinResultCheckinTrendEnumTypeTransformer._();

  const CheckinResultCheckinTrendEnumTypeTransformer._();

  String encode(CheckinResultCheckinTrendEnum data) => data._value;

  /// Returns the instance of [CheckinResultCheckinTrendEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CheckinResultCheckinTrendEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is CheckinResultCheckinTrendEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'improving': return CheckinResultCheckinTrendEnum.improving;
        case r'stable': return CheckinResultCheckinTrendEnum.stable;
        case r'worsening': return CheckinResultCheckinTrendEnum.worsening;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static CheckinResultCheckinTrendEnumTypeTransformer? _instance;
}


