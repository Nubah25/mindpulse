//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SignupRequest {
  /// Returns a new [SignupRequest] instance.
  SignupRequest({
    required this.email,
    required this.password,
    required this.fullName,
    required this.age,
    this.occupation,
    this.bedtime,
    this.wakeTime,
    this.emergencyContacts = const [],
    this.medications = const [],
    required this.acceptedDisclaimer,
    this.language,
    this.timezone,
  });

  String email;

  String password;

  String fullName;

  /// Minimum value: 13
  /// Maximum value: 120
  int age;

  SignupRequestOccupationEnum? occupation;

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

  List<EmergencyContactInput> emergencyContacts;

  List<String> medications;

  /// Must be true
  bool acceptedDisclaimer;

  SignupRequestLanguageEnum? language;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? timezone;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SignupRequest &&
    other.email == email &&
    other.password == password &&
    other.fullName == fullName &&
    other.age == age &&
    other.occupation == occupation &&
    other.bedtime == bedtime &&
    other.wakeTime == wakeTime &&
    _deepEquality.equals(other.emergencyContacts, emergencyContacts) &&
    _deepEquality.equals(other.medications, medications) &&
    other.acceptedDisclaimer == acceptedDisclaimer &&
    other.language == language &&
    other.timezone == timezone;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (email.hashCode) +
    (password.hashCode) +
    (fullName.hashCode) +
    (age.hashCode) +
    (occupation == null ? 0 : occupation!.hashCode) +
    (bedtime == null ? 0 : bedtime!.hashCode) +
    (wakeTime == null ? 0 : wakeTime!.hashCode) +
    (emergencyContacts.hashCode) +
    (medications.hashCode) +
    (acceptedDisclaimer.hashCode) +
    (language == null ? 0 : language!.hashCode) +
    (timezone == null ? 0 : timezone!.hashCode);

  @override
  String toString() => 'SignupRequest[email=$email, password=$password, fullName=$fullName, age=$age, occupation=$occupation, bedtime=$bedtime, wakeTime=$wakeTime, emergencyContacts=$emergencyContacts, medications=$medications, acceptedDisclaimer=$acceptedDisclaimer, language=$language, timezone=$timezone]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'email'] = this.email;
      json[r'password'] = this.password;
      json[r'fullName'] = this.fullName;
      json[r'age'] = this.age;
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
      json[r'emergencyContacts'] = this.emergencyContacts;
      json[r'medications'] = this.medications;
      json[r'acceptedDisclaimer'] = this.acceptedDisclaimer;
    if (this.language != null) {
      json[r'language'] = this.language;
    } else {
      json[r'language'] = null;
    }
    if (this.timezone != null) {
      json[r'timezone'] = this.timezone;
    } else {
      json[r'timezone'] = null;
    }
    return json;
  }

  /// Returns a new [SignupRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SignupRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'email'), 'Required key "SignupRequest[email]" is missing from JSON.');
        assert(json[r'email'] != null, 'Required key "SignupRequest[email]" has a null value in JSON.');
        assert(json.containsKey(r'password'), 'Required key "SignupRequest[password]" is missing from JSON.');
        assert(json[r'password'] != null, 'Required key "SignupRequest[password]" has a null value in JSON.');
        assert(json.containsKey(r'fullName'), 'Required key "SignupRequest[fullName]" is missing from JSON.');
        assert(json[r'fullName'] != null, 'Required key "SignupRequest[fullName]" has a null value in JSON.');
        assert(json.containsKey(r'age'), 'Required key "SignupRequest[age]" is missing from JSON.');
        assert(json[r'age'] != null, 'Required key "SignupRequest[age]" has a null value in JSON.');
        assert(json.containsKey(r'emergencyContacts'), 'Required key "SignupRequest[emergencyContacts]" is missing from JSON.');
        assert(json[r'emergencyContacts'] != null, 'Required key "SignupRequest[emergencyContacts]" has a null value in JSON.');
        assert(json.containsKey(r'acceptedDisclaimer'), 'Required key "SignupRequest[acceptedDisclaimer]" is missing from JSON.');
        assert(json[r'acceptedDisclaimer'] != null, 'Required key "SignupRequest[acceptedDisclaimer]" has a null value in JSON.');
        return true;
      }());

      return SignupRequest(
        email: mapValueOfType<String>(json, r'email')!,
        password: mapValueOfType<String>(json, r'password')!,
        fullName: mapValueOfType<String>(json, r'fullName')!,
        age: mapValueOfType<int>(json, r'age')!,
        occupation: SignupRequestOccupationEnum.fromJson(json[r'occupation']),
        bedtime: mapValueOfType<String>(json, r'bedtime'),
        wakeTime: mapValueOfType<String>(json, r'wakeTime'),
        emergencyContacts: EmergencyContactInput.listFromJson(json[r'emergencyContacts']),
        medications: json[r'medications'] is Iterable
            ? (json[r'medications'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        acceptedDisclaimer: mapValueOfType<bool>(json, r'acceptedDisclaimer')!,
        language: SignupRequestLanguageEnum.fromJson(json[r'language']),
        timezone: mapValueOfType<String>(json, r'timezone'),
      );
    }
    return null;
  }

  static List<SignupRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SignupRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SignupRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SignupRequest> mapFromJson(dynamic json) {
    final map = <String, SignupRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SignupRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SignupRequest-objects as value to a dart map
  static Map<String, List<SignupRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<SignupRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SignupRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'email',
    'password',
    'fullName',
    'age',
    'emergencyContacts',
    'acceptedDisclaimer',
  };
}


