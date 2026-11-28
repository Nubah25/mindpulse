//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OnboardingRequestPersonalizeEmergencyContact {
  /// Returns a new [OnboardingRequestPersonalizeEmergencyContact] instance.
  OnboardingRequestPersonalizeEmergencyContact({
    required this.name,
    required this.phone,
    this.relation,
  });

  String name;

  String phone;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? relation;

  @override
  bool operator ==(Object other) => identical(this, other) || other is OnboardingRequestPersonalizeEmergencyContact &&
    other.name == name &&
    other.phone == phone &&
    other.relation == relation;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (name.hashCode) +
    (phone.hashCode) +
    (relation == null ? 0 : relation!.hashCode);

  @override
  String toString() => 'OnboardingRequestPersonalizeEmergencyContact[name=$name, phone=$phone, relation=$relation]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'name'] = this.name;
      json[r'phone'] = this.phone;
    if (this.relation != null) {
      json[r'relation'] = this.relation;
    } else {
      json[r'relation'] = null;
    }
    return json;
  }

  /// Returns a new [OnboardingRequestPersonalizeEmergencyContact] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OnboardingRequestPersonalizeEmergencyContact? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'name'), 'Required key "OnboardingRequestPersonalizeEmergencyContact[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "OnboardingRequestPersonalizeEmergencyContact[name]" has a null value in JSON.');
        assert(json.containsKey(r'phone'), 'Required key "OnboardingRequestPersonalizeEmergencyContact[phone]" is missing from JSON.');
        assert(json[r'phone'] != null, 'Required key "OnboardingRequestPersonalizeEmergencyContact[phone]" has a null value in JSON.');
        return true;
      }());

      return OnboardingRequestPersonalizeEmergencyContact(
        name: mapValueOfType<String>(json, r'name')!,
        phone: mapValueOfType<String>(json, r'phone')!,
        relation: mapValueOfType<String>(json, r'relation'),
      );
    }
    return null;
  }

  static List<OnboardingRequestPersonalizeEmergencyContact> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <OnboardingRequestPersonalizeEmergencyContact>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OnboardingRequestPersonalizeEmergencyContact.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OnboardingRequestPersonalizeEmergencyContact> mapFromJson(dynamic json) {
    final map = <String, OnboardingRequestPersonalizeEmergencyContact>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OnboardingRequestPersonalizeEmergencyContact.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OnboardingRequestPersonalizeEmergencyContact-objects as value to a dart map
  static Map<String, List<OnboardingRequestPersonalizeEmergencyContact>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<OnboardingRequestPersonalizeEmergencyContact>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OnboardingRequestPersonalizeEmergencyContact.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
    'phone',
  };
}

