//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ScheduledDose {
  /// Returns a new [ScheduledDose] instance.
  ScheduledDose({
    required this.prescriptionId,
    required this.name,
    required this.doseText,
    required this.meal,
    this.form,
    this.strengthText,
    this.instructionsText,
  });

  String prescriptionId;

  String name;

  /// As written (the slot's own dose, else the medicine's). Never computed.
  String doseText;

  RxMeal meal;

  String? form;

  String? strengthText;

  String? instructionsText;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ScheduledDose &&
    other.prescriptionId == prescriptionId &&
    other.name == name &&
    other.doseText == doseText &&
    other.meal == meal &&
    other.form == form &&
    other.strengthText == strengthText &&
    other.instructionsText == instructionsText;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (prescriptionId.hashCode) +
    (name.hashCode) +
    (doseText.hashCode) +
    (meal.hashCode) +
    (form == null ? 0 : form!.hashCode) +
    (strengthText == null ? 0 : strengthText!.hashCode) +
    (instructionsText == null ? 0 : instructionsText!.hashCode);

  @override
  String toString() => 'ScheduledDose[prescriptionId=$prescriptionId, name=$name, doseText=$doseText, meal=$meal, form=$form, strengthText=$strengthText, instructionsText=$instructionsText]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'prescriptionId'] = this.prescriptionId;
      json[r'name'] = this.name;
      json[r'doseText'] = this.doseText;
      json[r'meal'] = this.meal;
    if (this.form != null) {
      json[r'form'] = this.form;
    } else {
      json[r'form'] = null;
    }
    if (this.strengthText != null) {
      json[r'strengthText'] = this.strengthText;
    } else {
      json[r'strengthText'] = null;
    }
    if (this.instructionsText != null) {
      json[r'instructionsText'] = this.instructionsText;
    } else {
      json[r'instructionsText'] = null;
    }
    return json;
  }

  /// Returns a new [ScheduledDose] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ScheduledDose? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'prescriptionId'), 'Required key "ScheduledDose[prescriptionId]" is missing from JSON.');
        assert(json[r'prescriptionId'] != null, 'Required key "ScheduledDose[prescriptionId]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "ScheduledDose[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "ScheduledDose[name]" has a null value in JSON.');
        assert(json.containsKey(r'doseText'), 'Required key "ScheduledDose[doseText]" is missing from JSON.');
        assert(json[r'doseText'] != null, 'Required key "ScheduledDose[doseText]" has a null value in JSON.');
        assert(json.containsKey(r'meal'), 'Required key "ScheduledDose[meal]" is missing from JSON.');
        assert(json[r'meal'] != null, 'Required key "ScheduledDose[meal]" has a null value in JSON.');
        return true;
      }());

      return ScheduledDose(
        prescriptionId: mapValueOfType<String>(json, r'prescriptionId')!,
        name: mapValueOfType<String>(json, r'name')!,
        doseText: mapValueOfType<String>(json, r'doseText')!,
        meal: RxMeal.fromJson(json[r'meal'])!,
        form: mapValueOfType<String>(json, r'form'),
        strengthText: mapValueOfType<String>(json, r'strengthText'),
        instructionsText: mapValueOfType<String>(json, r'instructionsText'),
      );
    }
    return null;
  }

  static List<ScheduledDose> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ScheduledDose>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ScheduledDose.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ScheduledDose> mapFromJson(dynamic json) {
    final map = <String, ScheduledDose>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ScheduledDose.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ScheduledDose-objects as value to a dart map
  static Map<String, List<ScheduledDose>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ScheduledDose>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ScheduledDose.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'prescriptionId',
    'name',
    'doseText',
    'meal',
  };
}

