//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WeeklyProgressQuestions {
  /// Returns a new [WeeklyProgressQuestions] instance.
  WeeklyProgressQuestions({
    required this.setId,
    required this.version,
    required this.scoringKey,
    required this.intro,
    this.questions = const [],
    this.sleepDetail,
    required this.safety,
    required this.disclaimer,
  });

  String setId;

  int version;

  String scoringKey;

  WeeklyProgressQuestionsIntro intro;

  List<WpQuestion> questions;

  WpQuestion? sleepDetail;

  WpQuestion safety;

  WeeklyProgressQuestionsIntro disclaimer;

  @override
  bool operator ==(Object other) => identical(this, other) || other is WeeklyProgressQuestions &&
    other.setId == setId &&
    other.version == version &&
    other.scoringKey == scoringKey &&
    other.intro == intro &&
    _deepEquality.equals(other.questions, questions) &&
    other.sleepDetail == sleepDetail &&
    other.safety == safety &&
    other.disclaimer == disclaimer;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (setId.hashCode) +
    (version.hashCode) +
    (scoringKey.hashCode) +
    (intro.hashCode) +
    (questions.hashCode) +
    (sleepDetail == null ? 0 : sleepDetail!.hashCode) +
    (safety.hashCode) +
    (disclaimer.hashCode);

  @override
  String toString() => 'WeeklyProgressQuestions[setId=$setId, version=$version, scoringKey=$scoringKey, intro=$intro, questions=$questions, sleepDetail=$sleepDetail, safety=$safety, disclaimer=$disclaimer]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'setId'] = this.setId;
      json[r'version'] = this.version;
      json[r'scoringKey'] = this.scoringKey;
      json[r'intro'] = this.intro;
      json[r'questions'] = this.questions;
    if (this.sleepDetail != null) {
      json[r'sleepDetail'] = this.sleepDetail;
    } else {
      json[r'sleepDetail'] = null;
    }
      json[r'safety'] = this.safety;
      json[r'disclaimer'] = this.disclaimer;
    return json;
  }

  /// Returns a new [WeeklyProgressQuestions] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WeeklyProgressQuestions? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'setId'), 'Required key "WeeklyProgressQuestions[setId]" is missing from JSON.');
        assert(json[r'setId'] != null, 'Required key "WeeklyProgressQuestions[setId]" has a null value in JSON.');
        assert(json.containsKey(r'version'), 'Required key "WeeklyProgressQuestions[version]" is missing from JSON.');
        assert(json[r'version'] != null, 'Required key "WeeklyProgressQuestions[version]" has a null value in JSON.');
        assert(json.containsKey(r'scoringKey'), 'Required key "WeeklyProgressQuestions[scoringKey]" is missing from JSON.');
        assert(json[r'scoringKey'] != null, 'Required key "WeeklyProgressQuestions[scoringKey]" has a null value in JSON.');
        assert(json.containsKey(r'intro'), 'Required key "WeeklyProgressQuestions[intro]" is missing from JSON.');
        assert(json[r'intro'] != null, 'Required key "WeeklyProgressQuestions[intro]" has a null value in JSON.');
        assert(json.containsKey(r'questions'), 'Required key "WeeklyProgressQuestions[questions]" is missing from JSON.');
        assert(json[r'questions'] != null, 'Required key "WeeklyProgressQuestions[questions]" has a null value in JSON.');
        assert(json.containsKey(r'safety'), 'Required key "WeeklyProgressQuestions[safety]" is missing from JSON.');
        assert(json[r'safety'] != null, 'Required key "WeeklyProgressQuestions[safety]" has a null value in JSON.');
        assert(json.containsKey(r'disclaimer'), 'Required key "WeeklyProgressQuestions[disclaimer]" is missing from JSON.');
        assert(json[r'disclaimer'] != null, 'Required key "WeeklyProgressQuestions[disclaimer]" has a null value in JSON.');
        return true;
      }());

      return WeeklyProgressQuestions(
        setId: mapValueOfType<String>(json, r'setId')!,
        version: mapValueOfType<int>(json, r'version')!,
        scoringKey: mapValueOfType<String>(json, r'scoringKey')!,
        intro: WeeklyProgressQuestionsIntro.fromJson(json[r'intro'])!,
        questions: WpQuestion.listFromJson(json[r'questions']),
        sleepDetail: WpQuestion.fromJson(json[r'sleepDetail']),
        safety: WpQuestion.fromJson(json[r'safety'])!,
        disclaimer: WeeklyProgressQuestionsIntro.fromJson(json[r'disclaimer'])!,
      );
    }
    return null;
  }

  static List<WeeklyProgressQuestions> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressQuestions>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressQuestions.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WeeklyProgressQuestions> mapFromJson(dynamic json) {
    final map = <String, WeeklyProgressQuestions>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WeeklyProgressQuestions.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WeeklyProgressQuestions-objects as value to a dart map
  static Map<String, List<WeeklyProgressQuestions>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<WeeklyProgressQuestions>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WeeklyProgressQuestions.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'setId',
    'version',
    'scoringKey',
    'intro',
    'questions',
    'safety',
    'disclaimer',
  };
}

