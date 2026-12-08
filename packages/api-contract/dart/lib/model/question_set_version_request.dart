//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class QuestionSetVersionRequest {
  /// Returns a new [QuestionSetVersionRequest] instance.
  QuestionSetVersionRequest({
    this.questions = const [],
  });

  /// Every question of the set, matched by key
  List<QuestionSetVersionRequestQuestionsInner> questions;

  @override
  bool operator ==(Object other) => identical(this, other) || other is QuestionSetVersionRequest &&
    _deepEquality.equals(other.questions, questions);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (questions.hashCode);

  @override
  String toString() => 'QuestionSetVersionRequest[questions=$questions]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'questions'] = this.questions;
    return json;
  }

  /// Returns a new [QuestionSetVersionRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static QuestionSetVersionRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'questions'), 'Required key "QuestionSetVersionRequest[questions]" is missing from JSON.');
        assert(json[r'questions'] != null, 'Required key "QuestionSetVersionRequest[questions]" has a null value in JSON.');
        return true;
      }());

      return QuestionSetVersionRequest(
        questions: QuestionSetVersionRequestQuestionsInner.listFromJson(json[r'questions']),
      );
    }
    return null;
  }

  static List<QuestionSetVersionRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <QuestionSetVersionRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = QuestionSetVersionRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, QuestionSetVersionRequest> mapFromJson(dynamic json) {
    final map = <String, QuestionSetVersionRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = QuestionSetVersionRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of QuestionSetVersionRequest-objects as value to a dart map
  static Map<String, List<QuestionSetVersionRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<QuestionSetVersionRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = QuestionSetVersionRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'questions',
  };
}

