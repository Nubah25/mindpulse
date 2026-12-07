//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PatientProfile {
  /// Returns a new [PatientProfile] instance.
  PatientProfile({
    required this.userId,
    required this.displayName,
    this.age,
    this.occupation,
    this.bedtime,
    this.wakeTime,
    this.usualSleepHours,
    required this.timezone,
    required this.country,
    required this.language,
    this.onboardedAt,
  });

  String userId;

  /// Full name
  String displayName;

  int? age;

  String? occupation;

  String? bedtime;

  String? wakeTime;

  /// Derived from bedtime → wake time
  num? usualSleepHours;

  String timezone;

  String country;

  PatientProfileLanguageEnum language;

  DateTime? onboardedAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PatientProfile &&
    other.userId == userId &&
    other.displayName == displayName &&
    other.age == age &&
    other.occupation == occupation &&
    other.bedtime == bedtime &&
    other.wakeTime == wakeTime &&
    other.usualSleepHours == usualSleepHours &&
    other.timezone == timezone &&
    other.country == country &&
    other.language == language &&
    other.onboardedAt == onboardedAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (userId.hashCode) +
    (displayName.hashCode) +
    (age == null ? 0 : age!.hashCode) +
    (occupation == null ? 0 : occupation!.hashCode) +
    (bedtime == null ? 0 : bedtime!.hashCode) +
    (wakeTime == null ? 0 : wakeTime!.hashCode) +
    (usualSleepHours == null ? 0 : usualSleepHours!.hashCode) +
    (timezone.hashCode) +
    (country.hashCode) +
    (language.hashCode) +
    (onboardedAt == null ? 0 : onboardedAt!.hashCode);

  @override
  String toString() => 'PatientProfile[userId=$userId, displayName=$displayName, age=$age, occupation=$occupation, bedtime=$bedtime, wakeTime=$wakeTime, usualSleepHours=$usualSleepHours, timezone=$timezone, country=$country, language=$language, onboardedAt=$onboardedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'userId'] = this.userId;
      json[r'displayName'] = this.displayName;
    if (this.age != null) {
      json[r'age'] = this.age;
    } else {
      json[r'age'] = null;
    }
    if (this.occupation != null) {
      json[r'occupation'] = this.occupation;
    } else {
      json[r'occupation'] = null;
    }
    if (this.bedtime != null) {
      json[r'bedtime'] = this.bedtime;
    } else {
      json[r'bedtime'] = null;
    }
    if (this.wakeTime != null) {
      json[r'wakeTime'] = this.wakeTime;
    } else {
      json[r'wakeTime'] = null;
    }
    if (this.usualSleepHours != null) {
      json[r'usualSleepHours'] = this.usualSleepHours;
    } else {
      json[r'usualSleepHours'] = null;
    }
      json[r'timezone'] = this.timezone;
      json[r'country'] = this.country;
      json[r'language'] = this.language;
    if (this.onboardedAt != null) {
      json[r'onboardedAt'] = this.onboardedAt!.toUtc().toIso8601String();
    } else {
      json[r'onboardedAt'] = null;
    }
    return json;
  }

  /// Returns a new [PatientProfile] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PatientProfile? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'userId'), 'Required key "PatientProfile[userId]" is missing from JSON.');
        assert(json[r'userId'] != null, 'Required key "PatientProfile[userId]" has a null value in JSON.');
        assert(json.containsKey(r'displayName'), 'Required key "PatientProfile[displayName]" is missing from JSON.');
        assert(json[r'displayName'] != null, 'Required key "PatientProfile[displayName]" has a null value in JSON.');
        assert(json.containsKey(r'timezone'), 'Required key "PatientProfile[timezone]" is missing from JSON.');
        assert(json[r'timezone'] != null, 'Required key "PatientProfile[timezone]" has a null value in JSON.');
        assert(json.containsKey(r'country'), 'Required key "PatientProfile[country]" is missing from JSON.');
        assert(json[r'country'] != null, 'Required key "PatientProfile[country]" has a null value in JSON.');
        assert(json.containsKey(r'language'), 'Required key "PatientProfile[language]" is missing from JSON.');
        assert(json[r'language'] != null, 'Required key "PatientProfile[language]" has a null value in JSON.');
        return true;
      }());

      return PatientProfile(
        userId: mapValueOfType<String>(json, r'userId')!,
        displayName: mapValueOfType<String>(json, r'displayName')!,
        age: mapValueOfType<int>(json, r'age'),
        occupation: mapValueOfType<String>(json, r'occupation'),
        bedtime: mapValueOfType<String>(json, r'bedtime'),
        wakeTime: mapValueOfType<String>(json, r'wakeTime'),
        usualSleepHours: json[r'usualSleepHours'] == null
            ? null
            : num.parse('${json[r'usualSleepHours']}'),
        timezone: mapValueOfType<String>(json, r'timezone')!,
        country: mapValueOfType<String>(json, r'country')!,
        language: PatientProfileLanguageEnum.fromJson(json[r'language'])!,
        onboardedAt: mapDateTime(json, r'onboardedAt', r''),
      );
    }
    return null;
  }

  static List<PatientProfile> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PatientProfile>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PatientProfile.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PatientProfile> mapFromJson(dynamic json) {
    final map = <String, PatientProfile>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PatientProfile.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PatientProfile-objects as value to a dart map
  static Map<String, List<PatientProfile>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PatientProfile>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PatientProfile.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'userId',
    'displayName',
    'timezone',
    'country',
    'language',
  };
}


enum PatientProfileLanguageEnum {
  en._(r'en'),
  bn._(r'bn'),
  ;

  /// Instantiate a new enum with the provided value.
  const PatientProfileLanguageEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [PatientProfileLanguageEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static PatientProfileLanguageEnum? fromJson(dynamic value) => PatientProfileLanguageEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [PatientProfileLanguageEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<PatientProfileLanguageEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PatientProfileLanguageEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PatientProfileLanguageEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [PatientProfileLanguageEnum] to String,
/// and [decode] dynamic data back to [PatientProfileLanguageEnum].
class PatientProfileLanguageEnumTypeTransformer {
  factory PatientProfileLanguageEnumTypeTransformer() => _instance ??= const PatientProfileLanguageEnumTypeTransformer._();

  const PatientProfileLanguageEnumTypeTransformer._();

  String encode(PatientProfileLanguageEnum data) => data._value;

  /// Returns the instance of [PatientProfileLanguageEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  PatientProfileLanguageEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is PatientProfileLanguageEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'en': return PatientProfileLanguageEnum.en;
        case r'bn': return PatientProfileLanguageEnum.bn;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static PatientProfileLanguageEnumTypeTransformer? _instance;
}


