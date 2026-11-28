//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class EmergencySupportHelplinesInner {
  /// Returns a new [EmergencySupportHelplinesInner] instance.
  EmergencySupportHelplinesInner({
    required this.id,
    required this.name,
    required this.phone,
    required this.hours,
    required this.verified,
  });

  String id;

  String name;

  String phone;

  String hours;

  bool verified;

  @override
  bool operator ==(Object other) => identical(this, other) || other is EmergencySupportHelplinesInner &&
    other.id == id &&
    other.name == name &&
    other.phone == phone &&
    other.hours == hours &&
    other.verified == verified;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (phone.hashCode) +
    (hours.hashCode) +
    (verified.hashCode);

  @override
  String toString() => 'EmergencySupportHelplinesInner[id=$id, name=$name, phone=$phone, hours=$hours, verified=$verified]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'name'] = this.name;
      json[r'phone'] = this.phone;
      json[r'hours'] = this.hours;
      json[r'verified'] = this.verified;
    return json;
  }

  /// Returns a new [EmergencySupportHelplinesInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static EmergencySupportHelplinesInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "EmergencySupportHelplinesInner[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "EmergencySupportHelplinesInner[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "EmergencySupportHelplinesInner[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "EmergencySupportHelplinesInner[name]" has a null value in JSON.');
        assert(json.containsKey(r'phone'), 'Required key "EmergencySupportHelplinesInner[phone]" is missing from JSON.');
        assert(json[r'phone'] != null, 'Required key "EmergencySupportHelplinesInner[phone]" has a null value in JSON.');
        assert(json.containsKey(r'hours'), 'Required key "EmergencySupportHelplinesInner[hours]" is missing from JSON.');
        assert(json[r'hours'] != null, 'Required key "EmergencySupportHelplinesInner[hours]" has a null value in JSON.');
        assert(json.containsKey(r'verified'), 'Required key "EmergencySupportHelplinesInner[verified]" is missing from JSON.');
        assert(json[r'verified'] != null, 'Required key "EmergencySupportHelplinesInner[verified]" has a null value in JSON.');
        return true;
      }());

      return EmergencySupportHelplinesInner(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        phone: mapValueOfType<String>(json, r'phone')!,
        hours: mapValueOfType<String>(json, r'hours')!,
        verified: mapValueOfType<bool>(json, r'verified')!,
      );
    }
    return null;
  }

  static List<EmergencySupportHelplinesInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <EmergencySupportHelplinesInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = EmergencySupportHelplinesInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, EmergencySupportHelplinesInner> mapFromJson(dynamic json) {
    final map = <String, EmergencySupportHelplinesInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = EmergencySupportHelplinesInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of EmergencySupportHelplinesInner-objects as value to a dart map
  static Map<String, List<EmergencySupportHelplinesInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<EmergencySupportHelplinesInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = EmergencySupportHelplinesInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'name',
    'phone',
    'hours',
    'verified',
  };
}

