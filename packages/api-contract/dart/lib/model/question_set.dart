//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class QuestionSet {
  /// Returns a new [QuestionSet] instance.
  QuestionSet({
    required this.id,
    required this.type,
    required this.version,
    this.questions = const [],
  });

  String id;

  String type;

  int version;

  List<Question> questions;

  @override
  bool operator ==(Object other) => identical(this, other) || other is QuestionSet &&
    other.id == id &&
    other.type == type &&
    other.version == version &&
    _deepEquality.equals(other.questions, questions);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (type.hashCode) +
    (version.hashCode) +
    (questions.hashCode);

  @override
  String toString() => 'QuestionSet[id=$id, type=$type, version=$version, questions=$questions]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'type'] = this.type;
      json[r'version'] = this.version;
      json[r'questions'] = this.questions;
    return json;
  }

  /// Returns a new [QuestionSet] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static QuestionSet? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "QuestionSet[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "QuestionSet[id]" has a null value in JSON.');
        assert(json.containsKey(r'type'), 'Required key "QuestionSet[type]" is missing from JSON.');
        assert(json[r'type'] != null, 'Required key "QuestionSet[type]" has a null value in JSON.');
        assert(json.containsKey(r'version'), 'Required key "QuestionSet[version]" is missing from JSON.');
        assert(json[r'version'] != null, 'Required key "QuestionSet[version]" has a null value in JSON.');
        assert(json.containsKey(r'questions'), 'Required key "QuestionSet[questions]" is missing from JSON.');
        assert(json[r'questions'] != null, 'Required key "QuestionSet[questions]" has a null value in JSON.');
        return true;
      }());

      return QuestionSet(
        id: mapValueOfType<String>(json, r'id')!,
        type: mapValueOfType<String>(json, r'type')!,
        version: mapValueOfType<int>(json, r'version')!,
        questions: Question.listFromJson(json[r'questions']),
      );
    }
    return null;
  }

  static List<QuestionSet> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <QuestionSet>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = QuestionSet.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, QuestionSet> mapFromJson(dynamic json) {
    final map = <String, QuestionSet>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = QuestionSet.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of QuestionSet-objects as value to a dart map
  static Map<String, List<QuestionSet>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<QuestionSet>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = QuestionSet.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'type',
    'version',
    'questions',
  };
}

