//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RxDraftMedicine {
  /// Returns a new [RxDraftMedicine] instance.
  RxDraftMedicine({
    required this.id,
    required this.name,
    required this.form,
    required this.strengthText,
    required this.doseText,
    required this.instructionsText,
    this.phases = const [],
    this.flags = const [],
    required this.confidence,
    required this.region,
  });

  String id;

  String name;

  RxForm? form;

  String strengthText;

  String doseText;

  String instructionsText;

  /// Null when the schedule couldn't be read; the patient sets it.
  List<RxPhase>? phases;

  /// Fields the patient must look at before confirming.
  List<RxField> flags;

  RxDraftMedicineConfidence confidence;

  RxDraftMedicineRegion? region;

  @override
  bool operator ==(Object other) => identical(this, other) || other is RxDraftMedicine &&
    other.id == id &&
    other.name == name &&
    other.form == form &&
    other.strengthText == strengthText &&
    other.doseText == doseText &&
    other.instructionsText == instructionsText &&
    _deepEquality.equals(other.phases, phases) &&
    _deepEquality.equals(other.flags, flags) &&
    other.confidence == confidence &&
    other.region == region;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (form == null ? 0 : form!.hashCode) +
    (strengthText.hashCode) +
    (doseText.hashCode) +
    (instructionsText.hashCode) +
    (phases == null ? 0 : phases!.hashCode) +
    (flags.hashCode) +
    (confidence.hashCode) +
    (region == null ? 0 : region!.hashCode);

  @override
  String toString() => 'RxDraftMedicine[id=$id, name=$name, form=$form, strengthText=$strengthText, doseText=$doseText, instructionsText=$instructionsText, phases=$phases, flags=$flags, confidence=$confidence, region=$region]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'name'] = this.name;
    if (this.form != null) {
      json[r'form'] = this.form;
    } else {
      json[r'form'] = null;
    }
      json[r'strengthText'] = this.strengthText;
      json[r'doseText'] = this.doseText;
      json[r'instructionsText'] = this.instructionsText;
    if (this.phases != null) {
      json[r'phases'] = this.phases;
    } else {
      json[r'phases'] = null;
    }
      json[r'flags'] = this.flags;
      json[r'confidence'] = this.confidence;
    if (this.region != null) {
      json[r'region'] = this.region;
    } else {
      json[r'region'] = null;
    }
    return json;
  }

  /// Returns a new [RxDraftMedicine] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RxDraftMedicine? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "RxDraftMedicine[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "RxDraftMedicine[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "RxDraftMedicine[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "RxDraftMedicine[name]" has a null value in JSON.');
        assert(json.containsKey(r'form'), 'Required key "RxDraftMedicine[form]" is missing from JSON.');
        assert(json.containsKey(r'strengthText'), 'Required key "RxDraftMedicine[strengthText]" is missing from JSON.');
        assert(json[r'strengthText'] != null, 'Required key "RxDraftMedicine[strengthText]" has a null value in JSON.');
        assert(json.containsKey(r'doseText'), 'Required key "RxDraftMedicine[doseText]" is missing from JSON.');
        assert(json[r'doseText'] != null, 'Required key "RxDraftMedicine[doseText]" has a null value in JSON.');
        assert(json.containsKey(r'instructionsText'), 'Required key "RxDraftMedicine[instructionsText]" is missing from JSON.');
        assert(json[r'instructionsText'] != null, 'Required key "RxDraftMedicine[instructionsText]" has a null value in JSON.');
        assert(json.containsKey(r'phases'), 'Required key "RxDraftMedicine[phases]" is missing from JSON.');
        assert(json.containsKey(r'flags'), 'Required key "RxDraftMedicine[flags]" is missing from JSON.');
        assert(json[r'flags'] != null, 'Required key "RxDraftMedicine[flags]" has a null value in JSON.');
        assert(json.containsKey(r'confidence'), 'Required key "RxDraftMedicine[confidence]" is missing from JSON.');
        assert(json[r'confidence'] != null, 'Required key "RxDraftMedicine[confidence]" has a null value in JSON.');
        assert(json.containsKey(r'region'), 'Required key "RxDraftMedicine[region]" is missing from JSON.');
        return true;
      }());

      return RxDraftMedicine(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        form: RxForm.fromJson(json[r'form']),
        strengthText: mapValueOfType<String>(json, r'strengthText')!,
        doseText: mapValueOfType<String>(json, r'doseText')!,
        instructionsText: mapValueOfType<String>(json, r'instructionsText')!,
        phases: RxPhase.listFromJson(json[r'phases']),
        flags: RxField.listFromJson(json[r'flags']),
        confidence: RxDraftMedicineConfidence.fromJson(json[r'confidence'])!,
        region: RxDraftMedicineRegion.fromJson(json[r'region']),
      );
    }
    return null;
  }

  static List<RxDraftMedicine> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RxDraftMedicine>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RxDraftMedicine.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RxDraftMedicine> mapFromJson(dynamic json) {
    final map = <String, RxDraftMedicine>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RxDraftMedicine.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RxDraftMedicine-objects as value to a dart map
  static Map<String, List<RxDraftMedicine>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<RxDraftMedicine>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RxDraftMedicine.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'name',
    'form',
    'strengthText',
    'doseText',
    'instructionsText',
    'phases',
    'flags',
    'confidence',
    'region',
  };
}

