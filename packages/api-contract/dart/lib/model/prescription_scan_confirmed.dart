//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrescriptionScanConfirmed {
  /// Returns a new [PrescriptionScanConfirmed] instance.
  PrescriptionScanConfirmed({
    required this.scan,
    this.medicines = const [],
    required this.today,
  });

  PrescriptionScan scan;

  List<PrescriptionScanConfirmedMedicinesInner> medicines;

  DateTime today;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PrescriptionScanConfirmed &&
    other.scan == scan &&
    _deepEquality.equals(other.medicines, medicines) &&
    other.today == today;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (scan.hashCode) +
    (medicines.hashCode) +
    (today.hashCode);

  @override
  String toString() => 'PrescriptionScanConfirmed[scan=$scan, medicines=$medicines, today=$today]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'scan'] = this.scan;
      json[r'medicines'] = this.medicines;
      json[r'today'] = _dateFormatter.format(this.today);
    return json;
  }

  /// Returns a new [PrescriptionScanConfirmed] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrescriptionScanConfirmed? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'scan'), 'Required key "PrescriptionScanConfirmed[scan]" is missing from JSON.');
        assert(json[r'scan'] != null, 'Required key "PrescriptionScanConfirmed[scan]" has a null value in JSON.');
        assert(json.containsKey(r'medicines'), 'Required key "PrescriptionScanConfirmed[medicines]" is missing from JSON.');
        assert(json[r'medicines'] != null, 'Required key "PrescriptionScanConfirmed[medicines]" has a null value in JSON.');
        assert(json.containsKey(r'today'), 'Required key "PrescriptionScanConfirmed[today]" is missing from JSON.');
        assert(json[r'today'] != null, 'Required key "PrescriptionScanConfirmed[today]" has a null value in JSON.');
        return true;
      }());

      return PrescriptionScanConfirmed(
        scan: PrescriptionScan.fromJson(json[r'scan'])!,
        medicines: PrescriptionScanConfirmedMedicinesInner.listFromJson(json[r'medicines']),
        today: mapDateTime(json, r'today', r'')!,
      );
    }
    return null;
  }

  static List<PrescriptionScanConfirmed> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PrescriptionScanConfirmed>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrescriptionScanConfirmed.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrescriptionScanConfirmed> mapFromJson(dynamic json) {
    final map = <String, PrescriptionScanConfirmed>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrescriptionScanConfirmed.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrescriptionScanConfirmed-objects as value to a dart map
  static Map<String, List<PrescriptionScanConfirmed>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PrescriptionScanConfirmed>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrescriptionScanConfirmed.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'scan',
    'medicines',
    'today',
  };
}

