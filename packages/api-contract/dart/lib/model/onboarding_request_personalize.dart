//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OnboardingRequestPersonalize {
  /// Returns a new [OnboardingRequestPersonalize] instance.
  OnboardingRequestPersonalize({
    this.helpGoals = const [],
    this.preferredGames = const [],
    required this.reminderTime,
    this.timezone,
    this.country,
    this.language,
    required this.emergencyContact,
  });

  List<OnboardingRequestPersonalizeHelpGoalsEnum> helpGoals;

  List<String> preferredGames;

  String reminderTime;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? timezone;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? country;

  OnboardingRequestPersonalizeLanguageEnum? language;

  OnboardingRequestPersonalizeEmergencyContact emergencyContact;

  @override
  bool operator ==(Object other) => identical(this, other) || other is OnboardingRequestPersonalize &&
    _deepEquality.equals(other.helpGoals, helpGoals) &&
    _deepEquality.equals(other.preferredGames, preferredGames) &&
    other.reminderTime == reminderTime &&
    other.timezone == timezone &&
    other.country == country &&
    other.language == language &&
    other.emergencyContact == emergencyContact;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (helpGoals.hashCode) +
    (preferredGames.hashCode) +
    (reminderTime.hashCode) +
    (timezone == null ? 0 : timezone!.hashCode) +
    (country == null ? 0 : country!.hashCode) +
    (language == null ? 0 : language!.hashCode) +
    (emergencyContact.hashCode);

  @override
  String toString() => 'OnboardingRequestPersonalize[helpGoals=$helpGoals, preferredGames=$preferredGames, reminderTime=$reminderTime, timezone=$timezone, country=$country, language=$language, emergencyContact=$emergencyContact]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'helpGoals'] = this.helpGoals;
      json[r'preferredGames'] = this.preferredGames;
      json[r'reminderTime'] = this.reminderTime;
    if (this.timezone != null) {
      json[r'timezone'] = this.timezone;
    } else {
      json[r'timezone'] = null;
    }
    if (this.country != null) {
      json[r'country'] = this.country;
    } else {
      json[r'country'] = null;
    }
    if (this.language != null) {
      json[r'language'] = this.language;
    } else {
      json[r'language'] = null;
    }
      json[r'emergencyContact'] = this.emergencyContact;
    return json;
  }

  /// Returns a new [OnboardingRequestPersonalize] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OnboardingRequestPersonalize? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'helpGoals'), 'Required key "OnboardingRequestPersonalize[helpGoals]" is missing from JSON.');
        assert(json[r'helpGoals'] != null, 'Required key "OnboardingRequestPersonalize[helpGoals]" has a null value in JSON.');
        assert(json.containsKey(r'preferredGames'), 'Required key "OnboardingRequestPersonalize[preferredGames]" is missing from JSON.');
        assert(json[r'preferredGames'] != null, 'Required key "OnboardingRequestPersonalize[preferredGames]" has a null value in JSON.');
        assert(json.containsKey(r'reminderTime'), 'Required key "OnboardingRequestPersonalize[reminderTime]" is missing from JSON.');
        assert(json[r'reminderTime'] != null, 'Required key "OnboardingRequestPersonalize[reminderTime]" has a null value in JSON.');
        assert(json.containsKey(r'emergencyContact'), 'Required key "OnboardingRequestPersonalize[emergencyContact]" is missing from JSON.');
        assert(json[r'emergencyContact'] != null, 'Required key "OnboardingRequestPersonalize[emergencyContact]" has a null value in JSON.');
        return true;
      }());

      return OnboardingRequestPersonalize(
        helpGoals: OnboardingRequestPersonalizeHelpGoalsEnum.listFromJson(json[r'helpGoals']),
        preferredGames: json[r'preferredGames'] is Iterable
            ? (json[r'preferredGames'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        reminderTime: mapValueOfType<String>(json, r'reminderTime')!,
        timezone: mapValueOfType<String>(json, r'timezone'),
        country: mapValueOfType<String>(json, r'country'),
        language: OnboardingRequestPersonalizeLanguageEnum.fromJson(json[r'language']),
        emergencyContact: OnboardingRequestPersonalizeEmergencyContact.fromJson(json[r'emergencyContact'])!,
      );
    }
    return null;
  }

  static List<OnboardingRequestPersonalize> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <OnboardingRequestPersonalize>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OnboardingRequestPersonalize.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OnboardingRequestPersonalize> mapFromJson(dynamic json) {
    final map = <String, OnboardingRequestPersonalize>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OnboardingRequestPersonalize.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OnboardingRequestPersonalize-objects as value to a dart map
  static Map<String, List<OnboardingRequestPersonalize>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<OnboardingRequestPersonalize>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OnboardingRequestPersonalize.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'helpGoals',
    'preferredGames',
    'reminderTime',
    'emergencyContact',
  };
}


