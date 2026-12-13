//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WeeklyReminder {
  /// Returns a new [WeeklyReminder] instance.
  WeeklyReminder({
    required this.day,
    required this.time,
    required this.pushEnabled,
    required this.timezone,
  });

  /// 0 = Sunday … 6 = Saturday
  int day;

  /// HH:mm, local time
  String time;

  bool pushEnabled;

  String timezone;

  @override
  bool operator ==(Object other) => identical(this, other) || other is WeeklyReminder &&
    other.day == day &&
    other.time == time &&
    other.pushEnabled == pushEnabled &&
    other.timezone == timezone;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (day.hashCode) +
    (time.hashCode) +
    (pushEnabled.hashCode) +
    (timezone.hashCode);

  @override
  String toString() => 'WeeklyReminder[day=$day, time=$time, pushEnabled=$pushEnabled, timezone=$timezone]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'day'] = this.day;
      json[r'time'] = this.time;
      json[r'pushEnabled'] = this.pushEnabled;
      json[r'timezone'] = this.timezone;
    return json;
  }

  /// Returns a new [WeeklyReminder] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WeeklyReminder? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'day'), 'Required key "WeeklyReminder[day]" is missing from JSON.');
        assert(json[r'day'] != null, 'Required key "WeeklyReminder[day]" has a null value in JSON.');
        assert(json.containsKey(r'time'), 'Required key "WeeklyReminder[time]" is missing from JSON.');
        assert(json[r'time'] != null, 'Required key "WeeklyReminder[time]" has a null value in JSON.');
        assert(json.containsKey(r'pushEnabled'), 'Required key "WeeklyReminder[pushEnabled]" is missing from JSON.');
        assert(json[r'pushEnabled'] != null, 'Required key "WeeklyReminder[pushEnabled]" has a null value in JSON.');
        assert(json.containsKey(r'timezone'), 'Required key "WeeklyReminder[timezone]" is missing from JSON.');
        assert(json[r'timezone'] != null, 'Required key "WeeklyReminder[timezone]" has a null value in JSON.');
        return true;
      }());

      return WeeklyReminder(
        day: mapValueOfType<int>(json, r'day')!,
        time: mapValueOfType<String>(json, r'time')!,
        pushEnabled: mapValueOfType<bool>(json, r'pushEnabled')!,
        timezone: mapValueOfType<String>(json, r'timezone')!,
      );
    }
    return null;
  }

  static List<WeeklyReminder> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyReminder>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyReminder.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WeeklyReminder> mapFromJson(dynamic json) {
    final map = <String, WeeklyReminder>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WeeklyReminder.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WeeklyReminder-objects as value to a dart map
  static Map<String, List<WeeklyReminder>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<WeeklyReminder>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WeeklyReminder.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'day',
    'time',
    'pushEnabled',
    'timezone',
  };
}

