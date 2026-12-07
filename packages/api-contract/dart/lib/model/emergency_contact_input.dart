//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class EmergencyContactInput {
  /// Returns a new [EmergencyContactInput] instance.
  EmergencyContactInput({
    required this.name,
    required this.relation,
    required this.phone,
  });

  String name;

  String relation;

  String phone;

  @override
  bool operator ==(Object other) => identical(this, other) || other is EmergencyContactInput &&
    other.name == name &&
    other.relation == relation &&
    other.phone == phone;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (name.hashCode) +
    (relation.hashCode) +
    (phone.hashCode);

  @override
  String toString() => 'EmergencyContactInput[name=$name, relation=$relation, phone=$phone]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'name'] = this.name;
      json[r'relation'] = this.relation;
      json[r'phone'] = this.phone;
    return json;
  }

  /// Returns a new [EmergencyContactInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static EmergencyContactInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'name'), 'Required key "EmergencyContactInput[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "EmergencyContactInput[name]" has a null value in JSON.');
        assert(json.containsKey(r'relation'), 'Required key "EmergencyContactInput[relation]" is missing from JSON.');
        assert(json[r'relation'] != null, 'Required key "EmergencyContactInput[relation]" has a null value in JSON.');
        assert(json.containsKey(r'phone'), 'Required key "EmergencyContactInput[phone]" is missing from JSON.');
        assert(json[r'phone'] != null, 'Required key "EmergencyContactInput[phone]" has a null value in JSON.');
        return true;
      }());

      return EmergencyContactInput(
        name: mapValueOfType<String>(json, r'name')!,
        relation: mapValueOfType<String>(json, r'relation')!,
        phone: mapValueOfType<String>(json, r'phone')!,
      );
    }
    return null;
  }

  static List<EmergencyContactInput> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <EmergencyContactInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = EmergencyContactInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, EmergencyContactInput> mapFromJson(dynamic json) {
    final map = <String, EmergencyContactInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = EmergencyContactInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of EmergencyContactInput-objects as value to a dart map
  static Map<String, List<EmergencyContactInput>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<EmergencyContactInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = EmergencyContactInput.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
    'relation',
    'phone',
  };
}

