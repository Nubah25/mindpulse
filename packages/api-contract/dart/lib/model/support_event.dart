//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SupportEvent {
  /// Returns a new [SupportEvent] instance.
  SupportEvent({
    required this.id,
    required this.trigger,
    required this.level,
    this.createdAt,
    this.shownAt,
  });

  String id;

  SupportEventTriggerEnum trigger;

  SupportEventLevelEnum level;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  DateTime? createdAt;

  DateTime? shownAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SupportEvent &&
    other.id == id &&
    other.trigger == trigger &&
    other.level == level &&
    other.createdAt == createdAt &&
    other.shownAt == shownAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (trigger.hashCode) +
    (level.hashCode) +
    (createdAt == null ? 0 : createdAt!.hashCode) +
    (shownAt == null ? 0 : shownAt!.hashCode);

  @override
  String toString() => 'SupportEvent[id=$id, trigger=$trigger, level=$level, createdAt=$createdAt, shownAt=$shownAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'trigger'] = this.trigger;
      json[r'level'] = this.level;
    if (this.createdAt != null) {
      json[r'createdAt'] = this.createdAt!.toUtc().toIso8601String();
    } else {
      json[r'createdAt'] = null;
    }
    if (this.shownAt != null) {
      json[r'shownAt'] = this.shownAt!.toUtc().toIso8601String();
    } else {
      json[r'shownAt'] = null;
    }
    return json;
  }

  /// Returns a new [SupportEvent] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SupportEvent? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "SupportEvent[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "SupportEvent[id]" has a null value in JSON.');
        assert(json.containsKey(r'trigger'), 'Required key "SupportEvent[trigger]" is missing from JSON.');
        assert(json[r'trigger'] != null, 'Required key "SupportEvent[trigger]" has a null value in JSON.');
        assert(json.containsKey(r'level'), 'Required key "SupportEvent[level]" is missing from JSON.');
        assert(json[r'level'] != null, 'Required key "SupportEvent[level]" has a null value in JSON.');
        return true;
      }());

      return SupportEvent(
        id: mapValueOfType<String>(json, r'id')!,
        trigger: SupportEventTriggerEnum.fromJson(json[r'trigger'])!,
        level: SupportEventLevelEnum.fromJson(json[r'level'])!,
        createdAt: mapDateTime(json, r'createdAt', r''),
        shownAt: mapDateTime(json, r'shownAt', r''),
      );
    }
    return null;
  }

  static List<SupportEvent> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SupportEvent>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SupportEvent.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SupportEvent> mapFromJson(dynamic json) {
    final map = <String, SupportEvent>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SupportEvent.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SupportEvent-objects as value to a dart map
  static Map<String, List<SupportEvent>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<SupportEvent>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SupportEvent.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'trigger',
    'level',
  };
}


enum SupportEventTriggerEnum {
  highDailyRisk._(r'high_daily_risk'),
  weeklyWorse._(r'weekly_worse'),
  weeklyQ5._(r'weekly_q5'),
  phq9Item9._(r'phq9_item9'),
  severeBaseline._(r'severe_baseline'),
  crisisWords._(r'crisis_words'),
  lateNightDistress._(r'late_night_distress'),
  weeklyProgressSafety._(r'weekly_progress_safety'),
  weeklyProgressPattern._(r'weekly_progress_pattern'),
  gameFrustration._(r'game_frustration'),
  voiceLowMood._(r'voice_low_mood'),
  ;

  /// Instantiate a new enum with the provided value.
  const SupportEventTriggerEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [SupportEventTriggerEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static SupportEventTriggerEnum? fromJson(dynamic value) => SupportEventTriggerEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [SupportEventTriggerEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<SupportEventTriggerEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SupportEventTriggerEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SupportEventTriggerEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [SupportEventTriggerEnum] to String,
/// and [decode] dynamic data back to [SupportEventTriggerEnum].
class SupportEventTriggerEnumTypeTransformer {
  factory SupportEventTriggerEnumTypeTransformer() => _instance ??= const SupportEventTriggerEnumTypeTransformer._();

  const SupportEventTriggerEnumTypeTransformer._();

  String encode(SupportEventTriggerEnum data) => data._value;

  /// Returns the instance of [SupportEventTriggerEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  SupportEventTriggerEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is SupportEventTriggerEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'high_daily_risk': return SupportEventTriggerEnum.highDailyRisk;
        case r'weekly_worse': return SupportEventTriggerEnum.weeklyWorse;
        case r'weekly_q5': return SupportEventTriggerEnum.weeklyQ5;
        case r'phq9_item9': return SupportEventTriggerEnum.phq9Item9;
        case r'severe_baseline': return SupportEventTriggerEnum.severeBaseline;
        case r'crisis_words': return SupportEventTriggerEnum.crisisWords;
        case r'late_night_distress': return SupportEventTriggerEnum.lateNightDistress;
        case r'weekly_progress_safety': return SupportEventTriggerEnum.weeklyProgressSafety;
        case r'weekly_progress_pattern': return SupportEventTriggerEnum.weeklyProgressPattern;
        case r'game_frustration': return SupportEventTriggerEnum.gameFrustration;
        case r'voice_low_mood': return SupportEventTriggerEnum.voiceLowMood;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static SupportEventTriggerEnumTypeTransformer? _instance;
}



enum SupportEventLevelEnum {
  comfort._(r'comfort'),
  extraSupport._(r'extra_support'),
  emergency._(r'emergency'),
  ;

  /// Instantiate a new enum with the provided value.
  const SupportEventLevelEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [SupportEventLevelEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static SupportEventLevelEnum? fromJson(dynamic value) => SupportEventLevelEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [SupportEventLevelEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<SupportEventLevelEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SupportEventLevelEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SupportEventLevelEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [SupportEventLevelEnum] to String,
/// and [decode] dynamic data back to [SupportEventLevelEnum].
class SupportEventLevelEnumTypeTransformer {
  factory SupportEventLevelEnumTypeTransformer() => _instance ??= const SupportEventLevelEnumTypeTransformer._();

  const SupportEventLevelEnumTypeTransformer._();

  String encode(SupportEventLevelEnum data) => data._value;

  /// Returns the instance of [SupportEventLevelEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  SupportEventLevelEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is SupportEventLevelEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'comfort': return SupportEventLevelEnum.comfort;
        case r'extra_support': return SupportEventLevelEnum.extraSupport;
        case r'emergency': return SupportEventLevelEnum.emergency;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static SupportEventLevelEnumTypeTransformer? _instance;
}


