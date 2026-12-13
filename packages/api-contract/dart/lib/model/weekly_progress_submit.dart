//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WeeklyProgressSubmit {
  /// Returns a new [WeeklyProgressSubmit] instance.
  WeeklyProgressSubmit({
    required this.setId,
    required this.answers,
    this.sleepDetail,
    this.safety,
    this.source_,
    this.answeredAt,
  });

  String setId;

  WpScores answers;

  WeeklyProgressSubmitSleepDetailEnum? sleepDetail;

  WeeklyProgressSubmitSafetyEnum? safety;

  WeeklyProgressSubmitSource_Enum? source_;

  /// When it was answered, if submitted later (offline); kept if within the last 7 days
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  DateTime? answeredAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is WeeklyProgressSubmit &&
    other.setId == setId &&
    other.answers == answers &&
    other.sleepDetail == sleepDetail &&
    other.safety == safety &&
    other.source_ == source_ &&
    other.answeredAt == answeredAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (setId.hashCode) +
    (answers.hashCode) +
    (sleepDetail == null ? 0 : sleepDetail!.hashCode) +
    (safety == null ? 0 : safety!.hashCode) +
    (source_ == null ? 0 : source_!.hashCode) +
    (answeredAt == null ? 0 : answeredAt!.hashCode);

  @override
  String toString() => 'WeeklyProgressSubmit[setId=$setId, answers=$answers, sleepDetail=$sleepDetail, safety=$safety, source_=$source_, answeredAt=$answeredAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'setId'] = this.setId;
      json[r'answers'] = this.answers;
    if (this.sleepDetail != null) {
      json[r'sleepDetail'] = this.sleepDetail;
    } else {
      json[r'sleepDetail'] = null;
    }
    if (this.safety != null) {
      json[r'safety'] = this.safety;
    } else {
      json[r'safety'] = null;
    }
    if (this.source_ != null) {
      json[r'source'] = this.source_;
    } else {
      json[r'source'] = null;
    }
    if (this.answeredAt != null) {
      json[r'answeredAt'] = this.answeredAt!.toUtc().toIso8601String();
    } else {
      json[r'answeredAt'] = null;
    }
    return json;
  }

  /// Returns a new [WeeklyProgressSubmit] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WeeklyProgressSubmit? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'setId'), 'Required key "WeeklyProgressSubmit[setId]" is missing from JSON.');
        assert(json[r'setId'] != null, 'Required key "WeeklyProgressSubmit[setId]" has a null value in JSON.');
        assert(json.containsKey(r'answers'), 'Required key "WeeklyProgressSubmit[answers]" is missing from JSON.');
        assert(json[r'answers'] != null, 'Required key "WeeklyProgressSubmit[answers]" has a null value in JSON.');
        return true;
      }());

      return WeeklyProgressSubmit(
        setId: mapValueOfType<String>(json, r'setId')!,
        answers: WpScores.fromJson(json[r'answers'])!,
        sleepDetail: WeeklyProgressSubmitSleepDetailEnum.fromJson(json[r'sleepDetail']),
        safety: WeeklyProgressSubmitSafetyEnum.fromJson(json[r'safety']),
        source_: WeeklyProgressSubmitSource_Enum.fromJson(json[r'source']),
        answeredAt: mapDateTime(json, r'answeredAt', r''),
      );
    }
    return null;
  }

  static List<WeeklyProgressSubmit> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressSubmit>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressSubmit.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WeeklyProgressSubmit> mapFromJson(dynamic json) {
    final map = <String, WeeklyProgressSubmit>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WeeklyProgressSubmit.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WeeklyProgressSubmit-objects as value to a dart map
  static Map<String, List<WeeklyProgressSubmit>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<WeeklyProgressSubmit>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WeeklyProgressSubmit.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'setId',
    'answers',
  };
}


enum WeeklyProgressSubmitSleepDetailEnum {
  tooLittle._(r'too_little'),
  tooMuch._(r'too_much'),
  broken._(r'broken'),
  ;