enum OnboardingRequestPersonalizeHelpGoalsEnum {
  stress._(r'stress'),
  lowMood._(r'low_mood'),
  sleep._(r'sleep'),
  worry._(r'worry'),
  ;

  /// Instantiate a new enum with the provided value.
  const OnboardingRequestPersonalizeHelpGoalsEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [OnboardingRequestPersonalizeHelpGoalsEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static OnboardingRequestPersonalizeHelpGoalsEnum? fromJson(dynamic value) => OnboardingRequestPersonalizeHelpGoalsEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [OnboardingRequestPersonalizeHelpGoalsEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<OnboardingRequestPersonalizeHelpGoalsEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <OnboardingRequestPersonalizeHelpGoalsEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OnboardingRequestPersonalizeHelpGoalsEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [OnboardingRequestPersonalizeHelpGoalsEnum] to String,
/// and [decode] dynamic data back to [OnboardingRequestPersonalizeHelpGoalsEnum].
class OnboardingRequestPersonalizeHelpGoalsEnumTypeTransformer {
  factory OnboardingRequestPersonalizeHelpGoalsEnumTypeTransformer() => _instance ??= const OnboardingRequestPersonalizeHelpGoalsEnumTypeTransformer._();

  const OnboardingRequestPersonalizeHelpGoalsEnumTypeTransformer._();

  String encode(OnboardingRequestPersonalizeHelpGoalsEnum data) => data._value;

  /// Returns the instance of [OnboardingRequestPersonalizeHelpGoalsEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  OnboardingRequestPersonalizeHelpGoalsEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is OnboardingRequestPersonalizeHelpGoalsEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'stress': return OnboardingRequestPersonalizeHelpGoalsEnum.stress;
        case r'low_mood': return OnboardingRequestPersonalizeHelpGoalsEnum.lowMood;
        case r'sleep': return OnboardingRequestPersonalizeHelpGoalsEnum.sleep;
        case r'worry': return OnboardingRequestPersonalizeHelpGoalsEnum.worry;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static OnboardingRequestPersonalizeHelpGoalsEnumTypeTransformer? _instance;
}



enum OnboardingRequestPersonalizeLanguageEnum {
  en._(r'en'),
  bn._(r'bn'),
  ;

  /// Instantiate a new enum with the provided value.
  const OnboardingRequestPersonalizeLanguageEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [OnboardingRequestPersonalizeLanguageEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static OnboardingRequestPersonalizeLanguageEnum? fromJson(dynamic value) => OnboardingRequestPersonalizeLanguageEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [OnboardingRequestPersonalizeLanguageEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<OnboardingRequestPersonalizeLanguageEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <OnboardingRequestPersonalizeLanguageEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OnboardingRequestPersonalizeLanguageEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [OnboardingRequestPersonalizeLanguageEnum] to String,
/// and [decode] dynamic data back to [OnboardingRequestPersonalizeLanguageEnum].
class OnboardingRequestPersonalizeLanguageEnumTypeTransformer {
  factory OnboardingRequestPersonalizeLanguageEnumTypeTransformer() => _instance ??= const OnboardingRequestPersonalizeLanguageEnumTypeTransformer._();

  const OnboardingRequestPersonalizeLanguageEnumTypeTransformer._();

  String encode(OnboardingRequestPersonalizeLanguageEnum data) => data._value;

  /// Returns the instance of [OnboardingRequestPersonalizeLanguageEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  OnboardingRequestPersonalizeLanguageEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is OnboardingRequestPersonalizeLanguageEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'en': return OnboardingRequestPersonalizeLanguageEnum.en;
        case r'bn': return OnboardingRequestPersonalizeLanguageEnum.bn;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static OnboardingRequestPersonalizeLanguageEnumTypeTransformer? _instance;
}


