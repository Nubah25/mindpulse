//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WeeklyProgressRecord {
  /// Returns a new [WeeklyProgressRecord] instance.
  WeeklyProgressRecord({
    required this.id,
    required this.submittedAt,
    this.scoringKey,
    required this.total,
    required this.band,
    this.coreMoodScore,
    required this.scores,
    required this.trend,
    this.flags = const [],
    this.sleepChip,
    this.safetyAnswer,
    this.nextStep,
  });

  String id;

  DateTime submittedAt;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? scoringKey;

  /// MindPulse's own tracking score, 0–15 (not a diagnostic score)
  num total;

  WeeklyProgressRecordBandEnum band;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  int? coreMoodScore;

  WpScores scores;

  WeeklyProgressRecordTrendEnum trend;

  List<WeeklyProgressRecordFlagsEnum> flags;

  String? sleepChip;

  String? safetyAnswer;

  WeeklyProgressRecordNextStepEnum? nextStep;

  @override
  bool operator ==(Object other) => identical(this, other) || other is WeeklyProgressRecord &&
    other.id == id &&
    other.submittedAt == submittedAt &&
    other.scoringKey == scoringKey &&
    other.total == total &&
    other.band == band &&
    other.coreMoodScore == coreMoodScore &&
    other.scores == scores &&
    other.trend == trend &&
    _deepEquality.equals(other.flags, flags) &&
    other.sleepChip == sleepChip &&
    other.safetyAnswer == safetyAnswer &&
    other.nextStep == nextStep;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (submittedAt.hashCode) +
    (scoringKey == null ? 0 : scoringKey!.hashCode) +
    (total.hashCode) +
    (band.hashCode) +
    (coreMoodScore == null ? 0 : coreMoodScore!.hashCode) +
    (scores.hashCode) +
    (trend.hashCode) +
    (flags.hashCode) +
    (sleepChip == null ? 0 : sleepChip!.hashCode) +
    (safetyAnswer == null ? 0 : safetyAnswer!.hashCode) +
    (nextStep == null ? 0 : nextStep!.hashCode);

  @override
  String toString() => 'WeeklyProgressRecord[id=$id, submittedAt=$submittedAt, scoringKey=$scoringKey, total=$total, band=$band, coreMoodScore=$coreMoodScore, scores=$scores, trend=$trend, flags=$flags, sleepChip=$sleepChip, safetyAnswer=$safetyAnswer, nextStep=$nextStep]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'submittedAt'] = this.submittedAt.toUtc().toIso8601String();
    if (this.scoringKey != null) {
      json[r'scoringKey'] = this.scoringKey;
    } else {
      json[r'scoringKey'] = null;
    }
      json[r'total'] = this.total;
      json[r'band'] = this.band;
    if (this.coreMoodScore != null) {
      json[r'coreMoodScore'] = this.coreMoodScore;
    } else {
      json[r'coreMoodScore'] = null;
    }
      json[r'scores'] = this.scores;
      json[r'trend'] = this.trend;
      json[r'flags'] = this.flags;
    if (this.sleepChip != null) {
      json[r'sleepChip'] = this.sleepChip;
    } else {
      json[r'sleepChip'] = null;
    }
    if (this.safetyAnswer != null) {
      json[r'safetyAnswer'] = this.safetyAnswer;
    } else {
      json[r'safetyAnswer'] = null;
    }
    if (this.nextStep != null) {
      json[r'nextStep'] = this.nextStep;
    } else {
      json[r'nextStep'] = null;
    }
    return json;
  }

  /// Returns a new [WeeklyProgressRecord] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WeeklyProgressRecord? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "WeeklyProgressRecord[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "WeeklyProgressRecord[id]" has a null value in JSON.');
        assert(json.containsKey(r'submittedAt'), 'Required key "WeeklyProgressRecord[submittedAt]" is missing from JSON.');
        assert(json[r'submittedAt'] != null, 'Required key "WeeklyProgressRecord[submittedAt]" has a null value in JSON.');
        assert(json.containsKey(r'total'), 'Required key "WeeklyProgressRecord[total]" is missing from JSON.');
        assert(json[r'total'] != null, 'Required key "WeeklyProgressRecord[total]" has a null value in JSON.');
        assert(json.containsKey(r'band'), 'Required key "WeeklyProgressRecord[band]" is missing from JSON.');
        assert(json[r'band'] != null, 'Required key "WeeklyProgressRecord[band]" has a null value in JSON.');
        assert(json.containsKey(r'scores'), 'Required key "WeeklyProgressRecord[scores]" is missing from JSON.');
        assert(json[r'scores'] != null, 'Required key "WeeklyProgressRecord[scores]" has a null value in JSON.');
        assert(json.containsKey(r'trend'), 'Required key "WeeklyProgressRecord[trend]" is missing from JSON.');
        assert(json[r'trend'] != null, 'Required key "WeeklyProgressRecord[trend]" has a null value in JSON.');
        assert(json.containsKey(r'flags'), 'Required key "WeeklyProgressRecord[flags]" is missing from JSON.');
        assert(json[r'flags'] != null, 'Required key "WeeklyProgressRecord[flags]" has a null value in JSON.');
        return true;
      }());

      return WeeklyProgressRecord(
        id: mapValueOfType<String>(json, r'id')!,
        submittedAt: mapDateTime(json, r'submittedAt', r'')!,
        scoringKey: mapValueOfType<String>(json, r'scoringKey'),
        total: num.parse('${json[r'total']}'),
        band: WeeklyProgressRecordBandEnum.fromJson(json[r'band'])!,
        coreMoodScore: mapValueOfType<int>(json, r'coreMoodScore'),
        scores: WpScores.fromJson(json[r'scores'])!,
        trend: WeeklyProgressRecordTrendEnum.fromJson(json[r'trend'])!,
        flags: WeeklyProgressRecordFlagsEnum.listFromJson(json[r'flags']),
        sleepChip: mapValueOfType<String>(json, r'sleepChip'),
        safetyAnswer: mapValueOfType<String>(json, r'safetyAnswer'),
        nextStep: WeeklyProgressRecordNextStepEnum.fromJson(json[r'nextStep']),
      );
    }
    return null;
  }

  static List<WeeklyProgressRecord> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressRecord>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressRecord.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WeeklyProgressRecord> mapFromJson(dynamic json) {
    final map = <String, WeeklyProgressRecord>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WeeklyProgressRecord.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WeeklyProgressRecord-objects as value to a dart map
  static Map<String, List<WeeklyProgressRecord>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<WeeklyProgressRecord>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WeeklyProgressRecord.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'submittedAt',
    'total',
    'band',
    'scores',
    'trend',
    'flags',
  };
}


