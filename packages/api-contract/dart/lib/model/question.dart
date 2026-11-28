//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Question {
  /// Returns a new [Question] instance.
  Question({
    required this.id,
    required this.key,
    required this.order,
    required this.text,
    this.textBn,
    required this.answerType,
    this.options,
    required this.isSafetyItem,
  });

  String id;

  String key;

  int order;

  String text;

  String? textBn;

  QuestionAnswerTypeEnum answerType;

  Object? options;

  bool isSafetyItem;

  @override
  bool operator ==(Object other) => identical(this, other) || other is Question &&
    other.id == id &&
    other.key == key &&
    other.order == order &&
    other.text == text &&
    other.textBn == textBn &&
    other.answerType == answerType &&
    other.options == options &&
    other.isSafetyItem == isSafetyItem;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (key.hashCode) +
    (order.hashCode) +
    (text.hashCode) +
    (textBn == null ? 0 : textBn!.hashCode) +
    (answerType.hashCode) +
    (options == null ? 0 : options!.hashCode) +
    (isSafetyItem.hashCode);

  @override
  String toString() => 'Question[id=$id, key=$key, order=$order, text=$text, textBn=$textBn, answerType=$answerType, options=$options, isSafetyItem=$isSafetyItem]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'key'] = this.key;
      json[r'order'] = this.order;
      json[r'text'] = this.text;
    if (this.textBn != null) {
      json[r'textBn'] = this.textBn;
    } else {
      json[r'textBn'] = null;
    }
      json[r'answerType'] = this.answerType;
    if (this.options != null) {
      json[r'options'] = this.options;
    } else {
      json[r'options'] = null;
    }
      json[r'isSafetyItem'] = this.isSafetyItem;
    return json;
  }

  /// Returns a new [Question] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Question? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "Question[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "Question[id]" has a null value in JSON.');
        assert(json.containsKey(r'key'), 'Required key "Question[key]" is missing from JSON.');
        assert(json[r'key'] != null, 'Required key "Question[key]" has a null value in JSON.');
        assert(json.containsKey(r'order'), 'Required key "Question[order]" is missing from JSON.');
        assert(json[r'order'] != null, 'Required key "Question[order]" has a null value in JSON.');
        assert(json.containsKey(r'text'), 'Required key "Question[text]" is missing from JSON.');
        assert(json[r'text'] != null, 'Required key "Question[text]" has a null value in JSON.');
        assert(json.containsKey(r'answerType'), 'Required key "Question[answerType]" is missing from JSON.');
        assert(json[r'answerType'] != null, 'Required key "Question[answerType]" has a null value in JSON.');
        assert(json.containsKey(r'isSafetyItem'), 'Required key "Question[isSafetyItem]" is missing from JSON.');
        assert(json[r'isSafetyItem'] != null, 'Required key "Question[isSafetyItem]" has a null value in JSON.');
        return true;
      }());

      return Question(
        id: mapValueOfType<String>(json, r'id')!,
        key: mapValueOfType<String>(json, r'key')!,
        order: mapValueOfType<int>(json, r'order')!,
        text: mapValueOfType<String>(json, r'text')!,
        textBn: mapValueOfType<String>(json, r'textBn'),
        answerType: QuestionAnswerTypeEnum.fromJson(json[r'answerType'])!,
        options: mapValueOfType<Object>(json, r'options'),
        isSafetyItem: mapValueOfType<bool>(json, r'isSafetyItem')!,
      );
    }
    return null;
  }

  static List<Question> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <Question>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Question.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Question> mapFromJson(dynamic json) {
    final map = <String, Question>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Question.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Question-objects as value to a dart map
  static Map<String, List<Question>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<Question>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Question.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'key',
    'order',
    'text',
    'answerType',
    'isSafetyItem',
  };
}


enum QuestionAnswerTypeEnum {
  slider._(r'slider'),
  faces._(r'faces'),
  choice._(r'choice'),
  likert03._(r'likert_0_3'),
  yesNo._(r'yes_no'),
  ;

  /// Instantiate a new enum with the provided value.
  const QuestionAnswerTypeEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [QuestionAnswerTypeEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static QuestionAnswerTypeEnum? fromJson(dynamic value) => QuestionAnswerTypeEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [QuestionAnswerTypeEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<QuestionAnswerTypeEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <QuestionAnswerTypeEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = QuestionAnswerTypeEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [QuestionAnswerTypeEnum] to String,
/// and [decode] dynamic data back to [QuestionAnswerTypeEnum].
class QuestionAnswerTypeEnumTypeTransformer {
  factory QuestionAnswerTypeEnumTypeTransformer() => _instance ??= const QuestionAnswerTypeEnumTypeTransformer._();

  const QuestionAnswerTypeEnumTypeTransformer._();

  String encode(QuestionAnswerTypeEnum data) => data._value;

  /// Returns the instance of [QuestionAnswerTypeEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  QuestionAnswerTypeEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is QuestionAnswerTypeEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'slider': return QuestionAnswerTypeEnum.slider;
        case r'faces': return QuestionAnswerTypeEnum.faces;
        case r'choice': return QuestionAnswerTypeEnum.choice;
        case r'likert_0_3': return QuestionAnswerTypeEnum.likert03;
        case r'yes_no': return QuestionAnswerTypeEnum.yesNo;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static QuestionAnswerTypeEnumTypeTransformer? _instance;
}


