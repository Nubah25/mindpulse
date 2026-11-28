//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class EmergencySupport {
  /// Returns a new [EmergencySupport] instance.
  EmergencySupport({
    required this.disclaimer,
    this.helplines = const [],
    this.emergencyContacts = const [],
    this.emergencyNumber,
    required this.openSafeBox,
    this.pendingEvents = const [],
  });

  String disclaimer;

  List<EmergencySupportHelplinesInner> helplines;

  List<EmergencySupportEmergencyContactsInner> emergencyContacts;

  String? emergencyNumber;

  bool openSafeBox;

  List<SupportEvent> pendingEvents;

  @override
  bool operator ==(Object other) => identical(this, other) || other is EmergencySupport &&
    other.disclaimer == disclaimer &&
    _deepEquality.equals(other.helplines, helplines) &&
    _deepEquality.equals(other.emergencyContacts, emergencyContacts) &&
    other.emergencyNumber == emergencyNumber &&
    other.openSafeBox == openSafeBox &&
    _deepEquality.equals(other.pendingEvents, pendingEvents);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (disclaimer.hashCode) +
    (helplines.hashCode) +
    (emergencyContacts.hashCode) +
    (emergencyNumber == null ? 0 : emergencyNumber!.hashCode) +
    (openSafeBox.hashCode) +
    (pendingEvents.hashCode);

  @override
  String toString() => 'EmergencySupport[disclaimer=$disclaimer, helplines=$helplines, emergencyContacts=$emergencyContacts, emergencyNumber=$emergencyNumber, openSafeBox=$openSafeBox, pendingEvents=$pendingEvents]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'disclaimer'] = this.disclaimer;
      json[r'helplines'] = this.helplines;
      json[r'emergencyContacts'] = this.emergencyContacts;
    if (this.emergencyNumber != null) {
      json[r'emergencyNumber'] = this.emergencyNumber;
    } else {
      json[r'emergencyNumber'] = null;
    }
      json[r'openSafeBox'] = this.openSafeBox;
      json[r'pendingEvents'] = this.pendingEvents;
    return json;
  }

  /// Returns a new [EmergencySupport] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static EmergencySupport? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'disclaimer'), 'Required key "EmergencySupport[disclaimer]" is missing from JSON.');
        assert(json[r'disclaimer'] != null, 'Required key "EmergencySupport[disclaimer]" has a null value in JSON.');
        assert(json.containsKey(r'helplines'), 'Required key "EmergencySupport[helplines]" is missing from JSON.');
        assert(json[r'helplines'] != null, 'Required key "EmergencySupport[helplines]" has a null value in JSON.');
        assert(json.containsKey(r'emergencyContacts'), 'Required key "EmergencySupport[emergencyContacts]" is missing from JSON.');
        assert(json[r'emergencyContacts'] != null, 'Required key "EmergencySupport[emergencyContacts]" has a null value in JSON.');
        assert(json.containsKey(r'openSafeBox'), 'Required key "EmergencySupport[openSafeBox]" is missing from JSON.');
        assert(json[r'openSafeBox'] != null, 'Required key "EmergencySupport[openSafeBox]" has a null value in JSON.');
        assert(json.containsKey(r'pendingEvents'), 'Required key "EmergencySupport[pendingEvents]" is missing from JSON.');
        assert(json[r'pendingEvents'] != null, 'Required key "EmergencySupport[pendingEvents]" has a null value in JSON.');
        return true;
      }());

      return EmergencySupport(
        disclaimer: mapValueOfType<String>(json, r'disclaimer')!,
        helplines: EmergencySupportHelplinesInner.listFromJson(json[r'helplines']),
        emergencyContacts: EmergencySupportEmergencyContactsInner.listFromJson(json[r'emergencyContacts']),
        emergencyNumber: mapValueOfType<String>(json, r'emergencyNumber'),
        openSafeBox: mapValueOfType<bool>(json, r'openSafeBox')!,
        pendingEvents: SupportEvent.listFromJson(json[r'pendingEvents']),
      );
    }
    return null;
  }

  static List<EmergencySupport> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <EmergencySupport>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = EmergencySupport.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, EmergencySupport> mapFromJson(dynamic json) {
    final map = <String, EmergencySupport>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = EmergencySupport.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of EmergencySupport-objects as value to a dart map
  static Map<String, List<EmergencySupport>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<EmergencySupport>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = EmergencySupport.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'disclaimer',
    'helplines',
    'emergencyContacts',
    'openSafeBox',
    'pendingEvents',
  };
}

