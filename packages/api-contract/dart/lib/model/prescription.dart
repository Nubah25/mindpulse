//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Prescription {
  /// Returns a new [Prescription] instance.
  Prescription({
    required this.id,
    required this.name,
    required this.doseText,
    this.times = const [],
    this.note,
    this.prescribedByNote,
    required this.active,
    required this.createdAt,
  });

  String id;

  String name;

  String doseText;

  List<String> times;

  String? note;

  String? prescribedByNote;

  bool active;

  DateTime createdAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is Prescription &&
    other.id == id &&
    other.name == name &&
    other.doseText == doseText &&
    _deepEquality.equals(other.times, times) &&
    other.note == note &&
    other.prescribedByNote == prescribedByNote &&
    other.active == active &&
    other.createdAt == createdAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (doseText.hashCode) +
    (times.hashCode) +
    (note == null ? 0 : note!.hashCode) +
    (prescribedByNote == null ? 0 : prescribedByNote!.hashCode) +
    (active.hashCode) +
    (createdAt.hashCode);

  @override
  String toString() => 'Prescription[id=$id, name=$name, doseText=$doseText, times=$times, note=$note, prescribedByNote=$prescribedByNote, active=$active, createdAt=$createdAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'name'] = this.name;
      json[r'doseText'] = this.doseText;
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
      json[r'active'] = this.active;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [Prescription] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Prescription? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "Prescription[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "Prescription[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "Prescription[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "Prescription[name]" has a null value in JSON.');
        assert(json.containsKey(r'doseText'), 'Required key "Prescription[doseText]" is missing from JSON.');
        assert(json[r'doseText'] != null, 'Required key "Prescription[doseText]" has a null value in JSON.');
        assert(json.containsKey(r'times'), 'Required key "Prescription[times]" is missing from JSON.');
        assert(json[r'times'] != null, 'Required key "Prescription[times]" has a null value in JSON.');
        assert(json.containsKey(r'active'), 'Required key "Prescription[active]" is missing from JSON.');
        assert(json[r'active'] != null, 'Required key "Prescription[active]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "Prescription[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "Prescription[createdAt]" has a null value in JSON.');
        return true;
      }());

      return Prescription(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        doseText: mapValueOfType<String>(json, r'doseText')!,
        times: json[r'times'] is Iterable
            ? (json[r'times'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        note: mapValueOfType<String>(json, r'note'),
        prescribedByNote: mapValueOfType<String>(json, r'prescribedByNote'),
        active: mapValueOfType<bool>(json, r'active')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
      );
    }
    return null;
  }

  static List<Prescription> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <Prescription>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Prescription.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Prescription> mapFromJson(dynamic json) {
    final map = <String, Prescription>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Prescription.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Prescription-objects as value to a dart map
  static Map<String, List<Prescription>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<Prescription>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Prescription.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'name',
    'doseText',
    'times',
    'active',
    'createdAt',
  };
}

