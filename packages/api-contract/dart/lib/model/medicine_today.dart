//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MedicineToday {
  /// Returns a new [MedicineToday] instance.
  MedicineToday({
    required this.date,
    this.doses = const [],
  });

  DateTime date;

  List<Dose> doses;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MedicineToday &&
    other.date == date &&
    _deepEquality.equals(other.doses, doses);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (date.hashCode) +
    (doses.hashCode);

  @override
  String toString() => 'MedicineToday[date=$date, doses=$doses]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'date'] = _dateFormatter.format(this.date);
      json[r'doses'] = this.doses;
    return json;
  }

  /// Returns a new [MedicineToday] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MedicineToday? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'date'), 'Required key "MedicineToday[date]" is missing from JSON.');
        assert(json[r'date'] != null, 'Required key "MedicineToday[date]" has a null value in JSON.');
        assert(json.containsKey(r'doses'), 'Required key "MedicineToday[doses]" is missing from JSON.');
        assert(json[r'doses'] != null, 'Required key "MedicineToday[doses]" has a null value in JSON.');
        return true;
      }());

      return MedicineToday(
        date: mapDateTime(json, r'date', r'')!,
        doses: Dose.listFromJson(json[r'doses']),
      );
    }
    return null;
  }

  static List<MedicineToday> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MedicineToday>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MedicineToday.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MedicineToday> mapFromJson(dynamic json) {
    final map = <String, MedicineToday>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MedicineToday.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MedicineToday-objects as value to a dart map
  static Map<String, List<MedicineToday>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MedicineToday>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MedicineToday.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
    'doses',
  };
}

