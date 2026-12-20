//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrescriptionScanConfirmedMedicinesInner {
  /// Returns a new [PrescriptionScanConfirmedMedicinesInner] instance.
  PrescriptionScanConfirmedMedicinesInner({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
  });

  String id;

  String name;

  DateTime? startDate;

  DateTime? endDate;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PrescriptionScanConfirmedMedicinesInner &&
    other.id == id &&
    other.name == name &&
    other.startDate == startDate &&
    other.endDate == endDate;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (startDate == null ? 0 : startDate!.hashCode) +
    (endDate == null ? 0 : endDate!.hashCode);

  @override
  String toString() => 'PrescriptionScanConfirmedMedicinesInner[id=$id, name=$name, startDate=$startDate, endDate=$endDate]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'name'] = this.name;
    if (this.startDate != null) {
      json[r'startDate'] = _dateFormatter.format(this.startDate!);
    } else {
      json[r'startDate'] = null;
    }
    if (this.endDate != null) {
      json[r'endDate'] = _dateFormatter.format(this.endDate!);
    } else {
      json[r'endDate'] = null;
    }
    return json;
  }

  /// Returns a new [PrescriptionScanConfirmedMedicinesInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrescriptionScanConfirmedMedicinesInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "PrescriptionScanConfirmedMedicinesInner[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "PrescriptionScanConfirmedMedicinesInner[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "PrescriptionScanConfirmedMedicinesInner[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "PrescriptionScanConfirmedMedicinesInner[name]" has a null value in JSON.');
        assert(json.containsKey(r'startDate'), 'Required key "PrescriptionScanConfirmedMedicinesInner[startDate]" is missing from JSON.');
        assert(json.containsKey(r'endDate'), 'Required key "PrescriptionScanConfirmedMedicinesInner[endDate]" is missing from JSON.');
        return true;
      }());

      return PrescriptionScanConfirmedMedicinesInner(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        startDate: mapDateTime(json, r'startDate', r''),
        endDate: mapDateTime(json, r'endDate', r''),
      );
    }
    return null;
  }

  static List<PrescriptionScanConfirmedMedicinesInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PrescriptionScanConfirmedMedicinesInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrescriptionScanConfirmedMedicinesInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrescriptionScanConfirmedMedicinesInner> mapFromJson(dynamic json) {
    final map = <String, PrescriptionScanConfirmedMedicinesInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrescriptionScanConfirmedMedicinesInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrescriptionScanConfirmedMedicinesInner-objects as value to a dart map
  static Map<String, List<PrescriptionScanConfirmedMedicinesInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PrescriptionScanConfirmedMedicinesInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrescriptionScanConfirmedMedicinesInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'name',
    'startDate',
    'endDate',
  };
}

