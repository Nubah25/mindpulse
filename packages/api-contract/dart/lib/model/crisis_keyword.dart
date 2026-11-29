//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CrisisKeyword {
  /// Returns a new [CrisisKeyword] instance.
  CrisisKeyword({
    required this.id,
    required this.phrase,
    required this.language,
    required this.severity,
  });

  String id;

  String phrase;

  CrisisKeywordLanguageEnum language;

  /// Minimum value: 1
  /// Maximum value: 3
  int severity;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CrisisKeyword &&
    other.id == id &&
    other.phrase == phrase &&
    other.language == language &&
    other.severity == severity;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (phrase.hashCode) +
    (language.hashCode) +
    (severity.hashCode);

  @override
  String toString() => 'CrisisKeyword[id=$id, phrase=$phrase, language=$language, severity=$severity]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'phrase'] = this.phrase;
      json[r'language'] = this.language;
      json[r'severity'] = this.severity;
    return json;
  }

  /// Returns a new [CrisisKeyword] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CrisisKeyword? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "CrisisKeyword[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "CrisisKeyword[id]" has a null value in JSON.');
        assert(json.containsKey(r'phrase'), 'Required key "CrisisKeyword[phrase]" is missing from JSON.');
        assert(json[r'phrase'] != null, 'Required key "CrisisKeyword[phrase]" has a null value in JSON.');
        assert(json.containsKey(r'language'), 'Required key "CrisisKeyword[language]" is missing from JSON.');
        assert(json[r'language'] != null, 'Required key "CrisisKeyword[language]" has a null value in JSON.');
        assert(json.containsKey(r'severity'), 'Required key "CrisisKeyword[severity]" is missing from JSON.');
        assert(json[r'severity'] != null, 'Required key "CrisisKeyword[severity]" has a null value in JSON.');
        return true;
      }());

      return CrisisKeyword(
        id: mapValueOfType<String>(json, r'id')!,
        phrase: mapValueOfType<String>(json, r'phrase')!,
        language: CrisisKeywordLanguageEnum.fromJson(json[r'language'])!,
        severity: mapValueOfType<int>(json, r'severity')!,
      );
    }
    return null;
  }

  static List<CrisisKeyword> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CrisisKeyword>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CrisisKeyword.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CrisisKeyword> mapFromJson(dynamic json) {
    final map = <String, CrisisKeyword>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CrisisKeyword.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CrisisKeyword-objects as value to a dart map
  static Map<String, List<CrisisKeyword>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CrisisKeyword>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CrisisKeyword.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'phrase',
    'language',
    'severity',
  };
}


enum CrisisKeywordLanguageEnum {
  en._(r'en'),
  bn._(r'bn'),
  ;

  /// Instantiate a new enum with the provided value.
  const CrisisKeywordLanguageEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [CrisisKeywordLanguageEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static CrisisKeywordLanguageEnum? fromJson(dynamic value) => CrisisKeywordLanguageEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [CrisisKeywordLanguageEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<CrisisKeywordLanguageEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CrisisKeywordLanguageEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CrisisKeywordLanguageEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CrisisKeywordLanguageEnum] to String,
/// and [decode] dynamic data back to [CrisisKeywordLanguageEnum].
class CrisisKeywordLanguageEnumTypeTransformer {
  factory CrisisKeywordLanguageEnumTypeTransformer() => _instance ??= const CrisisKeywordLanguageEnumTypeTransformer._();

  const CrisisKeywordLanguageEnumTypeTransformer._();

  String encode(CrisisKeywordLanguageEnum data) => data._value;

  /// Returns the instance of [CrisisKeywordLanguageEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CrisisKeywordLanguageEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is CrisisKeywordLanguageEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'en': return CrisisKeywordLanguageEnum.en;
        case r'bn': return CrisisKeywordLanguageEnum.bn;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static CrisisKeywordLanguageEnumTypeTransformer? _instance;
}


