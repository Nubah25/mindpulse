//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrescriptionReviewPatientRemindersInner {
  /// Returns a new [PrescriptionReviewPatientRemindersInner] instance.
  PrescriptionReviewPatientRemindersInner({
    required this.name,
    required this.doseText,
    this.times = const [],
  });

  String name;

  String doseText;

  List<String> times;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PrescriptionReviewPatientRemindersInner &&
    other.name == name &&
    other.doseText == doseText &&
    _deepEquality.equals(other.times, times);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (name.hashCode) +
    (doseText.hashCode) +
    (times.hashCode);

  @override
  String toString() => 'PrescriptionReviewPatientRemindersInner[name=$name, doseText=$doseText, times=$times]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'name'] = this.name;
      json[r'doseText'] = this.doseText;
      json[r'times'] = this.times;
    return json;
  }

  /// Returns a new [PrescriptionReviewPatientRemindersInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrescriptionReviewPatientRemindersInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'name'), 'Required key "PrescriptionReviewPatientRemindersInner[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "PrescriptionReviewPatientRemindersInner[name]" has a null value in JSON.');
        assert(json.containsKey(r'doseText'), 'Required key "PrescriptionReviewPatientRemindersInner[doseText]" is missing from JSON.');
        assert(json[r'doseText'] != null, 'Required key "PrescriptionReviewPatientRemindersInner[doseText]" has a null value in JSON.');
        assert(json.containsKey(r'times'), 'Required key "PrescriptionReviewPatientRemindersInner[times]" is missing from JSON.');
        assert(json[r'times'] != null, 'Required key "PrescriptionReviewPatientRemindersInner[times]" has a null value in JSON.');
        return true;
      }());

      return PrescriptionReviewPatientRemindersInner(
        name: mapValueOfType<String>(json, r'name')!,
        doseText: mapValueOfType<String>(json, r'doseText')!,
        times: json[r'times'] is Iterable
            ? (json[r'times'] as Iterable).cast<String>().toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<PrescriptionReviewPatientRemindersInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PrescriptionReviewPatientRemindersInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrescriptionReviewPatientRemindersInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrescriptionReviewPatientRemindersInner> mapFromJson(dynamic json) {
    final map = <String, PrescriptionReviewPatientRemindersInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrescriptionReviewPatientRemindersInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrescriptionReviewPatientRemindersInner-objects as value to a dart map
  static Map<String, List<PrescriptionReviewPatientRemindersInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PrescriptionReviewPatientRemindersInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrescriptionReviewPatientRemindersInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
    'doseText',
    'times',
  };
}

