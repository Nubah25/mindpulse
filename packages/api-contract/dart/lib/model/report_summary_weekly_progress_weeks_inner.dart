//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReportSummaryWeeklyProgressWeeksInner {
  /// Returns a new [ReportSummaryWeeklyProgressWeeksInner] instance.
  ReportSummaryWeeklyProgressWeeksInner({
    required this.date,
    required this.total,
    required this.band,
  });

  DateTime date;

  num total;

  ReportSummaryWeeklyProgressWeeksInnerBandEnum? band;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ReportSummaryWeeklyProgressWeeksInner &&
    other.date == date &&
    other.total == total &&
    other.band == band;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (date.hashCode) +
    (total.hashCode) +
    (band == null ? 0 : band!.hashCode);

  @override
  String toString() => 'ReportSummaryWeeklyProgressWeeksInner[date=$date, total=$total, band=$band]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'date'] = _dateFormatter.format(this.date);
      json[r'total'] = this.total;
    if (this.band != null) {
      json[r'band'] = this.band;
    } else {
      json[r'band'] = null;
    }
    return json;
  }

  /// Returns a new [ReportSummaryWeeklyProgressWeeksInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReportSummaryWeeklyProgressWeeksInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'date'), 'Required key "ReportSummaryWeeklyProgressWeeksInner[date]" is missing from JSON.');
        assert(json[r'date'] != null, 'Required key "ReportSummaryWeeklyProgressWeeksInner[date]" has a null value in JSON.');
        assert(json.containsKey(r'total'), 'Required key "ReportSummaryWeeklyProgressWeeksInner[total]" is missing from JSON.');
        assert(json[r'total'] != null, 'Required key "ReportSummaryWeeklyProgressWeeksInner[total]" has a null value in JSON.');
        assert(json.containsKey(r'band'), 'Required key "ReportSummaryWeeklyProgressWeeksInner[band]" is missing from JSON.');
        return true;
      }());

      return ReportSummaryWeeklyProgressWeeksInner(
        date: mapDateTime(json, r'date', r'')!,
        total: num.parse('${json[r'total']}'),
        band: ReportSummaryWeeklyProgressWeeksInnerBandEnum.fromJson(json[r'band']),
      );
    }
    return null;
  }

  static List<ReportSummaryWeeklyProgressWeeksInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReportSummaryWeeklyProgressWeeksInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReportSummaryWeeklyProgressWeeksInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReportSummaryWeeklyProgressWeeksInner> mapFromJson(dynamic json) {
    final map = <String, ReportSummaryWeeklyProgressWeeksInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReportSummaryWeeklyProgressWeeksInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReportSummaryWeeklyProgressWeeksInner-objects as value to a dart map
  static Map<String, List<ReportSummaryWeeklyProgressWeeksInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ReportSummaryWeeklyProgressWeeksInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReportSummaryWeeklyProgressWeeksInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
    'total',
    'band',
  };
}


enum ReportSummaryWeeklyProgressWeeksInnerBandEnum {
  low._(r'low'),
  moderate._(r'moderate'),
  high._(r'high'),
  ;

  /// Instantiate a new enum with the provided value.
  const ReportSummaryWeeklyProgressWeeksInnerBandEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [ReportSummaryWeeklyProgressWeeksInnerBandEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static ReportSummaryWeeklyProgressWeeksInnerBandEnum? fromJson(dynamic value) => ReportSummaryWeeklyProgressWeeksInnerBandEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [ReportSummaryWeeklyProgressWeeksInnerBandEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<ReportSummaryWeeklyProgressWeeksInnerBandEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReportSummaryWeeklyProgressWeeksInnerBandEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReportSummaryWeeklyProgressWeeksInnerBandEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [ReportSummaryWeeklyProgressWeeksInnerBandEnum] to String,
/// and [decode] dynamic data back to [ReportSummaryWeeklyProgressWeeksInnerBandEnum].
class ReportSummaryWeeklyProgressWeeksInnerBandEnumTypeTransformer {
  factory ReportSummaryWeeklyProgressWeeksInnerBandEnumTypeTransformer() => _instance ??= const ReportSummaryWeeklyProgressWeeksInnerBandEnumTypeTransformer._();

  const ReportSummaryWeeklyProgressWeeksInnerBandEnumTypeTransformer._();

  String encode(ReportSummaryWeeklyProgressWeeksInnerBandEnum data) => data._value;

  /// Returns the instance of [ReportSummaryWeeklyProgressWeeksInnerBandEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  ReportSummaryWeeklyProgressWeeksInnerBandEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is ReportSummaryWeeklyProgressWeeksInnerBandEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'low': return ReportSummaryWeeklyProgressWeeksInnerBandEnum.low;
        case r'moderate': return ReportSummaryWeeklyProgressWeeksInnerBandEnum.moderate;
        case r'high': return ReportSummaryWeeklyProgressWeeksInnerBandEnum.high;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static ReportSummaryWeeklyProgressWeeksInnerBandEnumTypeTransformer? _instance;
}


