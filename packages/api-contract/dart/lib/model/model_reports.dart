//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ModelReports {
  /// Returns a new [ModelReports] instance.
  ModelReports({
    required this.active,
    this.rules,
    this.usage = const [],
    this.reports = const [],
  });

  /// The ML model version in use, or the rules version when the model is off
  String active;

  /// The transparent rules version (rules-v2 since the daily check-in was removed)
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? rules;

  List<ModelReportsUsageInner> usage;

  List<ModelReport> reports;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ModelReports &&
    other.active == active &&
    other.rules == rules &&
    _deepEquality.equals(other.usage, usage) &&
    _deepEquality.equals(other.reports, reports);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (active.hashCode) +
    (rules == null ? 0 : rules!.hashCode) +
    (usage.hashCode) +
    (reports.hashCode);

  @override
  String toString() => 'ModelReports[active=$active, rules=$rules, usage=$usage, reports=$reports]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'active'] = this.active;
    if (this.rules != null) {
      json[r'rules'] = this.rules;
    } else {
      json[r'rules'] = null;
    }
      json[r'usage'] = this.usage;
      json[r'reports'] = this.reports;
    return json;
  }

  /// Returns a new [ModelReports] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ModelReports? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'active'), 'Required key "ModelReports[active]" is missing from JSON.');
        assert(json[r'active'] != null, 'Required key "ModelReports[active]" has a null value in JSON.');
        assert(json.containsKey(r'usage'), 'Required key "ModelReports[usage]" is missing from JSON.');
        assert(json[r'usage'] != null, 'Required key "ModelReports[usage]" has a null value in JSON.');
        assert(json.containsKey(r'reports'), 'Required key "ModelReports[reports]" is missing from JSON.');
        assert(json[r'reports'] != null, 'Required key "ModelReports[reports]" has a null value in JSON.');
        return true;
      }());

      return ModelReports(
        active: mapValueOfType<String>(json, r'active')!,
        rules: mapValueOfType<String>(json, r'rules'),
        usage: ModelReportsUsageInner.listFromJson(json[r'usage']),
        reports: ModelReport.listFromJson(json[r'reports']),
      );
    }
    return null;
  }

  static List<ModelReports> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ModelReports>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ModelReports.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ModelReports> mapFromJson(dynamic json) {
    final map = <String, ModelReports>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ModelReports.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ModelReports-objects as value to a dart map
  static Map<String, List<ModelReports>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ModelReports>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ModelReports.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'active',
    'usage',
    'reports',
  };
}

