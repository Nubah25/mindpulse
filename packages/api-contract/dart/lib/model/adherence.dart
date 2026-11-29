//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Adherence {
  /// Returns a new [Adherence] instance.
  Adherence({
    required this.weekStart,
    this.days = const [],
    required this.daysTaken,
    required this.daysWithDoses,
    required this.lastMissed,
  });

  DateTime weekStart;

  List<AdherenceDaysInner> days;

  int daysTaken;

  int daysWithDoses;

  Dose? lastMissed;

  @override
  bool operator ==(Object other) => identical(this, other) || other is Adherence &&
    other.weekStart == weekStart &&
    _deepEquality.equals(other.days, days) &&
    other.daysTaken == daysTaken &&
    other.daysWithDoses == daysWithDoses &&
    other.lastMissed == lastMissed;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (weekStart.hashCode) +
    (days.hashCode) +
    (daysTaken.hashCode) +
    (daysWithDoses.hashCode) +
    (lastMissed == null ? 0 : lastMissed!.hashCode);

  @override
  String toString() => 'Adherence[weekStart=$weekStart, days=$days, daysTaken=$daysTaken, daysWithDoses=$daysWithDoses, lastMissed=$lastMissed]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'weekStart'] = _dateFormatter.format(this.weekStart);
      json[r'days'] = this.days;
      json[r'daysTaken'] = this.daysTaken;
      json[r'daysWithDoses'] = this.daysWithDoses;
    if (this.lastMissed != null) {
      json[r'lastMissed'] = this.lastMissed;
    } else {
      json[r'lastMissed'] = null;
    }
    return json;
  }

  /// Returns a new [Adherence] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Adherence? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'weekStart'), 'Required key "Adherence[weekStart]" is missing from JSON.');
        assert(json[r'weekStart'] != null, 'Required key "Adherence[weekStart]" has a null value in JSON.');
        assert(json.containsKey(r'days'), 'Required key "Adherence[days]" is missing from JSON.');
        assert(json[r'days'] != null, 'Required key "Adherence[days]" has a null value in JSON.');
        assert(json.containsKey(r'daysTaken'), 'Required key "Adherence[daysTaken]" is missing from JSON.');
        assert(json[r'daysTaken'] != null, 'Required key "Adherence[daysTaken]" has a null value in JSON.');
        assert(json.containsKey(r'daysWithDoses'), 'Required key "Adherence[daysWithDoses]" is missing from JSON.');
        assert(json[r'daysWithDoses'] != null, 'Required key "Adherence[daysWithDoses]" has a null value in JSON.');
        assert(json.containsKey(r'lastMissed'), 'Required key "Adherence[lastMissed]" is missing from JSON.');
        return true;
      }());

      return Adherence(
        weekStart: mapDateTime(json, r'weekStart', r'')!,
        days: AdherenceDaysInner.listFromJson(json[r'days']),
        daysTaken: mapValueOfType<int>(json, r'daysTaken')!,
        daysWithDoses: mapValueOfType<int>(json, r'daysWithDoses')!,
        lastMissed: Dose.fromJson(json[r'lastMissed']),
      );
    }
    return null;
  }

  static List<Adherence> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <Adherence>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Adherence.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Adherence> mapFromJson(dynamic json) {
    final map = <String, Adherence>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Adherence.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Adherence-objects as value to a dart map
  static Map<String, List<Adherence>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<Adherence>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Adherence.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'weekStart',
    'days',
    'daysTaken',
    'daysWithDoses',
    'lastMissed',
  };
}

