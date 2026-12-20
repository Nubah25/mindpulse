//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DoseTime {
  /// Returns a new [DoseTime] instance.
  DoseTime({
    required this.at,
    required this.date,
    required this.time,
    this.doses = const [],
  });

  DateTime at;

  DateTime date;

  /// Local HH:mm
  String time;

  List<ScheduledDose> doses;

  @override
  bool operator ==(Object other) => identical(this, other) || other is DoseTime &&
    other.at == at &&
    other.date == date &&
    other.time == time &&
    _deepEquality.equals(other.doses, doses);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (at.hashCode) +
    (date.hashCode) +
    (time.hashCode) +
    (doses.hashCode);

  @override
  String toString() => 'DoseTime[at=$at, date=$date, time=$time, doses=$doses]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'at'] = this.at.toUtc().toIso8601String();
      json[r'date'] = _dateFormatter.format(this.date);
      json[r'time'] = this.time;
      json[r'doses'] = this.doses;
    return json;
  }

  /// Returns a new [DoseTime] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DoseTime? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'at'), 'Required key "DoseTime[at]" is missing from JSON.');
        assert(json[r'at'] != null, 'Required key "DoseTime[at]" has a null value in JSON.');
        assert(json.containsKey(r'date'), 'Required key "DoseTime[date]" is missing from JSON.');
        assert(json[r'date'] != null, 'Required key "DoseTime[date]" has a null value in JSON.');
        assert(json.containsKey(r'time'), 'Required key "DoseTime[time]" is missing from JSON.');
        assert(json[r'time'] != null, 'Required key "DoseTime[time]" has a null value in JSON.');
        assert(json.containsKey(r'doses'), 'Required key "DoseTime[doses]" is missing from JSON.');
        assert(json[r'doses'] != null, 'Required key "DoseTime[doses]" has a null value in JSON.');
        return true;
      }());

      return DoseTime(
        at: mapDateTime(json, r'at', r'')!,
        date: mapDateTime(json, r'date', r'')!,
        time: mapValueOfType<String>(json, r'time')!,
        doses: ScheduledDose.listFromJson(json[r'doses']),
      );
    }
    return null;
  }

  static List<DoseTime> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <DoseTime>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DoseTime.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DoseTime> mapFromJson(dynamic json) {
    final map = <String, DoseTime>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DoseTime.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DoseTime-objects as value to a dart map
  static Map<String, List<DoseTime>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<DoseTime>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DoseTime.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'at',
    'date',
    'time',
    'doses',
  };
}

