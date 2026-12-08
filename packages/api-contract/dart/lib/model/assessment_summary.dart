//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AssessmentSummary {
  /// Returns a new [AssessmentSummary] instance.
  AssessmentSummary({
    required this.id,
    required this.kind,
    required this.createdAt,
    this.verdict,
  });

  String id;

  AssessmentSummaryKindEnum kind;

  DateTime createdAt;

  String? verdict;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AssessmentSummary &&
    other.id == id &&
    other.kind == kind &&
    other.createdAt == createdAt &&
    other.verdict == verdict;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (kind.hashCode) +
    (createdAt.hashCode) +
    (verdict == null ? 0 : verdict!.hashCode);

  @override
  String toString() => 'AssessmentSummary[id=$id, kind=$kind, createdAt=$createdAt, verdict=$verdict]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'kind'] = this.kind;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
    if (this.verdict != null) {
      json[r'verdict'] = this.verdict;
    } else {
      json[r'verdict'] = null;
    }
    return json;
  }

  /// Returns a new [AssessmentSummary] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AssessmentSummary? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "AssessmentSummary[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "AssessmentSummary[id]" has a null value in JSON.');
        assert(json.containsKey(r'kind'), 'Required key "AssessmentSummary[kind]" is missing from JSON.');
        assert(json[r'kind'] != null, 'Required key "AssessmentSummary[kind]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "AssessmentSummary[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "AssessmentSummary[createdAt]" has a null value in JSON.');
        return true;
      }());

      return AssessmentSummary(
        id: mapValueOfType<String>(json, r'id')!,
        kind: AssessmentSummaryKindEnum.fromJson(json[r'kind'])!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        verdict: mapValueOfType<String>(json, r'verdict'),
      );
    }
    return null;
  }

  static List<AssessmentSummary> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AssessmentSummary>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AssessmentSummary.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AssessmentSummary> mapFromJson(dynamic json) {
    final map = <String, AssessmentSummary>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AssessmentSummary.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AssessmentSummary-objects as value to a dart map
  static Map<String, List<AssessmentSummary>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AssessmentSummary>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AssessmentSummary.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'kind',
    'createdAt',
  };
}


enum AssessmentSummaryKindEnum {
  baseline._(r'baseline'),
  monthly._(r'monthly'),
  ;

  /// Instantiate a new enum with the provided value.
  const AssessmentSummaryKindEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [AssessmentSummaryKindEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static AssessmentSummaryKindEnum? fromJson(dynamic value) => AssessmentSummaryKindEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [AssessmentSummaryKindEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<AssessmentSummaryKindEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AssessmentSummaryKindEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AssessmentSummaryKindEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [AssessmentSummaryKindEnum] to String,
/// and [decode] dynamic data back to [AssessmentSummaryKindEnum].
class AssessmentSummaryKindEnumTypeTransformer {
  factory AssessmentSummaryKindEnumTypeTransformer() => _instance ??= const AssessmentSummaryKindEnumTypeTransformer._();

  const AssessmentSummaryKindEnumTypeTransformer._();

  String encode(AssessmentSummaryKindEnum data) => data._value;

  /// Returns the instance of [AssessmentSummaryKindEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  AssessmentSummaryKindEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is AssessmentSummaryKindEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'baseline': return AssessmentSummaryKindEnum.baseline;
        case r'monthly': return AssessmentSummaryKindEnum.monthly;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static AssessmentSummaryKindEnumTypeTransformer? _instance;
}


