//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CheckinSubmit {
  /// Returns a new [CheckinSubmit] instance.
  CheckinSubmit({
    required this.kind,
    required this.setId,
    this.source_,
    this.answers = const [],
  });

  CheckinSubmitKindEnum kind;

  String setId;

  CheckinSubmitSource_Enum? source_;

  List<CheckinSubmitAnswersInner> answers;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CheckinSubmit &&
    other.kind == kind &&
    other.setId == setId &&
    other.source_ == source_ &&
    _deepEquality.equals(other.answers, answers);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (kind.hashCode) +
    (setId.hashCode) +
    (source_ == null ? 0 : source_!.hashCode) +
    (answers.hashCode);

  @override
  String toString() => 'CheckinSubmit[kind=$kind, setId=$setId, source_=$source_, answers=$answers]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'kind'] = this.kind;
      json[r'setId'] = this.setId;
    if (this.source_ != null) {
      json[r'source'] = this.source_;
    } else {
      json[r'source'] = null;
    }
      json[r'answers'] = this.answers;
    return json;
  }

  /// Returns a new [CheckinSubmit] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CheckinSubmit? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'), 'Required key "CheckinSubmit[kind]" is missing from JSON.');
        assert(json[r'kind'] != null, 'Required key "CheckinSubmit[kind]" has a null value in JSON.');
        assert(json.containsKey(r'setId'), 'Required key "CheckinSubmit[setId]" is missing from JSON.');
        assert(json[r'setId'] != null, 'Required key "CheckinSubmit[setId]" has a null value in JSON.');
        assert(json.containsKey(r'answers'), 'Required key "CheckinSubmit[answers]" is missing from JSON.');
        assert(json[r'answers'] != null, 'Required key "CheckinSubmit[answers]" has a null value in JSON.');
        return true;
      }());

      return CheckinSubmit(
        kind: CheckinSubmitKindEnum.fromJson(json[r'kind'])!,
        setId: mapValueOfType<String>(json, r'setId')!,
        source_: CheckinSubmitSource_Enum.fromJson(json[r'source']),
        answers: CheckinSubmitAnswersInner.listFromJson(json[r'answers']),
      );
    }
    return null;
  }

  static List<CheckinSubmit> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CheckinSubmit>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CheckinSubmit.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CheckinSubmit> mapFromJson(dynamic json) {
    final map = <String, CheckinSubmit>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CheckinSubmit.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CheckinSubmit-objects as value to a dart map
  static Map<String, List<CheckinSubmit>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CheckinSubmit>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CheckinSubmit.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'kind',
    'setId',
    'answers',
  };
}


enum CheckinSubmitKindEnum {
  daily._(r'daily'),
  weekly._(r'weekly'),
  ;

  /// Instantiate a new enum with the provided value.
  const CheckinSubmitKindEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [CheckinSubmitKindEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static CheckinSubmitKindEnum? fromJson(dynamic value) => CheckinSubmitKindEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [CheckinSubmitKindEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<CheckinSubmitKindEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CheckinSubmitKindEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CheckinSubmitKindEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CheckinSubmitKindEnum] to String,
/// and [decode] dynamic data back to [CheckinSubmitKindEnum].
class CheckinSubmitKindEnumTypeTransformer {
  factory CheckinSubmitKindEnumTypeTransformer() => _instance ??= const CheckinSubmitKindEnumTypeTransformer._();

  const CheckinSubmitKindEnumTypeTransformer._();

  String encode(CheckinSubmitKindEnum data) => data._value;

  /// Returns the instance of [CheckinSubmitKindEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CheckinSubmitKindEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is CheckinSubmitKindEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'daily': return CheckinSubmitKindEnum.daily;
        case r'weekly': return CheckinSubmitKindEnum.weekly;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static CheckinSubmitKindEnumTypeTransformer? _instance;
}



enum CheckinSubmitSource_Enum {
  mobile._(r'mobile'),
  web._(r'web'),
  ;

  /// Instantiate a new enum with the provided value.
  const CheckinSubmitSource_Enum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [CheckinSubmitSource_Enum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static CheckinSubmitSource_Enum? fromJson(dynamic value) => CheckinSubmitSource_EnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [CheckinSubmitSource_Enum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<CheckinSubmitSource_Enum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CheckinSubmitSource_Enum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CheckinSubmitSource_Enum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CheckinSubmitSource_Enum] to String,
/// and [decode] dynamic data back to [CheckinSubmitSource_Enum].
class CheckinSubmitSource_EnumTypeTransformer {
  factory CheckinSubmitSource_EnumTypeTransformer() => _instance ??= const CheckinSubmitSource_EnumTypeTransformer._();

  const CheckinSubmitSource_EnumTypeTransformer._();

  String encode(CheckinSubmitSource_Enum data) => data._value;

  /// Returns the instance of [CheckinSubmitSource_Enum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CheckinSubmitSource_Enum? decode(dynamic data, {bool allowNull = true}) {
    if (data is CheckinSubmitSource_Enum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'mobile': return CheckinSubmitSource_Enum.mobile;
        case r'web': return CheckinSubmitSource_Enum.web;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static CheckinSubmitSource_EnumTypeTransformer? _instance;
}


