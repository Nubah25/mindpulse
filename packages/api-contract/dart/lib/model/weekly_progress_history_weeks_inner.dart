//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WeeklyProgressHistoryWeeksInner {
  /// Returns a new [WeeklyProgressHistoryWeeksInner] instance.
  WeeklyProgressHistoryWeeksInner({
    required this.weekStart,
    required this.weekEnd,
    required this.record,
  });

  DateTime weekStart;

  DateTime weekEnd;

  WeeklyProgressRecord? record;

  @override
  bool operator ==(Object other) => identical(this, other) || other is WeeklyProgressHistoryWeeksInner &&
    other.weekStart == weekStart &&
    other.weekEnd == weekEnd &&
    other.record == record;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (weekStart.hashCode) +
    (weekEnd.hashCode) +
    (record == null ? 0 : record!.hashCode);

  @override
  String toString() => 'WeeklyProgressHistoryWeeksInner[weekStart=$weekStart, weekEnd=$weekEnd, record=$record]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'weekStart'] = this.weekStart.toUtc().toIso8601String();
      json[r'weekEnd'] = this.weekEnd.toUtc().toIso8601String();
    if (this.record != null) {
      json[r'record'] = this.record;
    } else {
      json[r'record'] = null;
    }
    return json;
  }

  /// Returns a new [WeeklyProgressHistoryWeeksInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WeeklyProgressHistoryWeeksInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'weekStart'), 'Required key "WeeklyProgressHistoryWeeksInner[weekStart]" is missing from JSON.');
        assert(json[r'weekStart'] != null, 'Required key "WeeklyProgressHistoryWeeksInner[weekStart]" has a null value in JSON.');
        assert(json.containsKey(r'weekEnd'), 'Required key "WeeklyProgressHistoryWeeksInner[weekEnd]" is missing from JSON.');
        assert(json[r'weekEnd'] != null, 'Required key "WeeklyProgressHistoryWeeksInner[weekEnd]" has a null value in JSON.');
        assert(json.containsKey(r'record'), 'Required key "WeeklyProgressHistoryWeeksInner[record]" is missing from JSON.');
        return true;
      }());

      return WeeklyProgressHistoryWeeksInner(
        weekStart: mapDateTime(json, r'weekStart', r'')!,
        weekEnd: mapDateTime(json, r'weekEnd', r'')!,
        record: WeeklyProgressRecord.fromJson(json[r'record']),
      );
    }
    return null;
  }

  static List<WeeklyProgressHistoryWeeksInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressHistoryWeeksInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressHistoryWeeksInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WeeklyProgressHistoryWeeksInner> mapFromJson(dynamic json) {
    final map = <String, WeeklyProgressHistoryWeeksInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WeeklyProgressHistoryWeeksInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WeeklyProgressHistoryWeeksInner-objects as value to a dart map
  static Map<String, List<WeeklyProgressHistoryWeeksInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<WeeklyProgressHistoryWeeksInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WeeklyProgressHistoryWeeksInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'weekStart',
    'weekEnd',
    'record',
  };
}

