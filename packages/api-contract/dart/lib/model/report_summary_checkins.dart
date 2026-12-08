//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReportSummaryCheckins {
  /// Returns a new [ReportSummaryCheckins] instance.
  ReportSummaryCheckins({
    required this.daily,
    required this.days,
    required this.weekly,
    this.weeklyTrend,
  });

  int daily;

  int days;

  int weekly;

  String? weeklyTrend;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ReportSummaryCheckins &&
    other.daily == daily &&
    other.days == days &&
    other.weekly == weekly &&
    other.weeklyTrend == weeklyTrend;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (daily.hashCode) +
    (days.hashCode) +
    (weekly.hashCode) +
    (weeklyTrend == null ? 0 : weeklyTrend!.hashCode);

  @override
  String toString() => 'ReportSummaryCheckins[daily=$daily, days=$days, weekly=$weekly, weeklyTrend=$weeklyTrend]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'daily'] = this.daily;
      json[r'days'] = this.days;
      json[r'weekly'] = this.weekly;
    if (this.weeklyTrend != null) {
      json[r'weeklyTrend'] = this.weeklyTrend;
    } else {
      json[r'weeklyTrend'] = null;
    }
    return json;
  }

  /// Returns a new [ReportSummaryCheckins] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReportSummaryCheckins? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'daily'), 'Required key "ReportSummaryCheckins[daily]" is missing from JSON.');
        assert(json[r'daily'] != null, 'Required key "ReportSummaryCheckins[daily]" has a null value in JSON.');
        assert(json.containsKey(r'days'), 'Required key "ReportSummaryCheckins[days]" is missing from JSON.');
        assert(json[r'days'] != null, 'Required key "ReportSummaryCheckins[days]" has a null value in JSON.');
        assert(json.containsKey(r'weekly'), 'Required key "ReportSummaryCheckins[weekly]" is missing from JSON.');
        assert(json[r'weekly'] != null, 'Required key "ReportSummaryCheckins[weekly]" has a null value in JSON.');
        return true;
      }());

      return ReportSummaryCheckins(
        daily: mapValueOfType<int>(json, r'daily')!,
        days: mapValueOfType<int>(json, r'days')!,
        weekly: mapValueOfType<int>(json, r'weekly')!,
        weeklyTrend: mapValueOfType<String>(json, r'weeklyTrend'),
      );
    }
    return null;
  }

  static List<ReportSummaryCheckins> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReportSummaryCheckins>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReportSummaryCheckins.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReportSummaryCheckins> mapFromJson(dynamic json) {
    final map = <String, ReportSummaryCheckins>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReportSummaryCheckins.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReportSummaryCheckins-objects as value to a dart map
  static Map<String, List<ReportSummaryCheckins>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ReportSummaryCheckins>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReportSummaryCheckins.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'daily',
    'days',
    'weekly',
  };
}

