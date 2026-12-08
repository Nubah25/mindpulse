//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AssessmentResult {
  /// Returns a new [AssessmentResult] instance.
  AssessmentResult({
    required this.assessment,
    required this.supportEvent,
  });

  AssessmentSummary assessment;

  SupportEvent? supportEvent;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AssessmentResult &&
    other.assessment == assessment &&
    other.supportEvent == supportEvent;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (assessment.hashCode) +
    (supportEvent == null ? 0 : supportEvent!.hashCode);

  @override
  String toString() => 'AssessmentResult[assessment=$assessment, supportEvent=$supportEvent]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'assessment'] = this.assessment;
    if (this.supportEvent != null) {
      json[r'supportEvent'] = this.supportEvent;
    } else {
      json[r'supportEvent'] = null;
    }
    return json;
  }

  /// Returns a new [AssessmentResult] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AssessmentResult? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'assessment'), 'Required key "AssessmentResult[assessment]" is missing from JSON.');
        assert(json[r'assessment'] != null, 'Required key "AssessmentResult[assessment]" has a null value in JSON.');
        assert(json.containsKey(r'supportEvent'), 'Required key "AssessmentResult[supportEvent]" is missing from JSON.');
        return true;
      }());

      return AssessmentResult(
        assessment: AssessmentSummary.fromJson(json[r'assessment'])!,
        supportEvent: SupportEvent.fromJson(json[r'supportEvent']),
      );
    }
    return null;
  }

  static List<AssessmentResult> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AssessmentResult>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AssessmentResult.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AssessmentResult> mapFromJson(dynamic json) {
    final map = <String, AssessmentResult>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AssessmentResult.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AssessmentResult-objects as value to a dart map
  static Map<String, List<AssessmentResult>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AssessmentResult>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AssessmentResult.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'assessment',
    'supportEvent',
  };
}

