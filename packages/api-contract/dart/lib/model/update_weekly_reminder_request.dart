//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpdateWeeklyReminderRequest {
  /// Returns a new [UpdateWeeklyReminderRequest] instance.
  UpdateWeeklyReminderRequest({
    this.day,
    this.time,
    this.pushEnabled,
    this.timezone,
    this.introSeen,
  });

  /// Minimum value: 0
  /// Maximum value: 6
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  int? day;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? time;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? pushEnabled;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? timezone;

  /// The one-time \"Check-ins are now Weekly Progress\" sheet was shown
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? introSeen;

  @override
  bool operator ==(Object other) => identical(this, other) || other is UpdateWeeklyReminderRequest &&
    other.day == day &&
    other.time == time &&
    other.pushEnabled == pushEnabled &&
    other.timezone == timezone &&
    other.introSeen == introSeen;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (day == null ? 0 : day!.hashCode) +
    (time == null ? 0 : time!.hashCode) +
    (pushEnabled == null ? 0 : pushEnabled!.hashCode) +
    (timezone == null ? 0 : timezone!.hashCode) +
    (introSeen == null ? 0 : introSeen!.hashCode);

  @override
  String toString() => 'UpdateWeeklyReminderRequest[day=$day, time=$time, pushEnabled=$pushEnabled, timezone=$timezone, introSeen=$introSeen]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.day != null) {
      json[r'day'] = this.day;
    } else {
      json[r'day'] = null;
    }
    if (this.time != null) {
      json[r'time'] = this.time;
    } else {
      json[r'time'] = null;
    }
    if (this.pushEnabled != null) {
      json[r'pushEnabled'] = this.pushEnabled;
    } else {
      json[r'pushEnabled'] = null;
    }
    if (this.timezone != null) {
      json[r'timezone'] = this.timezone;
    } else {
      json[r'timezone'] = null;
    }
    if (this.introSeen != null) {
      json[r'introSeen'] = this.introSeen;
    } else {
      json[r'introSeen'] = null;
    }
    return json;
  }

  /// Returns a new [UpdateWeeklyReminderRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpdateWeeklyReminderRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return UpdateWeeklyReminderRequest(
        day: mapValueOfType<int>(json, r'day'),
        time: mapValueOfType<String>(json, r'time'),
        pushEnabled: mapValueOfType<bool>(json, r'pushEnabled'),
        timezone: mapValueOfType<String>(json, r'timezone'),
        introSeen: mapValueOfType<bool>(json, r'introSeen'),
      );
    }
    return null;
  }

  static List<UpdateWeeklyReminderRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <UpdateWeeklyReminderRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpdateWeeklyReminderRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpdateWeeklyReminderRequest> mapFromJson(dynamic json) {
    final map = <String, UpdateWeeklyReminderRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpdateWeeklyReminderRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpdateWeeklyReminderRequest-objects as value to a dart map
  static Map<String, List<UpdateWeeklyReminderRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<UpdateWeeklyReminderRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpdateWeeklyReminderRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}

