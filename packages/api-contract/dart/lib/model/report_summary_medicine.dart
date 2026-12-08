//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReportSummaryMedicine {
  /// Returns a new [ReportSummaryMedicine] instance.
  ReportSummaryMedicine({
    required this.daysWithDoses,
    required this.daysAllTaken,
  });

  int daysWithDoses;

  int daysAllTaken;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ReportSummaryMedicine &&
    other.daysWithDoses == daysWithDoses &&
    other.daysAllTaken == daysAllTaken;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (daysWithDoses.hashCode) +
    (daysAllTaken.hashCode);

  @override
  String toString() => 'ReportSummaryMedicine[daysWithDoses=$daysWithDoses, daysAllTaken=$daysAllTaken]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'daysWithDoses'] = this.daysWithDoses;
      json[r'daysAllTaken'] = this.daysAllTaken;
    return json;
  }

  /// Returns a new [ReportSummaryMedicine] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReportSummaryMedicine? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'daysWithDoses'), 'Required key "ReportSummaryMedicine[daysWithDoses]" is missing from JSON.');
        assert(json[r'daysWithDoses'] != null, 'Required key "ReportSummaryMedicine[daysWithDoses]" has a null value in JSON.');
        assert(json.containsKey(r'daysAllTaken'), 'Required key "ReportSummaryMedicine[daysAllTaken]" is missing from JSON.');
        assert(json[r'daysAllTaken'] != null, 'Required key "ReportSummaryMedicine[daysAllTaken]" has a null value in JSON.');
        return true;
      }());

      return ReportSummaryMedicine(
        daysWithDoses: mapValueOfType<int>(json, r'daysWithDoses')!,
        daysAllTaken: mapValueOfType<int>(json, r'daysAllTaken')!,
      );
    }
    return null;
  }

  static List<ReportSummaryMedicine> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReportSummaryMedicine>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReportSummaryMedicine.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReportSummaryMedicine> mapFromJson(dynamic json) {
    final map = <String, ReportSummaryMedicine>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReportSummaryMedicine.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReportSummaryMedicine-objects as value to a dart map
  static Map<String, List<ReportSummaryMedicine>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ReportSummaryMedicine>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReportSummaryMedicine.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'daysWithDoses',
    'daysAllTaken',
  };
}