  /// Instantiate a new enum with the provided value.
  const WeeklyProgressSubmitSleepDetailEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [WeeklyProgressSubmitSleepDetailEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static WeeklyProgressSubmitSleepDetailEnum? fromJson(dynamic value) => WeeklyProgressSubmitSleepDetailEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [WeeklyProgressSubmitSleepDetailEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<WeeklyProgressSubmitSleepDetailEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressSubmitSleepDetailEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressSubmitSleepDetailEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [WeeklyProgressSubmitSleepDetailEnum] to String,
/// and [decode] dynamic data back to [WeeklyProgressSubmitSleepDetailEnum].
class WeeklyProgressSubmitSleepDetailEnumTypeTransformer {
  factory WeeklyProgressSubmitSleepDetailEnumTypeTransformer() => _instance ??= const WeeklyProgressSubmitSleepDetailEnumTypeTransformer._();

  const WeeklyProgressSubmitSleepDetailEnumTypeTransformer._();

  String encode(WeeklyProgressSubmitSleepDetailEnum data) => data._value;

  /// Returns the instance of [WeeklyProgressSubmitSleepDetailEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  WeeklyProgressSubmitSleepDetailEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is WeeklyProgressSubmitSleepDetailEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'too_little': return WeeklyProgressSubmitSleepDetailEnum.tooLittle;
        case r'too_much': return WeeklyProgressSubmitSleepDetailEnum.tooMuch;
        case r'broken': return WeeklyProgressSubmitSleepDetailEnum.broken;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static WeeklyProgressSubmitSleepDetailEnumTypeTransformer? _instance;
}



enum WeeklyProgressSubmitSafetyEnum {
  no._(r'no'),
  yes._(r'yes'),
  declined._(r'declined'),
  ;

  /// Instantiate a new enum with the provided value.
  const WeeklyProgressSubmitSafetyEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [WeeklyProgressSubmitSafetyEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static WeeklyProgressSubmitSafetyEnum? fromJson(dynamic value) => WeeklyProgressSubmitSafetyEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [WeeklyProgressSubmitSafetyEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<WeeklyProgressSubmitSafetyEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressSubmitSafetyEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressSubmitSafetyEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [WeeklyProgressSubmitSafetyEnum] to String,
/// and [decode] dynamic data back to [WeeklyProgressSubmitSafetyEnum].
class WeeklyProgressSubmitSafetyEnumTypeTransformer {
  factory WeeklyProgressSubmitSafetyEnumTypeTransformer() => _instance ??= const WeeklyProgressSubmitSafetyEnumTypeTransformer._();

  const WeeklyProgressSubmitSafetyEnumTypeTransformer._();

  String encode(WeeklyProgressSubmitSafetyEnum data) => data._value;

  /// Returns the instance of [WeeklyProgressSubmitSafetyEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  WeeklyProgressSubmitSafetyEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is WeeklyProgressSubmitSafetyEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'no': return WeeklyProgressSubmitSafetyEnum.no;
        case r'yes': return WeeklyProgressSubmitSafetyEnum.yes;
        case r'declined': return WeeklyProgressSubmitSafetyEnum.declined;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static WeeklyProgressSubmitSafetyEnumTypeTransformer? _instance;
}



enum WeeklyProgressSubmitSource_Enum {
  mobile._(r'mobile'),
  web._(r'web'),
  ;

  /// Instantiate a new enum with the provided value.
  const WeeklyProgressSubmitSource_Enum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [WeeklyProgressSubmitSource_Enum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static WeeklyProgressSubmitSource_Enum? fromJson(dynamic value) => WeeklyProgressSubmitSource_EnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [WeeklyProgressSubmitSource_Enum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<WeeklyProgressSubmitSource_Enum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressSubmitSource_Enum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressSubmitSource_Enum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [WeeklyProgressSubmitSource_Enum] to String,
/// and [decode] dynamic data back to [WeeklyProgressSubmitSource_Enum].
class WeeklyProgressSubmitSource_EnumTypeTransformer {
  factory WeeklyProgressSubmitSource_EnumTypeTransformer() => _instance ??= const WeeklyProgressSubmitSource_EnumTypeTransformer._();

  const WeeklyProgressSubmitSource_EnumTypeTransformer._();

  String encode(WeeklyProgressSubmitSource_Enum data) => data._value;

  /// Returns the instance of [WeeklyProgressSubmitSource_Enum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  WeeklyProgressSubmitSource_Enum? decode(dynamic data, {bool allowNull = true}) {
    if (data is WeeklyProgressSubmitSource_Enum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'mobile': return WeeklyProgressSubmitSource_Enum.mobile;
        case r'web': return WeeklyProgressSubmitSource_Enum.web;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static WeeklyProgressSubmitSource_EnumTypeTransformer? _instance;
}


