//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CheckinSummary {
  /// Returns a new [CheckinSummary] instance.
  CheckinSummary({
    required this.id,
    required this.kind,
    required this.submittedAt,
    this.totalScore,
    this.band,
    this.trend,
    this.source_,
  });

  String id;

  CheckinSummaryKindEnum kind;

  DateTime submittedAt;

  /// Daily routine score 0-100; null for weekly.
  num? totalScore;

  String? band;

  String? trend;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? source_;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CheckinSummary &&
    other.id == id &&
    other.kind == kind &&
    other.submittedAt == submittedAt &&
    other.totalScore == totalScore &&
    other.band == band &&
    other.trend == trend &&
    other.source_ == source_;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (kind.hashCode) +
    (submittedAt.hashCode) +
    (totalScore == null ? 0 : totalScore!.hashCode) +
    (band == null ? 0 : band!.hashCode) +
    (trend == null ? 0 : trend!.hashCode) +
    (source_ == null ? 0 : source_!.hashCode);

  @override
  String toString() => 'CheckinSummary[id=$id, kind=$kind, submittedAt=$submittedAt, totalScore=$totalScore, band=$band, trend=$trend, source_=$source_]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'kind'] = this.kind;
      json[r'submittedAt'] = this.submittedAt.toUtc().toIso8601String();
    if (this.totalScore != null) {
      json[r'totalScore'] = this.totalScore;
    } else {
      json[r'totalScore'] = null;
    }
    if (this.band != null) {
      json[r'band'] = this.band;
    } else {
      json[r'band'] = null;
    }
    if (this.trend != null) {
      json[r'trend'] = this.trend;
    } else {
      json[r'trend'] = null;
    }
    if (this.source_ != null) {
      json[r'source'] = this.source_;
    } else {
      json[r'source'] = null;
    }
    return json;
  }

  /// Returns a new [CheckinSummary] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CheckinSummary? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "CheckinSummary[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "CheckinSummary[id]" has a null value in JSON.');
        assert(json.containsKey(r'kind'), 'Required key "CheckinSummary[kind]" is missing from JSON.');
        assert(json[r'kind'] != null, 'Required key "CheckinSummary[kind]" has a null value in JSON.');
        assert(json.containsKey(r'submittedAt'), 'Required key "CheckinSummary[submittedAt]" is missing from JSON.');
        assert(json[r'submittedAt'] != null, 'Required key "CheckinSummary[submittedAt]" has a null value in JSON.');
        return true;
      }());

      return CheckinSummary(
        id: mapValueOfType<String>(json, r'id')!,
        kind: CheckinSummaryKindEnum.fromJson(json[r'kind'])!,
        submittedAt: mapDateTime(json, r'submittedAt', r'')!,
        totalScore: json[r'totalScore'] == null
            ? null
            : num.parse('${json[r'totalScore']}'),
        band: mapValueOfType<String>(json, r'band'),
        trend: mapValueOfType<String>(json, r'trend'),
        source_: mapValueOfType<String>(json, r'source'),
      );
    }
    return null;
  }

  static List<CheckinSummary> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CheckinSummary>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CheckinSummary.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CheckinSummary> mapFromJson(dynamic json) {
    final map = <String, CheckinSummary>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CheckinSummary.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CheckinSummary-objects as value to a dart map
  static Map<String, List<CheckinSummary>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CheckinSummary>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CheckinSummary.listFromJson(entry.value, growable: growable,);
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


enum CheckinSummaryKindEnum {
  daily._(r'daily'),
  weekly._(r'weekly'),
  ;

  /// Instantiate a new enum with the provided value.
  const CheckinSummaryKindEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [CheckinSummaryKindEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static CheckinSummaryKindEnum? fromJson(dynamic value) => CheckinSummaryKindEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [CheckinSummaryKindEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<CheckinSummaryKindEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CheckinSummaryKindEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CheckinSummaryKindEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CheckinSummaryKindEnum] to String,
/// and [decode] dynamic data back to [CheckinSummaryKindEnum].
class CheckinSummaryKindEnumTypeTransformer {
  factory CheckinSummaryKindEnumTypeTransformer() => _instance ??= const CheckinSummaryKindEnumTypeTransformer._();

  const CheckinSummaryKindEnumTypeTransformer._();

  String encode(CheckinSummaryKindEnum data) => data._value;

  /// Returns the instance of [CheckinSummaryKindEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CheckinSummaryKindEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is CheckinSummaryKindEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'daily': return CheckinSummaryKindEnum.daily;
        case r'weekly': return CheckinSummaryKindEnum.weekly;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static CheckinSummaryKindEnumTypeTransformer? _instance;
}


