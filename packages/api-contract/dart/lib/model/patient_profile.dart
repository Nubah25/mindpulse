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
    this.usualSleepHours,
    this.supportPersonNote,
    this.priorDiagnosis,
    this.helpGoals = const [],
    this.preferredGames = const [],
    this.reminderTime,
    required this.timezone,
    required this.country,
    required this.language,
    required this.consentStoreVoice,
    required this.consentShareCounsel,
    required this.consentAnalytics,
    this.onboardedAt,
  });

  String userId;

  String displayName;

  int? age;

  PatientProfileOccupationEnum? occupation;

  num? usualSleepHours;

  String? supportPersonNote;

  PatientProfilePriorDiagnosisEnum? priorDiagnosis;

  List<String> helpGoals;

  List<String> preferredGames;

  String? reminderTime;

  String timezone;

  String country;

  PatientProfileLanguageEnum language;

  bool consentStoreVoice;

  bool consentShareCounsel;

  bool consentAnalytics;

  DateTime? onboardedAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PatientProfile &&
    other.userId == userId &&
    other.displayName == displayName &&
    other.age == age &&
    other.occupation == occupation &&
    other.usualSleepHours == usualSleepHours &&
    other.supportPersonNote == supportPersonNote &&
    other.priorDiagnosis == priorDiagnosis &&
    _deepEquality.equals(other.helpGoals, helpGoals) &&
    _deepEquality.equals(other.preferredGames, preferredGames) &&
    other.reminderTime == reminderTime &&
    other.timezone == timezone &&
    other.country == country &&
    other.language == language &&
    other.consentStoreVoice == consentStoreVoice &&
    other.consentShareCounsel == consentShareCounsel &&
    other.consentAnalytics == consentAnalytics &&
    other.onboardedAt == onboardedAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (userId.hashCode) +
    (displayName.hashCode) +
    (age == null ? 0 : age!.hashCode) +
    (occupation == null ? 0 : occupation!.hashCode) +
    (usualSleepHours == null ? 0 : usualSleepHours!.hashCode) +
    (supportPersonNote == null ? 0 : supportPersonNote!.hashCode) +
    (priorDiagnosis == null ? 0 : priorDiagnosis!.hashCode) +
    (helpGoals.hashCode) +
    (preferredGames.hashCode) +
    (reminderTime == null ? 0 : reminderTime!.hashCode) +
    (timezone.hashCode) +
    (country.hashCode) +
    (language.hashCode) +
    (consentStoreVoice.hashCode) +
    (consentShareCounsel.hashCode) +
    (consentAnalytics.hashCode) +
    (onboardedAt == null ? 0 : onboardedAt!.hashCode);

  @override
  String toString() => 'PatientProfile[userId=$userId, displayName=$displayName, age=$age, occupation=$occupation, usualSleepHours=$usualSleepHours, supportPersonNote=$supportPersonNote, priorDiagnosis=$priorDiagnosis, helpGoals=$helpGoals, preferredGames=$preferredGames, reminderTime=$reminderTime, timezone=$timezone, country=$country, language=$language, consentStoreVoice=$consentStoreVoice, consentShareCounsel=$consentShareCounsel, consentAnalytics=$consentAnalytics, onboardedAt=$onboardedAt]';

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
    if (this.usualSleepHours != null) {
      json[r'usualSleepHours'] = this.usualSleepHours;
    } else {
      json[r'usualSleepHours'] = null;
    }
    if (this.supportPersonNote != null) {
      json[r'supportPersonNote'] = this.supportPersonNote;
    } else {
      json[r'supportPersonNote'] = null;
    }
    if (this.priorDiagnosis != null) {
      json[r'priorDiagnosis'] = this.priorDiagnosis;
    } else {
      json[r'priorDiagnosis'] = null;
    }
      json[r'helpGoals'] = this.helpGoals;
      json[r'preferredGames'] = this.preferredGames;
    if (this.reminderTime != null) {
      json[r'reminderTime'] = this.reminderTime;
    } else {
      json[r'reminderTime'] = null;
    }
      json[r'timezone'] = this.timezone;
      json[r'country'] = this.country;
      json[r'language'] = this.language;
      json[r'consentStoreVoice'] = this.consentStoreVoice;
      json[r'consentShareCounsel'] = this.consentShareCounsel;
      json[r'consentAnalytics'] = this.consentAnalytics;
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
        assert(json.containsKey(r'helpGoals'), 'Required key "PatientProfile[helpGoals]" is missing from JSON.');
        assert(json[r'helpGoals'] != null, 'Required key "PatientProfile[helpGoals]" has a null value in JSON.');
        assert(json.containsKey(r'preferredGames'), 'Required key "PatientProfile[preferredGames]" is missing from JSON.');
        assert(json[r'preferredGames'] != null, 'Required key "PatientProfile[preferredGames]" has a null value in JSON.');
        assert(json.containsKey(r'timezone'), 'Required key "PatientProfile[timezone]" is missing from JSON.');
        assert(json[r'timezone'] != null, 'Required key "PatientProfile[timezone]" has a null value in JSON.');
        assert(json.containsKey(r'country'), 'Required key "PatientProfile[country]" is missing from JSON.');
        assert(json[r'country'] != null, 'Required key "PatientProfile[country]" has a null value in JSON.');
        assert(json.containsKey(r'language'), 'Required key "PatientProfile[language]" is missing from JSON.');
        assert(json[r'language'] != null, 'Required key "PatientProfile[language]" has a null value in JSON.');
        assert(json.containsKey(r'consentStoreVoice'), 'Required key "PatientProfile[consentStoreVoice]" is missing from JSON.');
        assert(json[r'consentStoreVoice'] != null, 'Required key "PatientProfile[consentStoreVoice]" has a null value in JSON.');
        assert(json.containsKey(r'consentShareCounsel'), 'Required key "PatientProfile[consentShareCounsel]" is missing from JSON.');
        assert(json[r'consentShareCounsel'] != null, 'Required key "PatientProfile[consentShareCounsel]" has a null value in JSON.');
        assert(json.containsKey(r'consentAnalytics'), 'Required key "PatientProfile[consentAnalytics]" is missing from JSON.');
        assert(json[r'consentAnalytics'] != null, 'Required key "PatientProfile[consentAnalytics]" has a null value in JSON.');
        return true;
      }());

      return PatientProfile(
        userId: mapValueOfType<String>(json, r'userId')!,
        displayName: mapValueOfType<String>(json, r'displayName')!,
        age: mapValueOfType<int>(json, r'age'),
        occupation: PatientProfileOccupationEnum.fromJson(json[r'occupation']),
        usualSleepHours: json[r'usualSleepHours'] == null
            ? null
            : num.parse('${json[r'usualSleepHours']}'),
        supportPersonNote: mapValueOfType<String>(json, r'supportPersonNote'),
        priorDiagnosis: PatientProfilePriorDiagnosisEnum.fromJson(json[r'priorDiagnosis']),
        helpGoals: json[r'helpGoals'] is Iterable
            ? (json[r'helpGoals'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        preferredGames: json[r'preferredGames'] is Iterable
            ? (json[r'preferredGames'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        reminderTime: mapValueOfType<String>(json, r'reminderTime'),
        timezone: mapValueOfType<String>(json, r'timezone')!,
        country: mapValueOfType<String>(json, r'country')!,
        language: PatientProfileLanguageEnum.fromJson(json[r'language'])!,
        consentStoreVoice: mapValueOfType<bool>(json, r'consentStoreVoice')!,
        consentShareCounsel: mapValueOfType<bool>(json, r'consentShareCounsel')!,
        consentAnalytics: mapValueOfType<bool>(json, r'consentAnalytics')!,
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
    'helpGoals',
    'preferredGames',
    'timezone',
    'country',
    'language',
    'consentStoreVoice',
    'consentShareCounsel',
    'consentAnalytics',
  };
}


enum PatientProfileOccupationEnum {
  student._(r'student'),
  work._(r'work'),
  other._(r'other'),
  ;

  /// Instantiate a new enum with the provided value.
  const PatientProfileOccupationEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [PatientProfileOccupationEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static PatientProfileOccupationEnum? fromJson(dynamic value) => PatientProfileOccupationEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [PatientProfileOccupationEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<PatientProfileOccupationEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PatientProfileOccupationEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PatientProfileOccupationEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [PatientProfileOccupationEnum] to String,
/// and [decode] dynamic data back to [PatientProfileOccupationEnum].
class PatientProfileOccupationEnumTypeTransformer {
  factory PatientProfileOccupationEnumTypeTransformer() => _instance ??= const PatientProfileOccupationEnumTypeTransformer._();

  const PatientProfileOccupationEnumTypeTransformer._();

  String encode(PatientProfileOccupationEnum data) => data._value;

  /// Returns the instance of [PatientProfileOccupationEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  PatientProfileOccupationEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is PatientProfileOccupationEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'student': return PatientProfileOccupationEnum.student;
        case r'work': return PatientProfileOccupationEnum.work;
        case r'other': return PatientProfileOccupationEnum.other;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static PatientProfileOccupationEnumTypeTransformer? _instance;
}



enum PatientProfilePriorDiagnosisEnum {
  true_._(r'true'),
  false_._(r'false'),
  preferNot._(r'prefer_not'),
  ;

  /// Instantiate a new enum with the provided value.
  const PatientProfilePriorDiagnosisEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [PatientProfilePriorDiagnosisEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static PatientProfilePriorDiagnosisEnum? fromJson(dynamic value) => PatientProfilePriorDiagnosisEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [PatientProfilePriorDiagnosisEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<PatientProfilePriorDiagnosisEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PatientProfilePriorDiagnosisEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PatientProfilePriorDiagnosisEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [PatientProfilePriorDiagnosisEnum] to String,
/// and [decode] dynamic data back to [PatientProfilePriorDiagnosisEnum].
class PatientProfilePriorDiagnosisEnumTypeTransformer {
  factory PatientProfilePriorDiagnosisEnumTypeTransformer() => _instance ??= const PatientProfilePriorDiagnosisEnumTypeTransformer._();

  const PatientProfilePriorDiagnosisEnumTypeTransformer._();

  String encode(PatientProfilePriorDiagnosisEnum data) => data._value;

  /// Returns the instance of [PatientProfilePriorDiagnosisEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  PatientProfilePriorDiagnosisEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is PatientProfilePriorDiagnosisEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'true': return PatientProfilePriorDiagnosisEnum.true_;
        case r'false': return PatientProfilePriorDiagnosisEnum.false_;
        case r'prefer_not': return PatientProfilePriorDiagnosisEnum.preferNot;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static PatientProfilePriorDiagnosisEnumTypeTransformer? _instance;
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


