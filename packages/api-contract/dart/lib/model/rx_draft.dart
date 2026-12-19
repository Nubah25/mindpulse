//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RxDraft {
  /// Returns a new [RxDraft] instance.
  RxDraft({
    required this.doctorName,
    required this.dateWritten,
    required this.prescribedOn,
    required this.unreadableLines,
    this.medicines = const [],
  });

  String doctorName;

  String dateWritten;

  DateTime? prescribedOn;

  int unreadableLines;

  List<RxDraftMedicine> medicines;

  @override
  bool operator ==(Object other) => identical(this, other) || other is RxDraft &&
    other.doctorName == doctorName &&
    other.dateWritten == dateWritten &&
    other.prescribedOn == prescribedOn &&
    other.unreadableLines == unreadableLines &&
    _deepEquality.equals(other.medicines, medicines);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (doctorName.hashCode) +
    (dateWritten.hashCode) +
    (prescribedOn == null ? 0 : prescribedOn!.hashCode) +
    (unreadableLines.hashCode) +
    (medicines.hashCode);

  @override
  String toString() => 'RxDraft[doctorName=$doctorName, dateWritten=$dateWritten, prescribedOn=$prescribedOn, unreadableLines=$unreadableLines, medicines=$medicines]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'doctorName'] = this.doctorName;
      json[r'dateWritten'] = this.dateWritten;
    if (this.prescribedOn != null) {
      json[r'prescribedOn'] = _dateFormatter.format(this.prescribedOn!);
    } else {
      json[r'prescribedOn'] = null;
    }
      json[r'unreadableLines'] = this.unreadableLines;
      json[r'medicines'] = this.medicines;
    return json;
  }

  /// Returns a new [RxDraft] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RxDraft? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'doctorName'), 'Required key "RxDraft[doctorName]" is missing from JSON.');
        assert(json[r'doctorName'] != null, 'Required key "RxDraft[doctorName]" has a null value in JSON.');
        assert(json.containsKey(r'dateWritten'), 'Required key "RxDraft[dateWritten]" is missing from JSON.');
        assert(json[r'dateWritten'] != null, 'Required key "RxDraft[dateWritten]" has a null value in JSON.');
        assert(json.containsKey(r'prescribedOn'), 'Required key "RxDraft[prescribedOn]" is missing from JSON.');
        assert(json.containsKey(r'unreadableLines'), 'Required key "RxDraft[unreadableLines]" is missing from JSON.');
        assert(json[r'unreadableLines'] != null, 'Required key "RxDraft[unreadableLines]" has a null value in JSON.');
        assert(json.containsKey(r'medicines'), 'Required key "RxDraft[medicines]" is missing from JSON.');
        assert(json[r'medicines'] != null, 'Required key "RxDraft[medicines]" has a null value in JSON.');
        return true;
      }());

      return RxDraft(
        doctorName: mapValueOfType<String>(json, r'doctorName')!,
        dateWritten: mapValueOfType<String>(json, r'dateWritten')!,
        prescribedOn: mapDateTime(json, r'prescribedOn', r''),
        unreadableLines: mapValueOfType<int>(json, r'unreadableLines')!,
        medicines: RxDraftMedicine.listFromJson(json[r'medicines']),
      );
    }
    return null;
  }

  static List<RxDraft> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RxDraft>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RxDraft.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RxDraft> mapFromJson(dynamic json) {
    final map = <String, RxDraft>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RxDraft.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RxDraft-objects as value to a dart map
  static Map<String, List<RxDraft>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<RxDraft>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RxDraft.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'doctorName',
    'dateWritten',
    'prescribedOn',
    'unreadableLines',
    'medicines',
  };
}

