//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AssessmentsDue {
  /// Returns a new [AssessmentsDue] instance.
  AssessmentsDue({
    required this.due,
    required this.nextDueAt,
    this.lastAt,
    required this.phq9,
    required this.gad7,
  });

  bool due;

  DateTime nextDueAt;

  DateTime? lastAt;

  QuestionSet phq9;

  QuestionSet gad7;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AssessmentsDue &&
    other.due == due &&
    other.nextDueAt == nextDueAt &&
    other.lastAt == lastAt &&
    other.phq9 == phq9 &&
    other.gad7 == gad7;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (due.hashCode) +
    (nextDueAt.hashCode) +
    (lastAt == null ? 0 : lastAt!.hashCode) +
    (phq9.hashCode) +
    (gad7.hashCode);

  @override
  String toString() => 'AssessmentsDue[due=$due, nextDueAt=$nextDueAt, lastAt=$lastAt, phq9=$phq9, gad7=$gad7]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'due'] = this.due;
      json[r'nextDueAt'] = this.nextDueAt.toUtc().toIso8601String();
    if (this.lastAt != null) {
      json[r'lastAt'] = this.lastAt!.toUtc().toIso8601String();
    } else {
      json[r'lastAt'] = null;
    }
      json[r'phq9'] = this.phq9;
      json[r'gad7'] = this.gad7;
    return json;
  }

  /// Returns a new [AssessmentsDue] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AssessmentsDue? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'due'), 'Required key "AssessmentsDue[due]" is missing from JSON.');
        assert(json[r'due'] != null, 'Required key "AssessmentsDue[due]" has a null value in JSON.');
        assert(json.containsKey(r'nextDueAt'), 'Required key "AssessmentsDue[nextDueAt]" is missing from JSON.');
        assert(json[r'nextDueAt'] != null, 'Required key "AssessmentsDue[nextDueAt]" has a null value in JSON.');
        assert(json.containsKey(r'phq9'), 'Required key "AssessmentsDue[phq9]" is missing from JSON.');
        assert(json[r'phq9'] != null, 'Required key "AssessmentsDue[phq9]" has a null value in JSON.');
        assert(json.containsKey(r'gad7'), 'Required key "AssessmentsDue[gad7]" is missing from JSON.');
        assert(json[r'gad7'] != null, 'Required key "AssessmentsDue[gad7]" has a null value in JSON.');
        return true;
      }());

      return AssessmentsDue(
        due: mapValueOfType<bool>(json, r'due')!,
        nextDueAt: mapDateTime(json, r'nextDueAt', r'')!,
        lastAt: mapDateTime(json, r'lastAt', r''),
        phq9: QuestionSet.fromJson(json[r'phq9'])!,
        gad7: QuestionSet.fromJson(json[r'gad7'])!,
      );
    }
    return null;
  }

  static List<AssessmentsDue> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AssessmentsDue>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AssessmentsDue.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AssessmentsDue> mapFromJson(dynamic json) {
    final map = <String, AssessmentsDue>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AssessmentsDue.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AssessmentsDue-objects as value to a dart map
  static Map<String, List<AssessmentsDue>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AssessmentsDue>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AssessmentsDue.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'due',
    'nextDueAt',
    'phq9',
    'gad7',
  };
}

