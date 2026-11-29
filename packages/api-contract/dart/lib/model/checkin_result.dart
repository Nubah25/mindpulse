//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CheckinResult {
  /// Returns a new [CheckinResult] instance.
  CheckinResult({
    required this.checkin,
    required this.supportEvent,
  });

  CheckinResultCheckin checkin;

  SupportEvent? supportEvent;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CheckinResult &&
    other.checkin == checkin &&
    other.supportEvent == supportEvent;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (checkin.hashCode) +
    (supportEvent == null ? 0 : supportEvent!.hashCode);

  @override
  String toString() => 'CheckinResult[checkin=$checkin, supportEvent=$supportEvent]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'checkin'] = this.checkin;
    if (this.supportEvent != null) {
      json[r'supportEvent'] = this.supportEvent;
    } else {
      json[r'supportEvent'] = null;
    }
    return json;
  }

  /// Returns a new [CheckinResult] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CheckinResult? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'checkin'), 'Required key "CheckinResult[checkin]" is missing from JSON.');
        assert(json[r'checkin'] != null, 'Required key "CheckinResult[checkin]" has a null value in JSON.');
        assert(json.containsKey(r'supportEvent'), 'Required key "CheckinResult[supportEvent]" is missing from JSON.');
        return true;
      }());

      return CheckinResult(
        checkin: CheckinResultCheckin.fromJson(json[r'checkin'])!,
        supportEvent: SupportEvent.fromJson(json[r'supportEvent']),
      );
    }
    return null;
  }

  static List<CheckinResult> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CheckinResult>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CheckinResult.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CheckinResult> mapFromJson(dynamic json) {
    final map = <String, CheckinResult>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CheckinResult.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CheckinResult-objects as value to a dart map
  static Map<String, List<CheckinResult>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CheckinResult>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CheckinResult.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'checkin',
    'supportEvent',
  };
}

