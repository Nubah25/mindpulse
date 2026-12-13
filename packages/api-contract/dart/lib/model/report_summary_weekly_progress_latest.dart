//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReportSummaryWeeklyProgressLatest {
  /// Returns a new [ReportSummaryWeeklyProgressLatest] instance.
  ReportSummaryWeeklyProgressLatest({
    required this.submittedAt,
    required this.band,
    required this.trend,
  });

  DateTime submittedAt;

  ReportSummaryWeeklyProgressLatestBandEnum? band;

  /// Compared with the week before; null for a first week or after a break.
  ReportSummaryWeeklyProgressLatestTrendEnum? trend;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ReportSummaryWeeklyProgressLatest &&
    other.submittedAt == submittedAt &&
    other.band == band &&
    other.trend == trend;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (submittedAt.hashCode) +
    (band == null ? 0 : band!.hashCode) +
    (trend == null ? 0 : trend!.hashCode);

  @override
  String toString() => 'ReportSummaryWeeklyProgressLatest[submittedAt=$submittedAt, band=$band, trend=$trend]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'submittedAt'] = this.submittedAt.toUtc().toIso8601String();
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
    return json;
  }

  /// Returns a new [ReportSummaryWeeklyProgressLatest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReportSummaryWeeklyProgressLatest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'submittedAt'), 'Required key "ReportSummaryWeeklyProgressLatest[submittedAt]" is missing from JSON.');
        assert(json[r'submittedAt'] != null, 'Required key "ReportSummaryWeeklyProgressLatest[submittedAt]" has a null value in JSON.');
        assert(json.containsKey(r'band'), 'Required key "ReportSummaryWeeklyProgressLatest[band]" is missing from JSON.');
        assert(json.containsKey(r'trend'), 'Required key "ReportSummaryWeeklyProgressLatest[trend]" is missing from JSON.');
        return true;
      }());

      return ReportSummaryWeeklyProgressLatest(
        submittedAt: mapDateTime(json, r'submittedAt', r'')!,
        band: ReportSummaryWeeklyProgressLatestBandEnum.fromJson(json[r'band']),
        trend: ReportSummaryWeeklyProgressLatestTrendEnum.fromJson(json[r'trend']),
      );
    }
    return null;
  }

  static List<ReportSummaryWeeklyProgressLatest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReportSummaryWeeklyProgressLatest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReportSummaryWeeklyProgressLatest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReportSummaryWeeklyProgressLatest> mapFromJson(dynamic json) {
    final map = <String, ReportSummaryWeeklyProgressLatest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReportSummaryWeeklyProgressLatest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReportSummaryWeeklyProgressLatest-objects as value to a dart map
  static Map<String, List<ReportSummaryWeeklyProgressLatest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ReportSummaryWeeklyProgressLatest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReportSummaryWeeklyProgressLatest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'submittedAt',
    'band',
    'trend',
  };
}


enum ReportSummaryWeeklyProgressLatestBandEnum {
  low._(r'low'),
  moderate._(r'moderate'),
  high._(r'high'),
  ;

  /// Instantiate a new enum with the provided value.
  const ReportSummaryWeeklyProgressLatestBandEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [ReportSummaryWeeklyProgressLatestBandEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static ReportSummaryWeeklyProgressLatestBandEnum? fromJson(dynamic value) => ReportSummaryWeeklyProgressLatestBandEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [ReportSummaryWeeklyProgressLatestBandEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<ReportSummaryWeeklyProgressLatestBandEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReportSummaryWeeklyProgressLatestBandEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReportSummaryWeeklyProgressLatestBandEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [ReportSummaryWeeklyProgressLatestBandEnum] to String,
/// and [decode] dynamic data back to [ReportSummaryWeeklyProgressLatestBandEnum].
class ReportSummaryWeeklyProgressLatestBandEnumTypeTransformer {
  factory ReportSummaryWeeklyProgressLatestBandEnumTypeTransformer() => _instance ??= const ReportSummaryWeeklyProgressLatestBandEnumTypeTransformer._();

  const ReportSummaryWeeklyProgressLatestBandEnumTypeTransformer._();

  String encode(ReportSummaryWeeklyProgressLatestBandEnum data) => data._value;

  /// Returns the instance of [ReportSummaryWeeklyProgressLatestBandEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  ReportSummaryWeeklyProgressLatestBandEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is ReportSummaryWeeklyProgressLatestBandEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'low': return ReportSummaryWeeklyProgressLatestBandEnum.low;
        case r'moderate': return ReportSummaryWeeklyProgressLatestBandEnum.moderate;
        case r'high': return ReportSummaryWeeklyProgressLatestBandEnum.high;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static ReportSummaryWeeklyProgressLatestBandEnumTypeTransformer? _instance;
}


/// Compared with the week before; null for a first week or after a break.
enum ReportSummaryWeeklyProgressLatestTrendEnum {
  improving._(r'improving'),
  stable._(r'stable'),
  worsening._(r'worsening'),
  ;

  /// Instantiate a new enum with the provided value.
  const ReportSummaryWeeklyProgressLatestTrendEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [ReportSummaryWeeklyProgressLatestTrendEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static ReportSummaryWeeklyProgressLatestTrendEnum? fromJson(dynamic value) => ReportSummaryWeeklyProgressLatestTrendEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [ReportSummaryWeeklyProgressLatestTrendEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<ReportSummaryWeeklyProgressLatestTrendEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReportSummaryWeeklyProgressLatestTrendEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReportSummaryWeeklyProgressLatestTrendEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [ReportSummaryWeeklyProgressLatestTrendEnum] to String,
/// and [decode] dynamic data back to [ReportSummaryWeeklyProgressLatestTrendEnum].
class ReportSummaryWeeklyProgressLatestTrendEnumTypeTransformer {
  factory ReportSummaryWeeklyProgressLatestTrendEnumTypeTransformer() => _instance ??= const ReportSummaryWeeklyProgressLatestTrendEnumTypeTransformer._();

  const ReportSummaryWeeklyProgressLatestTrendEnumTypeTransformer._();

  String encode(ReportSummaryWeeklyProgressLatestTrendEnum data) => data._value;

  /// Returns the instance of [ReportSummaryWeeklyProgressLatestTrendEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  ReportSummaryWeeklyProgressLatestTrendEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is ReportSummaryWeeklyProgressLatestTrendEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'improving': return ReportSummaryWeeklyProgressLatestTrendEnum.improving;
        case r'stable': return ReportSummaryWeeklyProgressLatestTrendEnum.stable;
        case r'worsening': return ReportSummaryWeeklyProgressLatestTrendEnum.worsening;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static ReportSummaryWeeklyProgressLatestTrendEnumTypeTransformer? _instance;
}


