//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AdminQuestionSet {
  /// Returns a new [AdminQuestionSet] instance.
  AdminQuestionSet({
    required this.id,
    required this.type,
    required this.version,
    required this.isActive,
    required this.createdAt,
    required this.uses,
    this.questions = const [],
  });

  String id;

  String type;

  int version;

  bool isActive;

  DateTime createdAt;

  /// Submissions that used this version
  int uses;

  List<AdminQuestion> questions;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AdminQuestionSet &&
    other.id == id &&
    other.type == type &&
    other.version == version &&
    other.isActive == isActive &&
    other.createdAt == createdAt &&
    other.uses == uses &&
    _deepEquality.equals(other.questions, questions);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (type.hashCode) +
    (version.hashCode) +
    (isActive.hashCode) +
    (createdAt.hashCode) +
    (uses.hashCode) +
    (questions.hashCode);

  @override
  String toString() => 'AdminQuestionSet[id=$id, type=$type, version=$version, isActive=$isActive, createdAt=$createdAt, uses=$uses, questions=$questions]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'type'] = this.type;
      json[r'version'] = this.version;
      json[r'isActive'] = this.isActive;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
      json[r'uses'] = this.uses;
      json[r'questions'] = this.questions;
    return json;
  }

  /// Returns a new [AdminQuestionSet] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AdminQuestionSet? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "AdminQuestionSet[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "AdminQuestionSet[id]" has a null value in JSON.');
        assert(json.containsKey(r'type'), 'Required key "AdminQuestionSet[type]" is missing from JSON.');
        assert(json[r'type'] != null, 'Required key "AdminQuestionSet[type]" has a null value in JSON.');
        assert(json.containsKey(r'version'), 'Required key "AdminQuestionSet[version]" is missing from JSON.');
        assert(json[r'version'] != null, 'Required key "AdminQuestionSet[version]" has a null value in JSON.');
        assert(json.containsKey(r'isActive'), 'Required key "AdminQuestionSet[isActive]" is missing from JSON.');
        assert(json[r'isActive'] != null, 'Required key "AdminQuestionSet[isActive]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "AdminQuestionSet[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "AdminQuestionSet[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'uses'), 'Required key "AdminQuestionSet[uses]" is missing from JSON.');
        assert(json[r'uses'] != null, 'Required key "AdminQuestionSet[uses]" has a null value in JSON.');
        assert(json.containsKey(r'questions'), 'Required key "AdminQuestionSet[questions]" is missing from JSON.');
        assert(json[r'questions'] != null, 'Required key "AdminQuestionSet[questions]" has a null value in JSON.');
        return true;
      }());

      return AdminQuestionSet(
        id: mapValueOfType<String>(json, r'id')!,
        type: mapValueOfType<String>(json, r'type')!,
        version: mapValueOfType<int>(json, r'version')!,
        isActive: mapValueOfType<bool>(json, r'isActive')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        uses: mapValueOfType<int>(json, r'uses')!,
        questions: AdminQuestion.listFromJson(json[r'questions']),
      );
    }
    return null;
  }

  static List<AdminQuestionSet> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AdminQuestionSet>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AdminQuestionSet.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AdminQuestionSet> mapFromJson(dynamic json) {
    final map = <String, AdminQuestionSet>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AdminQuestionSet.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AdminQuestionSet-objects as value to a dart map
  static Map<String, List<AdminQuestionSet>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AdminQuestionSet>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AdminQuestionSet.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'type',
    'version',
    'isActive',
    'createdAt',
    'uses',
    'questions',
  };
}

