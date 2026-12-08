//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrescriptionReviewPatient {
  /// Returns a new [PrescriptionReviewPatient] instance.
  PrescriptionReviewPatient({
    required this.firstName,
    this.age,
    this.medicines = const [],
    this.reminders = const [],
  });

  String firstName;

  int? age;

  List<String> medicines;

  List<PrescriptionReviewPatientRemindersInner> reminders;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PrescriptionReviewPatient &&
    other.firstName == firstName &&
    other.age == age &&
    _deepEquality.equals(other.medicines, medicines) &&
    _deepEquality.equals(other.reminders, reminders);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (firstName.hashCode) +
    (age == null ? 0 : age!.hashCode) +
    (medicines.hashCode) +
    (reminders.hashCode);

  @override
  String toString() => 'PrescriptionReviewPatient[firstName=$firstName, age=$age, medicines=$medicines, reminders=$reminders]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'firstName'] = this.firstName;
    if (this.age != null) {
      json[r'age'] = this.age;
    } else {
      json[r'age'] = null;
    }
      json[r'medicines'] = this.medicines;
      json[r'reminders'] = this.reminders;
    return json;
  }

  /// Returns a new [PrescriptionReviewPatient] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrescriptionReviewPatient? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'firstName'), 'Required key "PrescriptionReviewPatient[firstName]" is missing from JSON.');
        assert(json[r'firstName'] != null, 'Required key "PrescriptionReviewPatient[firstName]" has a null value in JSON.');
        assert(json.containsKey(r'medicines'), 'Required key "PrescriptionReviewPatient[medicines]" is missing from JSON.');
        assert(json[r'medicines'] != null, 'Required key "PrescriptionReviewPatient[medicines]" has a null value in JSON.');
        assert(json.containsKey(r'reminders'), 'Required key "PrescriptionReviewPatient[reminders]" is missing from JSON.');
        assert(json[r'reminders'] != null, 'Required key "PrescriptionReviewPatient[reminders]" has a null value in JSON.');
        return true;
      }());

      return PrescriptionReviewPatient(
        firstName: mapValueOfType<String>(json, r'firstName')!,
        age: mapValueOfType<int>(json, r'age'),
        medicines: json[r'medicines'] is Iterable
            ? (json[r'medicines'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        reminders: PrescriptionReviewPatientRemindersInner.listFromJson(json[r'reminders']),
      );
    }
    return null;
  }

  static List<PrescriptionReviewPatient> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PrescriptionReviewPatient>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrescriptionReviewPatient.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrescriptionReviewPatient> mapFromJson(dynamic json) {
    final map = <String, PrescriptionReviewPatient>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrescriptionReviewPatient.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrescriptionReviewPatient-objects as value to a dart map
  static Map<String, List<PrescriptionReviewPatient>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PrescriptionReviewPatient>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrescriptionReviewPatient.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'firstName',
    'medicines',
    'reminders',
  };
}

