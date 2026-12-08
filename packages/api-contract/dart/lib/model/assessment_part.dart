//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AssessmentPart {
  /// Returns a new [AssessmentPart] instance.
  AssessmentPart({
    required this.setId,
    this.answers = const [],
  });

  String setId;

  List<OnboardingRequestBaselineAnswersInner> answers;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AssessmentPart &&
    other.setId == setId &&
    _deepEquality.equals(other.answers, answers);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (setId.hashCode) +
    (answers.hashCode);

  @override
  String toString() => 'AssessmentPart[setId=$setId, answers=$answers]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'setId'] = this.setId;
      json[r'answers'] = this.answers;
    return json;
  }

  /// Returns a new [AssessmentPart] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AssessmentPart? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'setId'), 'Required key "AssessmentPart[setId]" is missing from JSON.');
        assert(json[r'setId'] != null, 'Required key "AssessmentPart[setId]" has a null value in JSON.');
        assert(json.containsKey(r'answers'), 'Required key "AssessmentPart[answers]" is missing from JSON.');
        assert(json[r'answers'] != null, 'Required key "AssessmentPart[answers]" has a null value in JSON.');
        return true;
      }());

      return AssessmentPart(
        setId: mapValueOfType<String>(json, r'setId')!,
        answers: OnboardingRequestBaselineAnswersInner.listFromJson(json[r'answers']),
      );
    }
    return null;
  }

  static List<AssessmentPart> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AssessmentPart>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AssessmentPart.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AssessmentPart> mapFromJson(dynamic json) {
    final map = <String, AssessmentPart>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AssessmentPart.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AssessmentPart-objects as value to a dart map
  static Map<String, List<AssessmentPart>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AssessmentPart>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AssessmentPart.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'setId',
    'answers',
  };
}

