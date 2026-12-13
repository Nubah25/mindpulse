//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WeeklyProgressStatus {
  /// Returns a new [WeeklyProgressStatus] instance.
  WeeklyProgressStatus({
    required this.due,
    this.dueSince,
    required this.nextDueAt,
    this.lastCompletedAt,
    required this.showIntro,
    required this.reminder,
  });

  bool due;

  DateTime? dueSince;

  DateTime nextDueAt;

  DateTime? lastCompletedAt;

  /// Show \"Check-ins are now Weekly Progress\" once (existing users only)
  bool showIntro;

  WeeklyReminder reminder;

  @override
  bool operator ==(Object other) => identical(this, other) || other is WeeklyProgressStatus &&
    other.due == due &&
    other.dueSince == dueSince &&
    other.nextDueAt == nextDueAt &&
    other.lastCompletedAt == lastCompletedAt &&
    other.showIntro == showIntro &&
    other.reminder == reminder;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (due.hashCode) +
    (dueSince == null ? 0 : dueSince!.hashCode) +
    (nextDueAt.hashCode) +
    (lastCompletedAt == null ? 0 : lastCompletedAt!.hashCode) +
    (showIntro.hashCode) +
    (reminder.hashCode);

  @override
  String toString() => 'WeeklyProgressStatus[due=$due, dueSince=$dueSince, nextDueAt=$nextDueAt, lastCompletedAt=$lastCompletedAt, showIntro=$showIntro, reminder=$reminder]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'due'] = this.due;
    if (this.dueSince != null) {
      json[r'dueSince'] = this.dueSince!.toUtc().toIso8601String();
    } else {
      json[r'dueSince'] = null;
    }
      json[r'nextDueAt'] = this.nextDueAt.toUtc().toIso8601String();
    if (this.lastCompletedAt != null) {
      json[r'lastCompletedAt'] = this.lastCompletedAt!.toUtc().toIso8601String();
    } else {
      json[r'lastCompletedAt'] = null;
    }
      json[r'showIntro'] = this.showIntro;
      json[r'reminder'] = this.reminder;
    return json;
  }

  /// Returns a new [WeeklyProgressStatus] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WeeklyProgressStatus? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'due'), 'Required key "WeeklyProgressStatus[due]" is missing from JSON.');
        assert(json[r'due'] != null, 'Required key "WeeklyProgressStatus[due]" has a null value in JSON.');
        assert(json.containsKey(r'nextDueAt'), 'Required key "WeeklyProgressStatus[nextDueAt]" is missing from JSON.');
        assert(json[r'nextDueAt'] != null, 'Required key "WeeklyProgressStatus[nextDueAt]" has a null value in JSON.');
        assert(json.containsKey(r'showIntro'), 'Required key "WeeklyProgressStatus[showIntro]" is missing from JSON.');
        assert(json[r'showIntro'] != null, 'Required key "WeeklyProgressStatus[showIntro]" has a null value in JSON.');
        assert(json.containsKey(r'reminder'), 'Required key "WeeklyProgressStatus[reminder]" is missing from JSON.');
        assert(json[r'reminder'] != null, 'Required key "WeeklyProgressStatus[reminder]" has a null value in JSON.');
        return true;
      }());

      return WeeklyProgressStatus(
        due: mapValueOfType<bool>(json, r'due')!,
        dueSince: mapDateTime(json, r'dueSince', r''),
        nextDueAt: mapDateTime(json, r'nextDueAt', r'')!,
        lastCompletedAt: mapDateTime(json, r'lastCompletedAt', r''),
        showIntro: mapValueOfType<bool>(json, r'showIntro')!,
        reminder: WeeklyReminder.fromJson(json[r'reminder'])!,
      );
    }
    return null;
  }

  static List<WeeklyProgressStatus> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressStatus>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressStatus.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WeeklyProgressStatus> mapFromJson(dynamic json) {
    final map = <String, WeeklyProgressStatus>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WeeklyProgressStatus.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WeeklyProgressStatus-objects as value to a dart map
  static Map<String, List<WeeklyProgressStatus>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<WeeklyProgressStatus>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WeeklyProgressStatus.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'due',
    'nextDueAt',
    'showIntro',
    'reminder',
  };
}

