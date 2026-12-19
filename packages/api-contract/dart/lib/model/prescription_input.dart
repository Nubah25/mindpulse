//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrescriptionInput {
  /// Returns a new [PrescriptionInput] instance.
  PrescriptionInput({
    required this.name,
    this.doseText,
    this.times = const [],
    this.note,
    this.prescribedByNote,
    this.form,
    this.strengthText,
    this.instructionsText,
    this.phases = const [],
    this.startDate,
  });

  String name;

  /// Free text from the person; never computed.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? doseText;

  List<String> times;

  String? note;

  String? prescribedByNote;

  RxForm? form;

  String? strengthText;

  String? instructionsText;

  /// The schedule; when given, times are ignored.
  List<RxPhase> phases;

  DateTime? startDate;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PrescriptionInput &&
    other.name == name &&
    other.doseText == doseText &&
    _deepEquality.equals(other.times, times) &&
    other.note == note &&
    other.prescribedByNote == prescribedByNote &&
    other.form == form &&
    other.strengthText == strengthText &&
    other.instructionsText == instructionsText &&
    _deepEquality.equals(other.phases, phases) &&
    other.startDate == startDate;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (name.hashCode) +
    (doseText == null ? 0 : doseText!.hashCode) +
    (times.hashCode) +
    (note == null ? 0 : note!.hashCode) +
    (prescribedByNote == null ? 0 : prescribedByNote!.hashCode) +
    (form == null ? 0 : form!.hashCode) +
    (strengthText == null ? 0 : strengthText!.hashCode) +
    (instructionsText == null ? 0 : instructionsText!.hashCode) +
    (phases.hashCode) +
    (startDate == null ? 0 : startDate!.hashCode);

  @override
  String toString() => 'PrescriptionInput[name=$name, doseText=$doseText, times=$times, note=$note, prescribedByNote=$prescribedByNote, form=$form, strengthText=$strengthText, instructionsText=$instructionsText, phases=$phases, startDate=$startDate]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'name'] = this.name;
    if (this.doseText != null) {
      json[r'doseText'] = this.doseText;
    } else {
      json[r'doseText'] = null;
    }
      json[r'times'] = this.times;
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    if (this.prescribedByNote != null) {
      json[r'prescribedByNote'] = this.prescribedByNote;
    } else {
      json[r'prescribedByNote'] = null;
    }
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
      json[r'phases'] = this.phases;
    if (this.startDate != null) {
      json[r'startDate'] = _dateFormatter.format(this.startDate!);
    } else {
      json[r'startDate'] = null;
    }
    return json;
  }

  /// Returns a new [PrescriptionInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrescriptionInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'name'), 'Required key "PrescriptionInput[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "PrescriptionInput[name]" has a null value in JSON.');
        return true;
      }());

      return PrescriptionInput(
        name: mapValueOfType<String>(json, r'name')!,
        doseText: mapValueOfType<String>(json, r'doseText'),
        times: json[r'times'] is Iterable
            ? (json[r'times'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        note: mapValueOfType<String>(json, r'note'),
        prescribedByNote: mapValueOfType<String>(json, r'prescribedByNote'),
        form: RxForm.fromJson(json[r'form']),
        strengthText: mapValueOfType<String>(json, r'strengthText'),
        instructionsText: mapValueOfType<String>(json, r'instructionsText'),
        phases: RxPhase.listFromJson(json[r'phases']),
        startDate: mapDateTime(json, r'startDate', r''),
      );
    }
    return null;
  }

  static List<PrescriptionInput> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PrescriptionInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrescriptionInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrescriptionInput> mapFromJson(dynamic json) {
    final map = <String, PrescriptionInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrescriptionInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrescriptionInput-objects as value to a dart map
  static Map<String, List<PrescriptionInput>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PrescriptionInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrescriptionInput.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
  };
}

