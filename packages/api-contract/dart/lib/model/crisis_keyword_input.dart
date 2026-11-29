//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CrisisKeywordInput {
  /// Returns a new [CrisisKeywordInput] instance.
  CrisisKeywordInput({
    required this.phrase,
    required this.language,
    required this.severity,
  });

  String phrase;

  CrisisKeywordInputLanguageEnum language;

  /// Minimum value: 1
  /// Maximum value: 3
  int severity;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CrisisKeywordInput &&
    other.phrase == phrase &&
    other.language == language &&
    other.severity == severity;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (phrase.hashCode) +
    (language.hashCode) +
    (severity.hashCode);

  @override
  String toString() => 'CrisisKeywordInput[phrase=$phrase, language=$language, severity=$severity]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'phrase'] = this.phrase;
      json[r'language'] = this.language;
      json[r'severity'] = this.severity;
    return json;
  }

  /// Returns a new [CrisisKeywordInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CrisisKeywordInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'phrase'), 'Required key "CrisisKeywordInput[phrase]" is missing from JSON.');
        assert(json[r'phrase'] != null, 'Required key "CrisisKeywordInput[phrase]" has a null value in JSON.');
        assert(json.containsKey(r'language'), 'Required key "CrisisKeywordInput[language]" is missing from JSON.');
        assert(json[r'language'] != null, 'Required key "CrisisKeywordInput[language]" has a null value in JSON.');
        assert(json.containsKey(r'severity'), 'Required key "CrisisKeywordInput[severity]" is missing from JSON.');
        assert(json[r'severity'] != null, 'Required key "CrisisKeywordInput[severity]" has a null value in JSON.');
        return true;
      }());

      return CrisisKeywordInput(
        phrase: mapValueOfType<String>(json, r'phrase')!,
        language: CrisisKeywordInputLanguageEnum.fromJson(json[r'language'])!,
        severity: mapValueOfType<int>(json, r'severity')!,
      );
    }
    return null;
  }

  static List<CrisisKeywordInput> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CrisisKeywordInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CrisisKeywordInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CrisisKeywordInput> mapFromJson(dynamic json) {
    final map = <String, CrisisKeywordInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CrisisKeywordInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CrisisKeywordInput-objects as value to a dart map
  static Map<String, List<CrisisKeywordInput>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CrisisKeywordInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CrisisKeywordInput.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'phrase',
    'language',
    'severity',
  };
}


enum CrisisKeywordInputLanguageEnum {
  en._(r'en'),
  bn._(r'bn'),
  ;

  /// Instantiate a new enum with the provided value.
  const CrisisKeywordInputLanguageEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [CrisisKeywordInputLanguageEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static CrisisKeywordInputLanguageEnum? fromJson(dynamic value) => CrisisKeywordInputLanguageEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [CrisisKeywordInputLanguageEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<CrisisKeywordInputLanguageEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CrisisKeywordInputLanguageEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CrisisKeywordInputLanguageEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CrisisKeywordInputLanguageEnum] to String,
/// and [decode] dynamic data back to [CrisisKeywordInputLanguageEnum].
class CrisisKeywordInputLanguageEnumTypeTransformer {
  factory CrisisKeywordInputLanguageEnumTypeTransformer() => _instance ??= const CrisisKeywordInputLanguageEnumTypeTransformer._();

  const CrisisKeywordInputLanguageEnumTypeTransformer._();

  String encode(CrisisKeywordInputLanguageEnum data) => data._value;

  /// Returns the instance of [CrisisKeywordInputLanguageEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CrisisKeywordInputLanguageEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is CrisisKeywordInputLanguageEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'en': return CrisisKeywordInputLanguageEnum.en;
        case r'bn': return CrisisKeywordInputLanguageEnum.bn;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static CrisisKeywordInputLanguageEnumTypeTransformer? _instance;
}


