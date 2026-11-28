//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Me {
  /// Returns a new [Me] instance.
  Me({
    required this.id,
    required this.email,
    required this.role,
    this.profile,
    this.allergies = const [],
    this.currentMedicines = const [],
    this.emergencyContacts = const [],
    required this.onboarded,
  });

  String id;

  String email;

  String role;

  /// Absent/null for staff accounts.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  PatientProfile? profile;

  List<MeAllergiesInner> allergies;

  List<MeCurrentMedicinesInner> currentMedicines;

  List<MeEmergencyContactsInner> emergencyContacts;

  bool onboarded;

  @override
  bool operator ==(Object other) => identical(this, other) || other is Me &&
    other.id == id &&
    other.email == email &&
    other.role == role &&
    other.profile == profile &&
    _deepEquality.equals(other.allergies, allergies) &&
    _deepEquality.equals(other.currentMedicines, currentMedicines) &&
    _deepEquality.equals(other.emergencyContacts, emergencyContacts) &&
    other.onboarded == onboarded;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (email.hashCode) +
    (role.hashCode) +
    (profile == null ? 0 : profile!.hashCode) +
    (allergies.hashCode) +
    (currentMedicines.hashCode) +
    (emergencyContacts.hashCode) +
    (onboarded.hashCode);

  @override
  String toString() => 'Me[id=$id, email=$email, role=$role, profile=$profile, allergies=$allergies, currentMedicines=$currentMedicines, emergencyContacts=$emergencyContacts, onboarded=$onboarded]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'email'] = this.email;
      json[r'role'] = this.role;
    if (this.profile != null) {
      json[r'profile'] = this.profile;
    } else {
      json[r'profile'] = null;
    }
      json[r'allergies'] = this.allergies;
      json[r'currentMedicines'] = this.currentMedicines;
      json[r'emergencyContacts'] = this.emergencyContacts;
      json[r'onboarded'] = this.onboarded;
    return json;
  }

  /// Returns a new [Me] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Me? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "Me[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "Me[id]" has a null value in JSON.');
        assert(json.containsKey(r'email'), 'Required key "Me[email]" is missing from JSON.');
        assert(json[r'email'] != null, 'Required key "Me[email]" has a null value in JSON.');
        assert(json.containsKey(r'role'), 'Required key "Me[role]" is missing from JSON.');
        assert(json[r'role'] != null, 'Required key "Me[role]" has a null value in JSON.');
        assert(json.containsKey(r'allergies'), 'Required key "Me[allergies]" is missing from JSON.');
        assert(json[r'allergies'] != null, 'Required key "Me[allergies]" has a null value in JSON.');
        assert(json.containsKey(r'currentMedicines'), 'Required key "Me[currentMedicines]" is missing from JSON.');
        assert(json[r'currentMedicines'] != null, 'Required key "Me[currentMedicines]" has a null value in JSON.');
        assert(json.containsKey(r'emergencyContacts'), 'Required key "Me[emergencyContacts]" is missing from JSON.');
        assert(json[r'emergencyContacts'] != null, 'Required key "Me[emergencyContacts]" has a null value in JSON.');
        assert(json.containsKey(r'onboarded'), 'Required key "Me[onboarded]" is missing from JSON.');
        assert(json[r'onboarded'] != null, 'Required key "Me[onboarded]" has a null value in JSON.');
        return true;
      }());

      return Me(
        id: mapValueOfType<String>(json, r'id')!,
        email: mapValueOfType<String>(json, r'email')!,
        role: mapValueOfType<String>(json, r'role')!,
        profile: PatientProfile.fromJson(json[r'profile']),
        allergies: MeAllergiesInner.listFromJson(json[r'allergies']),
        currentMedicines: MeCurrentMedicinesInner.listFromJson(json[r'currentMedicines']),
        emergencyContacts: MeEmergencyContactsInner.listFromJson(json[r'emergencyContacts']),
        onboarded: mapValueOfType<bool>(json, r'onboarded')!,
      );
    }
    return null;
  }

  static List<Me> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <Me>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Me.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Me> mapFromJson(dynamic json) {
    final map = <String, Me>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Me.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Me-objects as value to a dart map
  static Map<String, List<Me>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<Me>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Me.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'email',
    'role',
    'allergies',
    'currentMedicines',
    'emergencyContacts',
    'onboarded',
  };
}

