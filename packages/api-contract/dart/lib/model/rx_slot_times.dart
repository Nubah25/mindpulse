//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RxSlotTimes {
  /// Returns a new [RxSlotTimes] instance.
  RxSlotTimes({
    this.morning,
    this.noon,
    this.evening,
    this.night,
    this.bedtime,
  });

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? morning;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? noon;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? evening;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? night;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? bedtime;

  @override
  bool operator ==(Object other) => identical(this, other) || other is RxSlotTimes &&
    other.morning == morning &&
    other.noon == noon &&
    other.evening == evening &&
    other.night == night &&
    other.bedtime == bedtime;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (morning == null ? 0 : morning!.hashCode) +
    (noon == null ? 0 : noon!.hashCode) +
    (evening == null ? 0 : evening!.hashCode) +
    (night == null ? 0 : night!.hashCode) +
    (bedtime == null ? 0 : bedtime!.hashCode);

  @override
  String toString() => 'RxSlotTimes[morning=$morning, noon=$noon, evening=$evening, night=$night, bedtime=$bedtime]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.morning != null) {
      json[r'morning'] = this.morning;
    } else {
      json[r'morning'] = null;
    }
    if (this.noon != null) {
      json[r'noon'] = this.noon;
    } else {
      json[r'noon'] = null;
    }
    if (this.evening != null) {
      json[r'evening'] = this.evening;
    } else {
      json[r'evening'] = null;
    }
    if (this.night != null) {
      json[r'night'] = this.night;
    } else {
      json[r'night'] = null;
    }
    if (this.bedtime != null) {
      json[r'bedtime'] = this.bedtime;
    } else {
      json[r'bedtime'] = null;
    }
    return json;
  }

  /// Returns a new [RxSlotTimes] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RxSlotTimes? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return RxSlotTimes(
        morning: mapValueOfType<String>(json, r'morning'),
        noon: mapValueOfType<String>(json, r'noon'),
        evening: mapValueOfType<String>(json, r'evening'),
        night: mapValueOfType<String>(json, r'night'),
        bedtime: mapValueOfType<String>(json, r'bedtime'),
      );
    }
    return null;
  }

  static List<RxSlotTimes> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RxSlotTimes>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RxSlotTimes.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RxSlotTimes> mapFromJson(dynamic json) {
    final map = <String, RxSlotTimes>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RxSlotTimes.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RxSlotTimes-objects as value to a dart map
  static Map<String, List<RxSlotTimes>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<RxSlotTimes>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RxSlotTimes.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}

