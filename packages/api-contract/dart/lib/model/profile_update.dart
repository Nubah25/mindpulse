//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ProfileUpdate {
  /// Returns a new [ProfileUpdate] instance.
  ProfileUpdate({
    this.displayName,
    this.age,
    this.occupation,
    this.bedtime,
    this.wakeTime,
    this.timezone,
    this.country,
    this.language,
  });

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? displayName;

  /// Minimum value: 13
  /// Maximum value: 120
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  int? age;

  ProfileUpdateOccupationEnum? occupation;

  /// Local time HH:mm
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? bedtime;

  /// Local time HH:mm
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? wakeTime;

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

  ProfileUpdateLanguageEnum? language;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ProfileUpdate &&
    other.displayName == displayName &&
    other.age == age &&
    other.occupation == occupation &&
    other.bedtime == bedtime &&
    other.wakeTime == wakeTime &&
    other.timezone == timezone &&
    other.country == country &&
    other.language == language;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (displayName == null ? 0 : displayName!.hashCode) +
    (age == null ? 0 : age!.hashCode) +
    (occupation == null ? 0 : occupation!.hashCode) +
    (bedtime == null ? 0 : bedtime!.hashCode) +
    (wakeTime == null ? 0 : wakeTime!.hashCode) +
    (timezone == null ? 0 : timezone!.hashCode) +
    (country == null ? 0 : country!.hashCode) +
    (language == null ? 0 : language!.hashCode);

  @override
  String toString() => 'ProfileUpdate[displayName=$displayName, age=$age, occupation=$occupation, bedtime=$bedtime, wakeTime=$wakeTime, timezone=$timezone, country=$country, language=$language]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.displayName != null) {
      json[r'displayName'] = this.displayName;
    } else {
      json[r'displayName'] = null;
    }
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
    return json;
  }

  /// Returns a new [ProfileUpdate] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ProfileUpdate? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return ProfileUpdate(
        displayName: mapValueOfType<String>(json, r'displayName'),
        age: mapValueOfType<int>(json, r'age'),
        occupation: ProfileUpdateOccupationEnum.fromJson(json[r'occupation']),
        bedtime: mapValueOfType<String>(json, r'bedtime'),
        wakeTime: mapValueOfType<String>(json, r'wakeTime'),
        timezone: mapValueOfType<String>(json, r'timezone'),
        country: mapValueOfType<String>(json, r'country'),
        language: ProfileUpdateLanguageEnum.fromJson(json[r'language']),
      );
    }
    return null;
  }

  static List<ProfileUpdate> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ProfileUpdate>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ProfileUpdate.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ProfileUpdate> mapFromJson(dynamic json) {
    final map = <String, ProfileUpdate>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ProfileUpdate.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ProfileUpdate-objects as value to a dart map
  static Map<String, List<ProfileUpdate>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ProfileUpdate>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ProfileUpdate.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}


enum ProfileUpdateOccupationEnum {
  student._(r'student'),
  work._(r'work'),
  other._(r'other'),
  ;

  /// Instantiate a new enum with the provided value.
  const ProfileUpdateOccupationEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [ProfileUpdateOccupationEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static ProfileUpdateOccupationEnum? fromJson(dynamic value) => ProfileUpdateOccupationEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [ProfileUpdateOccupationEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<ProfileUpdateOccupationEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ProfileUpdateOccupationEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ProfileUpdateOccupationEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [ProfileUpdateOccupationEnum] to String,
/// and [decode] dynamic data back to [ProfileUpdateOccupationEnum].
class ProfileUpdateOccupationEnumTypeTransformer {
  factory ProfileUpdateOccupationEnumTypeTransformer() => _instance ??= const ProfileUpdateOccupationEnumTypeTransformer._();

  const ProfileUpdateOccupationEnumTypeTransformer._();

  String encode(ProfileUpdateOccupationEnum data) => data._value;

  /// Returns the instance of [ProfileUpdateOccupationEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  ProfileUpdateOccupationEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is ProfileUpdateOccupationEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'student': return ProfileUpdateOccupationEnum.student;
        case r'work': return ProfileUpdateOccupationEnum.work;
        case r'other': return ProfileUpdateOccupationEnum.other;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static ProfileUpdateOccupationEnumTypeTransformer? _instance;
}



enum ProfileUpdateLanguageEnum {
  en._(r'en'),
  bn._(r'bn'),
  ;

  /// Instantiate a new enum with the provided value.
  const ProfileUpdateLanguageEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [ProfileUpdateLanguageEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static ProfileUpdateLanguageEnum? fromJson(dynamic value) => ProfileUpdateLanguageEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [ProfileUpdateLanguageEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<ProfileUpdateLanguageEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ProfileUpdateLanguageEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ProfileUpdateLanguageEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [ProfileUpdateLanguageEnum] to String,
/// and [decode] dynamic data back to [ProfileUpdateLanguageEnum].
class ProfileUpdateLanguageEnumTypeTransformer {
  factory ProfileUpdateLanguageEnumTypeTransformer() => _instance ??= const ProfileUpdateLanguageEnumTypeTransformer._();

  const ProfileUpdateLanguageEnumTypeTransformer._();

  String encode(ProfileUpdateLanguageEnum data) => data._value;

  /// Returns the instance of [ProfileUpdateLanguageEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  ProfileUpdateLanguageEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is ProfileUpdateLanguageEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'en': return ProfileUpdateLanguageEnum.en;
        case r'bn': return ProfileUpdateLanguageEnum.bn;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static ProfileUpdateLanguageEnumTypeTransformer? _instance;
}


