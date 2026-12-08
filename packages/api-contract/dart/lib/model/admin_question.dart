//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AdminQuestion {
  /// Returns a new [AdminQuestion] instance.
  AdminQuestion({
    required this.id,
    required this.key,
    required this.order,
    required this.text,
    required this.textBn,
    required this.answerType,
    this.options,
    required this.isSafetyItem,
  });

  String id;

  String key;

  int order;

  String text;

  String? textBn;

  String answerType;

  Object? options;

  bool isSafetyItem;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AdminQuestion &&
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
  String toString() => 'AdminQuestion[id=$id, key=$key, order=$order, text=$text, textBn=$textBn, answerType=$answerType, options=$options, isSafetyItem=$isSafetyItem]';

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

  /// Returns a new [AdminQuestion] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AdminQuestion? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "AdminQuestion[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "AdminQuestion[id]" has a null value in JSON.');
        assert(json.containsKey(r'key'), 'Required key "AdminQuestion[key]" is missing from JSON.');
        assert(json[r'key'] != null, 'Required key "AdminQuestion[key]" has a null value in JSON.');
        assert(json.containsKey(r'order'), 'Required key "AdminQuestion[order]" is missing from JSON.');
        assert(json[r'order'] != null, 'Required key "AdminQuestion[order]" has a null value in JSON.');
        assert(json.containsKey(r'text'), 'Required key "AdminQuestion[text]" is missing from JSON.');
        assert(json[r'text'] != null, 'Required key "AdminQuestion[text]" has a null value in JSON.');
        assert(json.containsKey(r'textBn'), 'Required key "AdminQuestion[textBn]" is missing from JSON.');
        assert(json.containsKey(r'answerType'), 'Required key "AdminQuestion[answerType]" is missing from JSON.');
        assert(json[r'answerType'] != null, 'Required key "AdminQuestion[answerType]" has a null value in JSON.');
        assert(json.containsKey(r'isSafetyItem'), 'Required key "AdminQuestion[isSafetyItem]" is missing from JSON.');
        assert(json[r'isSafetyItem'] != null, 'Required key "AdminQuestion[isSafetyItem]" has a null value in JSON.');
        return true;
      }());

      return AdminQuestion(
        id: mapValueOfType<String>(json, r'id')!,
        key: mapValueOfType<String>(json, r'key')!,
        order: mapValueOfType<int>(json, r'order')!,
        text: mapValueOfType<String>(json, r'text')!,
        textBn: mapValueOfType<String>(json, r'textBn'),
        answerType: mapValueOfType<String>(json, r'answerType')!,
        options: mapValueOfType<Object>(json, r'options'),
        isSafetyItem: mapValueOfType<bool>(json, r'isSafetyItem')!,
      );
    }
    return null;
  }

  static List<AdminQuestion> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AdminQuestion>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AdminQuestion.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AdminQuestion> mapFromJson(dynamic json) {
    final map = <String, AdminQuestion>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AdminQuestion.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AdminQuestion-objects as value to a dart map
  static Map<String, List<AdminQuestion>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AdminQuestion>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AdminQuestion.listFromJson(entry.value, growable: growable,);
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
    'textBn',
    'answerType',
    'isSafetyItem',
  };
}

