//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrescriptionScanConfirm {
  /// Returns a new [PrescriptionScanConfirm] instance.
  PrescriptionScanConfirm({
    this.medicines = const [],
    required this.startDate,
    this.doctorName,
    this.prescribedOn,
  });

  List<RxConfirmedMedicine> medicines;

  DateTime startDate;

  String? doctorName;

  DateTime? prescribedOn;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PrescriptionScanConfirm &&
    _deepEquality.equals(other.medicines, medicines) &&
    other.startDate == startDate &&
    other.doctorName == doctorName &&
    other.prescribedOn == prescribedOn;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (medicines.hashCode) +
    (startDate.hashCode) +
    (doctorName == null ? 0 : doctorName!.hashCode) +
    (prescribedOn == null ? 0 : prescribedOn!.hashCode);

  @override
  String toString() => 'PrescriptionScanConfirm[medicines=$medicines, startDate=$startDate, doctorName=$doctorName, prescribedOn=$prescribedOn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'medicines'] = this.medicines;
      json[r'startDate'] = _dateFormatter.format(this.startDate);
    if (this.doctorName != null) {
      json[r'doctorName'] = this.doctorName;
    } else {
      json[r'doctorName'] = null;
    }
    if (this.prescribedOn != null) {
      json[r'prescribedOn'] = _dateFormatter.format(this.prescribedOn!);
    } else {
      json[r'prescribedOn'] = null;
    }
    return json;
  }

  /// Returns a new [PrescriptionScanConfirm] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrescriptionScanConfirm? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'medicines'), 'Required key "PrescriptionScanConfirm[medicines]" is missing from JSON.');
        assert(json[r'medicines'] != null, 'Required key "PrescriptionScanConfirm[medicines]" has a null value in JSON.');
        assert(json.containsKey(r'startDate'), 'Required key "PrescriptionScanConfirm[startDate]" is missing from JSON.');
        assert(json[r'startDate'] != null, 'Required key "PrescriptionScanConfirm[startDate]" has a null value in JSON.');
        return true;
      }());

      return PrescriptionScanConfirm(
        medicines: RxConfirmedMedicine.listFromJson(json[r'medicines']),
        startDate: mapDateTime(json, r'startDate', r'')!,
        doctorName: mapValueOfType<String>(json, r'doctorName'),
        prescribedOn: mapDateTime(json, r'prescribedOn', r''),
      );
    }
    return null;
  }

  static List<PrescriptionScanConfirm> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PrescriptionScanConfirm>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrescriptionScanConfirm.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrescriptionScanConfirm> mapFromJson(dynamic json) {
    final map = <String, PrescriptionScanConfirm>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrescriptionScanConfirm.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrescriptionScanConfirm-objects as value to a dart map
  static Map<String, List<PrescriptionScanConfirm>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PrescriptionScanConfirm>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrescriptionScanConfirm.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'medicines',
    'startDate',
  };
}