enum SignupRequestOccupationEnum {
  student._(r'student'),
  work._(r'work'),
  other._(r'other'),
  ;

  /// Instantiate a new enum with the provided value.
  const SignupRequestOccupationEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [SignupRequestOccupationEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static SignupRequestOccupationEnum? fromJson(dynamic value) => SignupRequestOccupationEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [SignupRequestOccupationEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<SignupRequestOccupationEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SignupRequestOccupationEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SignupRequestOccupationEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [SignupRequestOccupationEnum] to String,
/// and [decode] dynamic data back to [SignupRequestOccupationEnum].
class SignupRequestOccupationEnumTypeTransformer {
  factory SignupRequestOccupationEnumTypeTransformer() => _instance ??= const SignupRequestOccupationEnumTypeTransformer._();

  const SignupRequestOccupationEnumTypeTransformer._();

  String encode(SignupRequestOccupationEnum data) => data._value;

  /// Returns the instance of [SignupRequestOccupationEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  SignupRequestOccupationEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is SignupRequestOccupationEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'student': return SignupRequestOccupationEnum.student;
        case r'work': return SignupRequestOccupationEnum.work;
        case r'other': return SignupRequestOccupationEnum.other;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static SignupRequestOccupationEnumTypeTransformer? _instance;
}



enum SignupRequestLanguageEnum {
  en._(r'en'),
  bn._(r'bn'),
  ;

  /// Instantiate a new enum with the provided value.
  const SignupRequestLanguageEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [SignupRequestLanguageEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static SignupRequestLanguageEnum? fromJson(dynamic value) => SignupRequestLanguageEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [SignupRequestLanguageEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<SignupRequestLanguageEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SignupRequestLanguageEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SignupRequestLanguageEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [SignupRequestLanguageEnum] to String,
/// and [decode] dynamic data back to [SignupRequestLanguageEnum].
class SignupRequestLanguageEnumTypeTransformer {
  factory SignupRequestLanguageEnumTypeTransformer() => _instance ??= const SignupRequestLanguageEnumTypeTransformer._();

  const SignupRequestLanguageEnumTypeTransformer._();

  String encode(SignupRequestLanguageEnum data) => data._value;

  /// Returns the instance of [SignupRequestLanguageEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  SignupRequestLanguageEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is SignupRequestLanguageEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'en': return SignupRequestLanguageEnum.en;
        case r'bn': return SignupRequestLanguageEnum.bn;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static SignupRequestLanguageEnumTypeTransformer? _instance;
}


