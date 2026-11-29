//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CheckinSubmitAnswersInner {
  /// Returns a new [CheckinSubmitAnswersInner] instance.
  CheckinSubmitAnswersInner({
    required this.questionId,
    required this.value,
  });

  String questionId;

  /// number (slider, faces, 0-3), \"yes\"|\"some\"|\"no\" (choice) or boolean (yes_no)
  Object? value;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CheckinSubmitAnswersInner &&
    other.questionId == questionId &&
    other.value == value;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (questionId.hashCode) +
    (value == null ? 0 : value!.hashCode);

  @override
  String toString() => 'CheckinSubmitAnswersInner[questionId=$questionId, value=$value]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'questionId'] = this.questionId;
    if (this.value != null) {
      json[r'value'] = this.value;
    } else {
      json[r'value'] = null;
    }
    return json;
  }

  /// Returns a new [CheckinSubmitAnswersInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CheckinSubmitAnswersInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'questionId'), 'Required key "CheckinSubmitAnswersInner[questionId]" is missing from JSON.');
        assert(json[r'questionId'] != null, 'Required key "CheckinSubmitAnswersInner[questionId]" has a null value in JSON.');
        assert(json.containsKey(r'value'), 'Required key "CheckinSubmitAnswersInner[value]" is missing from JSON.');
        return true;
      }());

      return CheckinSubmitAnswersInner(
        questionId: mapValueOfType<String>(json, r'questionId')!,
        value: mapValueOfType<Object>(json, r'value'),
      );
    }
    return null;
  }

  static List<CheckinSubmitAnswersInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CheckinSubmitAnswersInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CheckinSubmitAnswersInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CheckinSubmitAnswersInner> mapFromJson(dynamic json) {
    final map = <String, CheckinSubmitAnswersInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CheckinSubmitAnswersInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CheckinSubmitAnswersInner-objects as value to a dart map
  static Map<String, List<CheckinSubmitAnswersInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CheckinSubmitAnswersInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CheckinSubmitAnswersInner.listFromJson(entry.value, growable: growable,);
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

