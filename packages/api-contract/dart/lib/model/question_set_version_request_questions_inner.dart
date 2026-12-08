//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class QuestionSetVersionRequestQuestionsInner {
  /// Returns a new [QuestionSetVersionRequestQuestionsInner] instance.
  QuestionSetVersionRequestQuestionsInner({
    required this.key,
    required this.text,
    this.textBn,
    this.options = const [],
  });

  String key;

  String text;

  String? textBn;

  /// Same values in the same order; only labels may change
  List<QuestionSetVersionRequestQuestionsInnerOptionsInner> options;

  @override
  bool operator ==(Object other) => identical(this, other) || other is QuestionSetVersionRequestQuestionsInner &&
    other.key == key &&
    other.text == text &&
    other.textBn == textBn &&
    _deepEquality.equals(other.options, options);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (key.hashCode) +
    (text.hashCode) +
    (textBn == null ? 0 : textBn!.hashCode) +
    (options.hashCode);

  @override
  String toString() => 'QuestionSetVersionRequestQuestionsInner[key=$key, text=$text, textBn=$textBn, options=$options]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'key'] = this.key;
      json[r'text'] = this.text;
    if (this.textBn != null) {
      json[r'textBn'] = this.textBn;
    } else {
      json[r'textBn'] = null;
    }
      json[r'options'] = this.options;
    return json;
  }

  /// Returns a new [QuestionSetVersionRequestQuestionsInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static QuestionSetVersionRequestQuestionsInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'key'), 'Required key "QuestionSetVersionRequestQuestionsInner[key]" is missing from JSON.');
        assert(json[r'key'] != null, 'Required key "QuestionSetVersionRequestQuestionsInner[key]" has a null value in JSON.');
        assert(json.containsKey(r'text'), 'Required key "QuestionSetVersionRequestQuestionsInner[text]" is missing from JSON.');
        assert(json[r'text'] != null, 'Required key "QuestionSetVersionRequestQuestionsInner[text]" has a null value in JSON.');
        return true;
      }());

      return QuestionSetVersionRequestQuestionsInner(
        key: mapValueOfType<String>(json, r'key')!,
        text: mapValueOfType<String>(json, r'text')!,
        textBn: mapValueOfType<String>(json, r'textBn'),
        options: QuestionSetVersionRequestQuestionsInnerOptionsInner.listFromJson(json[r'options']),
      );
    }
    return null;
  }

  static List<QuestionSetVersionRequestQuestionsInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <QuestionSetVersionRequestQuestionsInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = QuestionSetVersionRequestQuestionsInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, QuestionSetVersionRequestQuestionsInner> mapFromJson(dynamic json) {
    final map = <String, QuestionSetVersionRequestQuestionsInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = QuestionSetVersionRequestQuestionsInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of QuestionSetVersionRequestQuestionsInner-objects as value to a dart map
  static Map<String, List<QuestionSetVersionRequestQuestionsInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<QuestionSetVersionRequestQuestionsInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = QuestionSetVersionRequestQuestionsInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'key',
    'text',
  };
}

