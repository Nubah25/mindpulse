//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AnalyticsWeek {
  /// Returns a new [AnalyticsWeek] instance.
  AnalyticsWeek({
    required this.weekStart,
    required this.activeUsers,
    required this.weeklyProgress,
  });

  DateTime weekStart;

  /// Null when fewer than 10 people are behind the number.
  int? activeUsers;

  /// Weekly Progress answers that week
  int? weeklyProgress;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AnalyticsWeek &&
    other.weekStart == weekStart &&
    other.activeUsers == activeUsers &&
    other.weeklyProgress == weeklyProgress;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (weekStart.hashCode) +
    (activeUsers == null ? 0 : activeUsers!.hashCode) +
    (weeklyProgress == null ? 0 : weeklyProgress!.hashCode);

  @override
  String toString() => 'AnalyticsWeek[weekStart=$weekStart, activeUsers=$activeUsers, weeklyProgress=$weeklyProgress]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'weekStart'] = _dateFormatter.format(this.weekStart);
    if (this.activeUsers != null) {
      json[r'activeUsers'] = this.activeUsers;
    } else {
      json[r'activeUsers'] = null;
    }
    if (this.weeklyProgress != null) {
      json[r'weeklyProgress'] = this.weeklyProgress;
    } else {
      json[r'weeklyProgress'] = null;
    }
    return json;
  }

  /// Returns a new [AnalyticsWeek] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AnalyticsWeek? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'weekStart'), 'Required key "AnalyticsWeek[weekStart]" is missing from JSON.');
        assert(json[r'weekStart'] != null, 'Required key "AnalyticsWeek[weekStart]" has a null value in JSON.');
        assert(json.containsKey(r'activeUsers'), 'Required key "AnalyticsWeek[activeUsers]" is missing from JSON.');
        assert(json.containsKey(r'weeklyProgress'), 'Required key "AnalyticsWeek[weeklyProgress]" is missing from JSON.');
        return true;
      }());

      return AnalyticsWeek(
        weekStart: mapDateTime(json, r'weekStart', r'')!,
        activeUsers: mapValueOfType<int>(json, r'activeUsers'),
        weeklyProgress: mapValueOfType<int>(json, r'weeklyProgress'),
      );
    }
    return null;
  }

  static List<AnalyticsWeek> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AnalyticsWeek>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AnalyticsWeek.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AnalyticsWeek> mapFromJson(dynamic json) {
    final map = <String, AnalyticsWeek>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AnalyticsWeek.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AnalyticsWeek-objects as value to a dart map
  static Map<String, List<AnalyticsWeek>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AnalyticsWeek>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AnalyticsWeek.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'weekStart',
    'activeUsers',
    'weeklyProgress',
  };
}

