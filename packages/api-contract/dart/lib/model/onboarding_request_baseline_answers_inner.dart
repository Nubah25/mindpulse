//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OnboardingRequestBaselineAnswersInner {
  /// Returns a new [OnboardingRequestBaselineAnswersInner] instance.
  OnboardingRequestBaselineAnswersInner({
    required this.questionId,
    required this.value,
  });

  String questionId;

  /// Minimum value: 0
  /// Maximum value: 3
  int value;

  @override
  bool operator ==(Object other) => identical(this, other) || other is OnboardingRequestBaselineAnswersInner &&
    other.questionId == questionId &&
    other.value == value;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (questionId.hashCode) +
    (value.hashCode);

  @override
  String toString() => 'OnboardingRequestBaselineAnswersInner[questionId=$questionId, value=$value]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'questionId'] = this.questionId;
      json[r'value'] = this.value;
    return json;
  }

  /// Returns a new [OnboardingRequestBaselineAnswersInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OnboardingRequestBaselineAnswersInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'questionId'), 'Required key "OnboardingRequestBaselineAnswersInner[questionId]" is missing from JSON.');
        assert(json[r'questionId'] != null, 'Required key "OnboardingRequestBaselineAnswersInner[questionId]" has a null value in JSON.');
        assert(json.containsKey(r'value'), 'Required key "OnboardingRequestBaselineAnswersInner[value]" is missing from JSON.');
        assert(json[r'value'] != null, 'Required key "OnboardingRequestBaselineAnswersInner[value]" has a null value in JSON.');
        return true;
      }());

      return OnboardingRequestBaselineAnswersInner(
        questionId: mapValueOfType<String>(json, r'questionId')!,
        value: mapValueOfType<int>(json, r'value')!,
      );
    }
    return null;
  }

  static List<OnboardingRequestBaselineAnswersInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <OnboardingRequestBaselineAnswersInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OnboardingRequestBaselineAnswersInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OnboardingRequestBaselineAnswersInner> mapFromJson(dynamic json) {
    final map = <String, OnboardingRequestBaselineAnswersInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OnboardingRequestBaselineAnswersInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OnboardingRequestBaselineAnswersInner-objects as value to a dart map
  static Map<String, List<OnboardingRequestBaselineAnswersInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<OnboardingRequestBaselineAnswersInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OnboardingRequestBaselineAnswersInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'questionId',
    'value',
  };
}

