//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class QuestionSetVersionRequestQuestionsInnerOptionsInner {
  /// Returns a new [QuestionSetVersionRequestQuestionsInnerOptionsInner] instance.
  QuestionSetVersionRequestQuestionsInnerOptionsInner({
    required this.value,
    required this.label,
    this.labelBn,
  });

  Object? value;

  String label;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? labelBn;

  @override
  bool operator ==(Object other) => identical(this, other) || other is QuestionSetVersionRequestQuestionsInnerOptionsInner &&
    other.value == value &&
    other.label == label &&
    other.labelBn == labelBn;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (value == null ? 0 : value!.hashCode) +
    (label.hashCode) +
    (labelBn == null ? 0 : labelBn!.hashCode);

  @override
  String toString() => 'QuestionSetVersionRequestQuestionsInnerOptionsInner[value=$value, label=$label, labelBn=$labelBn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.value != null) {
      json[r'value'] = this.value;
    } else {
      json[r'value'] = null;
    }
      json[r'label'] = this.label;
    if (this.labelBn != null) {
      json[r'labelBn'] = this.labelBn;
    } else {
      json[r'labelBn'] = null;
    }
    return json;
  }

  /// Returns a new [QuestionSetVersionRequestQuestionsInnerOptionsInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static QuestionSetVersionRequestQuestionsInnerOptionsInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'value'), 'Required key "QuestionSetVersionRequestQuestionsInnerOptionsInner[value]" is missing from JSON.');
        assert(json.containsKey(r'label'), 'Required key "QuestionSetVersionRequestQuestionsInnerOptionsInner[label]" is missing from JSON.');
        assert(json[r'label'] != null, 'Required key "QuestionSetVersionRequestQuestionsInnerOptionsInner[label]" has a null value in JSON.');
        return true;
      }());

      return QuestionSetVersionRequestQuestionsInnerOptionsInner(
        value: mapValueOfType<Object>(json, r'value'),
        label: mapValueOfType<String>(json, r'label')!,
        labelBn: mapValueOfType<String>(json, r'labelBn'),
      );
    }
    return null;
  }

  static List<QuestionSetVersionRequestQuestionsInnerOptionsInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <QuestionSetVersionRequestQuestionsInnerOptionsInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = QuestionSetVersionRequestQuestionsInnerOptionsInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, QuestionSetVersionRequestQuestionsInnerOptionsInner> mapFromJson(dynamic json) {
    final map = <String, QuestionSetVersionRequestQuestionsInnerOptionsInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = QuestionSetVersionRequestQuestionsInnerOptionsInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of QuestionSetVersionRequestQuestionsInnerOptionsInner-objects as value to a dart map
  static Map<String, List<QuestionSetVersionRequestQuestionsInnerOptionsInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<QuestionSetVersionRequestQuestionsInnerOptionsInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = QuestionSetVersionRequestQuestionsInnerOptionsInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'value',
    'label',
  };
}

