//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReportSummaryWeeklyProgress {
  /// Returns a new [ReportSummaryWeeklyProgress] instance.
  ReportSummaryWeeklyProgress({
    required this.latest,
    required this.weeksAnswered,
    this.weeks = const [],
  });

  ReportSummaryWeeklyProgressLatest? latest;

  int weeksAnswered;

  List<ReportSummaryWeeklyProgressWeeksInner> weeks;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ReportSummaryWeeklyProgress &&
    other.latest == latest &&
    other.weeksAnswered == weeksAnswered &&
    _deepEquality.equals(other.weeks, weeks);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (latest == null ? 0 : latest!.hashCode) +
    (weeksAnswered.hashCode) +
    (weeks.hashCode);

  @override
  String toString() => 'ReportSummaryWeeklyProgress[latest=$latest, weeksAnswered=$weeksAnswered, weeks=$weeks]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.latest != null) {
      json[r'latest'] = this.latest;
    } else {
      json[r'latest'] = null;
    }
      json[r'weeksAnswered'] = this.weeksAnswered;
      json[r'weeks'] = this.weeks;
    return json;
  }

  /// Returns a new [ReportSummaryWeeklyProgress] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReportSummaryWeeklyProgress? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'latest'), 'Required key "ReportSummaryWeeklyProgress[latest]" is missing from JSON.');
        assert(json.containsKey(r'weeksAnswered'), 'Required key "ReportSummaryWeeklyProgress[weeksAnswered]" is missing from JSON.');
        assert(json[r'weeksAnswered'] != null, 'Required key "ReportSummaryWeeklyProgress[weeksAnswered]" has a null value in JSON.');
        assert(json.containsKey(r'weeks'), 'Required key "ReportSummaryWeeklyProgress[weeks]" is missing from JSON.');
        assert(json[r'weeks'] != null, 'Required key "ReportSummaryWeeklyProgress[weeks]" has a null value in JSON.');
        return true;
      }());

      return ReportSummaryWeeklyProgress(
        latest: ReportSummaryWeeklyProgressLatest.fromJson(json[r'latest']),
        weeksAnswered: mapValueOfType<int>(json, r'weeksAnswered')!,
        weeks: ReportSummaryWeeklyProgressWeeksInner.listFromJson(json[r'weeks']),
      );
    }
    return null;
  }

  static List<ReportSummaryWeeklyProgress> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReportSummaryWeeklyProgress>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReportSummaryWeeklyProgress.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReportSummaryWeeklyProgress> mapFromJson(dynamic json) {
    final map = <String, ReportSummaryWeeklyProgress>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReportSummaryWeeklyProgress.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReportSummaryWeeklyProgress-objects as value to a dart map
  static Map<String, List<ReportSummaryWeeklyProgress>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ReportSummaryWeeklyProgress>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReportSummaryWeeklyProgress.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'latest',
    'weeksAnswered',
    'weeks',
  };
}

