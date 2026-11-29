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

  @override
  bool operator ==(Object other) => identical(this, other) || other is PrescriptionInput &&
    other.name == name &&
    other.doseText == doseText &&
    _deepEquality.equals(other.times, times) &&
    other.note == note &&
    other.prescribedByNote == prescribedByNote;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (name.hashCode) +
    (doseText == null ? 0 : doseText!.hashCode) +
    (times.hashCode) +
    (note == null ? 0 : note!.hashCode) +
    (prescribedByNote == null ? 0 : prescribedByNote!.hashCode);

  @override
  String toString() => 'PrescriptionInput[name=$name, doseText=$doseText, times=$times, note=$note, prescribedByNote=$prescribedByNote]';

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
        assert(json.containsKey(r'times'), 'Required key "PrescriptionInput[times]" is missing from JSON.');
        assert(json[r'times'] != null, 'Required key "PrescriptionInput[times]" has a null value in JSON.');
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
    'times',
  };
}

