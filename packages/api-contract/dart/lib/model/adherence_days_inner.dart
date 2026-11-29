//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AdherenceDaysInner {
  /// Returns a new [AdherenceDaysInner] instance.
  AdherenceDaysInner({
    required this.date,
    required this.status,
    required this.total,
    required this.taken,
  });

  DateTime date;

  AdherenceDaysInnerStatusEnum status;

  int total;

  int taken;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AdherenceDaysInner &&
    other.date == date &&
    other.status == status &&
    other.total == total &&
    other.taken == taken;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (date.hashCode) +
    (status.hashCode) +
    (total.hashCode) +
    (taken.hashCode);

  @override
  String toString() => 'AdherenceDaysInner[date=$date, status=$status, total=$total, taken=$taken]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'date'] = _dateFormatter.format(this.date);
      json[r'status'] = this.status;
      json[r'total'] = this.total;
      json[r'taken'] = this.taken;
    return json;
  }

  /// Returns a new [AdherenceDaysInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AdherenceDaysInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'date'), 'Required key "AdherenceDaysInner[date]" is missing from JSON.');
        assert(json[r'date'] != null, 'Required key "AdherenceDaysInner[date]" has a null value in JSON.');
        assert(json.containsKey(r'status'), 'Required key "AdherenceDaysInner[status]" is missing from JSON.');
        assert(json[r'status'] != null, 'Required key "AdherenceDaysInner[status]" has a null value in JSON.');
        assert(json.containsKey(r'total'), 'Required key "AdherenceDaysInner[total]" is missing from JSON.');
        assert(json[r'total'] != null, 'Required key "AdherenceDaysInner[total]" has a null value in JSON.');
        assert(json.containsKey(r'taken'), 'Required key "AdherenceDaysInner[taken]" is missing from JSON.');
        assert(json[r'taken'] != null, 'Required key "AdherenceDaysInner[taken]" has a null value in JSON.');
        return true;
      }());

      return AdherenceDaysInner(
        date: mapDateTime(json, r'date', r'')!,
        status: AdherenceDaysInnerStatusEnum.fromJson(json[r'status'])!,
        total: mapValueOfType<int>(json, r'total')!,
        taken: mapValueOfType<int>(json, r'taken')!,
      );
    }
    return null;
  }

  static List<AdherenceDaysInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AdherenceDaysInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AdherenceDaysInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AdherenceDaysInner> mapFromJson(dynamic json) {
    final map = <String, AdherenceDaysInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AdherenceDaysInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AdherenceDaysInner-objects as value to a dart map
  static Map<String, List<AdherenceDaysInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AdherenceDaysInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AdherenceDaysInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
    'status',
    'total',
    'taken',
  };
}


enum AdherenceDaysInnerStatusEnum {
  none._(r'none'),
  pending._(r'pending'),
  taken._(r'taken'),
  missed._(r'missed'),
  ;

  /// Instantiate a new enum with the provided value.
  const AdherenceDaysInnerStatusEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [AdherenceDaysInnerStatusEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static AdherenceDaysInnerStatusEnum? fromJson(dynamic value) => AdherenceDaysInnerStatusEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [AdherenceDaysInnerStatusEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<AdherenceDaysInnerStatusEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AdherenceDaysInnerStatusEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AdherenceDaysInnerStatusEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [AdherenceDaysInnerStatusEnum] to String,
/// and [decode] dynamic data back to [AdherenceDaysInnerStatusEnum].
class AdherenceDaysInnerStatusEnumTypeTransformer {
  factory AdherenceDaysInnerStatusEnumTypeTransformer() => _instance ??= const AdherenceDaysInnerStatusEnumTypeTransformer._();

  const AdherenceDaysInnerStatusEnumTypeTransformer._();

  String encode(AdherenceDaysInnerStatusEnum data) => data._value;

  /// Returns the instance of [AdherenceDaysInnerStatusEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  AdherenceDaysInnerStatusEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is AdherenceDaysInnerStatusEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'none': return AdherenceDaysInnerStatusEnum.none;
        case r'pending': return AdherenceDaysInnerStatusEnum.pending;
        case r'taken': return AdherenceDaysInnerStatusEnum.taken;
        case r'missed': return AdherenceDaysInnerStatusEnum.missed;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static AdherenceDaysInnerStatusEnumTypeTransformer? _instance;
}