enum WeeklyProgressRecordBandEnum {
  low._(r'low'),
  moderate._(r'moderate'),
  high._(r'high'),
  ;

  /// Instantiate a new enum with the provided value.
  const WeeklyProgressRecordBandEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [WeeklyProgressRecordBandEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static WeeklyProgressRecordBandEnum? fromJson(dynamic value) => WeeklyProgressRecordBandEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [WeeklyProgressRecordBandEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<WeeklyProgressRecordBandEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressRecordBandEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressRecordBandEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [WeeklyProgressRecordBandEnum] to String,
/// and [decode] dynamic data back to [WeeklyProgressRecordBandEnum].
class WeeklyProgressRecordBandEnumTypeTransformer {
  factory WeeklyProgressRecordBandEnumTypeTransformer() => _instance ??= const WeeklyProgressRecordBandEnumTypeTransformer._();

  const WeeklyProgressRecordBandEnumTypeTransformer._();

  String encode(WeeklyProgressRecordBandEnum data) => data._value;

  /// Returns the instance of [WeeklyProgressRecordBandEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  WeeklyProgressRecordBandEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is WeeklyProgressRecordBandEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'low': return WeeklyProgressRecordBandEnum.low;
        case r'moderate': return WeeklyProgressRecordBandEnum.moderate;
        case r'high': return WeeklyProgressRecordBandEnum.high;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static WeeklyProgressRecordBandEnumTypeTransformer? _instance;
}



enum WeeklyProgressRecordTrendEnum {
  improving._(r'improving'),
  stable._(r'stable'),
  worsening._(r'worsening'),
  firstWeek._(r'first_week'),
  welcomeBack._(r'welcome_back'),
  ;

  /// Instantiate a new enum with the provided value.
  const WeeklyProgressRecordTrendEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [WeeklyProgressRecordTrendEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static WeeklyProgressRecordTrendEnum? fromJson(dynamic value) => WeeklyProgressRecordTrendEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [WeeklyProgressRecordTrendEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<WeeklyProgressRecordTrendEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressRecordTrendEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressRecordTrendEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [WeeklyProgressRecordTrendEnum] to String,
/// and [decode] dynamic data back to [WeeklyProgressRecordTrendEnum].
class WeeklyProgressRecordTrendEnumTypeTransformer {
  factory WeeklyProgressRecordTrendEnumTypeTransformer() => _instance ??= const WeeklyProgressRecordTrendEnumTypeTransformer._();

  const WeeklyProgressRecordTrendEnumTypeTransformer._();

  String encode(WeeklyProgressRecordTrendEnum data) => data._value;

  /// Returns the instance of [WeeklyProgressRecordTrendEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  WeeklyProgressRecordTrendEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is WeeklyProgressRecordTrendEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'improving': return WeeklyProgressRecordTrendEnum.improving;
        case r'stable': return WeeklyProgressRecordTrendEnum.stable;
        case r'worsening': return WeeklyProgressRecordTrendEnum.worsening;
        case r'first_week': return WeeklyProgressRecordTrendEnum.firstWeek;
        case r'welcome_back': return WeeklyProgressRecordTrendEnum.welcomeBack;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static WeeklyProgressRecordTrendEnumTypeTransformer? _instance;
}



enum WeeklyProgressRecordFlagsEnum {
  coreMoodSigns._(r'core_mood_signs'),
  persistentLowMood._(r'persistent_low_mood'),
  sleepChangePattern._(r'sleep_change_pattern'),
  energyFunctionPattern._(r'energy_function_pattern'),
  sustainedHigh._(r'sustained_high'),
  worseningStreak._(r'worsening_streak'),
  ;

  /// Instantiate a new enum with the provided value.
  const WeeklyProgressRecordFlagsEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [WeeklyProgressRecordFlagsEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static WeeklyProgressRecordFlagsEnum? fromJson(dynamic value) => WeeklyProgressRecordFlagsEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [WeeklyProgressRecordFlagsEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<WeeklyProgressRecordFlagsEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressRecordFlagsEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressRecordFlagsEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [WeeklyProgressRecordFlagsEnum] to String,
/// and [decode] dynamic data back to [WeeklyProgressRecordFlagsEnum].
class WeeklyProgressRecordFlagsEnumTypeTransformer {
  factory WeeklyProgressRecordFlagsEnumTypeTransformer() => _instance ??= const WeeklyProgressRecordFlagsEnumTypeTransformer._();

  const WeeklyProgressRecordFlagsEnumTypeTransformer._();

  String encode(WeeklyProgressRecordFlagsEnum data) => data._value;

  /// Returns the instance of [WeeklyProgressRecordFlagsEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  WeeklyProgressRecordFlagsEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is WeeklyProgressRecordFlagsEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'core_mood_signs': return WeeklyProgressRecordFlagsEnum.coreMoodSigns;
        case r'persistent_low_mood': return WeeklyProgressRecordFlagsEnum.persistentLowMood;
        case r'sleep_change_pattern': return WeeklyProgressRecordFlagsEnum.sleepChangePattern;
        case r'energy_function_pattern': return WeeklyProgressRecordFlagsEnum.energyFunctionPattern;
        case r'sustained_high': return WeeklyProgressRecordFlagsEnum.sustainedHigh;
        case r'worsening_streak': return WeeklyProgressRecordFlagsEnum.worseningStreak;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static WeeklyProgressRecordFlagsEnumTypeTransformer? _instance;
}



enum WeeklyProgressRecordNextStepEnum {
  encourage._(r'encourage'),
  extraSupport._(r'extra_support'),
  professional._(r'professional'),
  ;

  /// Instantiate a new enum with the provided value.
  const WeeklyProgressRecordNextStepEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [WeeklyProgressRecordNextStepEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static WeeklyProgressRecordNextStepEnum? fromJson(dynamic value) => WeeklyProgressRecordNextStepEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [WeeklyProgressRecordNextStepEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<WeeklyProgressRecordNextStepEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressRecordNextStepEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressRecordNextStepEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [WeeklyProgressRecordNextStepEnum] to String,
/// and [decode] dynamic data back to [WeeklyProgressRecordNextStepEnum].
class WeeklyProgressRecordNextStepEnumTypeTransformer {
  factory WeeklyProgressRecordNextStepEnumTypeTransformer() => _instance ??= const WeeklyProgressRecordNextStepEnumTypeTransformer._();

  const WeeklyProgressRecordNextStepEnumTypeTransformer._();

  String encode(WeeklyProgressRecordNextStepEnum data) => data._value;

  /// Returns the instance of [WeeklyProgressRecordNextStepEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  WeeklyProgressRecordNextStepEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is WeeklyProgressRecordNextStepEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'encourage': return WeeklyProgressRecordNextStepEnum.encourage;
        case r'extra_support': return WeeklyProgressRecordNextStepEnum.extraSupport;
        case r'professional': return WeeklyProgressRecordNextStepEnum.professional;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static WeeklyProgressRecordNextStepEnumTypeTransformer? _instance;
}


