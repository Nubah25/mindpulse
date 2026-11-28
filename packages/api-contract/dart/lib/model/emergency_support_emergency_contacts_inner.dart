//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class EmergencySupportEmergencyContactsInner {
  /// Returns a new [EmergencySupportEmergencyContactsInner] instance.
  EmergencySupportEmergencyContactsInner({
    required this.id,
    required this.name,
    required this.phone,
    this.relation,
  });

  String id;

  String name;

  String phone;

  String? relation;

  @override
  bool operator ==(Object other) => identical(this, other) || other is EmergencySupportEmergencyContactsInner &&
    other.id == id &&
    other.name == name &&
    other.phone == phone &&
    other.relation == relation;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (phone.hashCode) +
    (relation == null ? 0 : relation!.hashCode);

  @override
  String toString() => 'EmergencySupportEmergencyContactsInner[id=$id, name=$name, phone=$phone, relation=$relation]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'name'] = this.name;
      json[r'phone'] = this.phone;
    if (this.relation != null) {
      json[r'relation'] = this.relation;
    } else {
      json[r'relation'] = null;
    }
    return json;
  }

  /// Returns a new [EmergencySupportEmergencyContactsInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static EmergencySupportEmergencyContactsInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "EmergencySupportEmergencyContactsInner[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "EmergencySupportEmergencyContactsInner[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "EmergencySupportEmergencyContactsInner[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "EmergencySupportEmergencyContactsInner[name]" has a null value in JSON.');
        assert(json.containsKey(r'phone'), 'Required key "EmergencySupportEmergencyContactsInner[phone]" is missing from JSON.');
        assert(json[r'phone'] != null, 'Required key "EmergencySupportEmergencyContactsInner[phone]" has a null value in JSON.');
        return true;
      }());

      return EmergencySupportEmergencyContactsInner(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        phone: mapValueOfType<String>(json, r'phone')!,
        relation: mapValueOfType<String>(json, r'relation'),
      );
    }
    return null;
  }

  static List<EmergencySupportEmergencyContactsInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <EmergencySupportEmergencyContactsInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = EmergencySupportEmergencyContactsInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, EmergencySupportEmergencyContactsInner> mapFromJson(dynamic json) {
    final map = <String, EmergencySupportEmergencyContactsInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = EmergencySupportEmergencyContactsInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of EmergencySupportEmergencyContactsInner-objects as value to a dart map
  static Map<String, List<EmergencySupportEmergencyContactsInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<EmergencySupportEmergencyContactsInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = EmergencySupportEmergencyContactsInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'name',
    'phone',
  };
}

