//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OnboardingRequestAbout {
  /// Returns a new [OnboardingRequestAbout] instance.
  OnboardingRequestAbout({
    this.displayName,
    required this.age,
    required this.occupation,
    required this.usualSleepHours,
    this.supportPersonNote,
    required this.priorDiagnosis,
    this.allergies = const [],
    this.currentMedicines = const [],
  });

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? displayName;

  /// Minimum value: 13
  int age;

  OnboardingRequestAboutOccupationEnum occupation;

  num usualSleepHours;

  String? supportPersonNote;

  OnboardingRequestAboutPriorDiagnosisEnum priorDiagnosis;

  List<String> allergies;

  List<OnboardingRequestAboutCurrentMedicinesInner> currentMedicines;

  @override
  bool operator ==(Object other) => identical(this, other) || other is OnboardingRequestAbout &&
    other.displayName == displayName &&
    other.age == age &&
    other.occupation == occupation &&
    other.usualSleepHours == usualSleepHours &&
    other.supportPersonNote == supportPersonNote &&
    other.priorDiagnosis == priorDiagnosis &&
    _deepEquality.equals(other.allergies, allergies) &&
    _deepEquality.equals(other.currentMedicines, currentMedicines);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (displayName == null ? 0 : displayName!.hashCode) +
    (age.hashCode) +
    (occupation.hashCode) +
    (usualSleepHours.hashCode) +
    (supportPersonNote == null ? 0 : supportPersonNote!.hashCode) +
    (priorDiagnosis.hashCode) +
    (allergies.hashCode) +
    (currentMedicines.hashCode);

  @override
  String toString() => 'OnboardingRequestAbout[displayName=$displayName, age=$age, occupation=$occupation, usualSleepHours=$usualSleepHours, supportPersonNote=$supportPersonNote, priorDiagnosis=$priorDiagnosis, allergies=$allergies, currentMedicines=$currentMedicines]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.displayName != null) {
      json[r'displayName'] = this.displayName;
    } else {
      json[r'displayName'] = null;
    }
      json[r'age'] = this.age;
      json[r'occupation'] = this.occupation;
      json[r'usualSleepHours'] = this.usualSleepHours;
    if (this.supportPersonNote != null) {
      json[r'supportPersonNote'] = this.supportPersonNote;
    } else {
      json[r'supportPersonNote'] = null;
    }
      json[r'priorDiagnosis'] = this.priorDiagnosis;
      json[r'allergies'] = this.allergies;
      json[r'currentMedicines'] = this.currentMedicines;
    return json;
  }

  /// Returns a new [OnboardingRequestAbout] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OnboardingRequestAbout? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'age'), 'Required key "OnboardingRequestAbout[age]" is missing from JSON.');
        assert(json[r'age'] != null, 'Required key "OnboardingRequestAbout[age]" has a null value in JSON.');
        assert(json.containsKey(r'occupation'), 'Required key "OnboardingRequestAbout[occupation]" is missing from JSON.');
        assert(json[r'occupation'] != null, 'Required key "OnboardingRequestAbout[occupation]" has a null value in JSON.');
        assert(json.containsKey(r'usualSleepHours'), 'Required key "OnboardingRequestAbout[usualSleepHours]" is missing from JSON.');
        assert(json[r'usualSleepHours'] != null, 'Required key "OnboardingRequestAbout[usualSleepHours]" has a null value in JSON.');
        assert(json.containsKey(r'priorDiagnosis'), 'Required key "OnboardingRequestAbout[priorDiagnosis]" is missing from JSON.');
        assert(json[r'priorDiagnosis'] != null, 'Required key "OnboardingRequestAbout[priorDiagnosis]" has a null value in JSON.');
        return true;
      }());

      return OnboardingRequestAbout(
        displayName: mapValueOfType<String>(json, r'displayName'),
        age: mapValueOfType<int>(json, r'age')!,
        occupation: OnboardingRequestAboutOccupationEnum.fromJson(json[r'occupation'])!,
        usualSleepHours: num.parse('${json[r'usualSleepHours']}'),
        supportPersonNote: mapValueOfType<String>(json, r'supportPersonNote'),
        priorDiagnosis: OnboardingRequestAboutPriorDiagnosisEnum.fromJson(json[r'priorDiagnosis'])!,
        allergies: json[r'allergies'] is Iterable
            ? (json[r'allergies'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        currentMedicines: OnboardingRequestAboutCurrentMedicinesInner.listFromJson(json[r'currentMedicines']),
      );
    }
    return null;
  }

  static List<OnboardingRequestAbout> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <OnboardingRequestAbout>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OnboardingRequestAbout.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OnboardingRequestAbout> mapFromJson(dynamic json) {
    final map = <String, OnboardingRequestAbout>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OnboardingRequestAbout.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OnboardingRequestAbout-objects as value to a dart map
  static Map<String, List<OnboardingRequestAbout>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<OnboardingRequestAbout>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OnboardingRequestAbout.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'age',
    'occupation',
    'usualSleepHours',
    'priorDiagnosis',
  };
}


enum OnboardingRequestAboutOccupationEnum {
  student._(r'student'),
  work._(r'work'),
  other._(r'other'),
  ;

  /// Instantiate a new enum with the provided value.
  const OnboardingRequestAboutOccupationEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [OnboardingRequestAboutOccupationEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static OnboardingRequestAboutOccupationEnum? fromJson(dynamic value) => OnboardingRequestAboutOccupationEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [OnboardingRequestAboutOccupationEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<OnboardingRequestAboutOccupationEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <OnboardingRequestAboutOccupationEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OnboardingRequestAboutOccupationEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [OnboardingRequestAboutOccupationEnum] to String,
/// and [decode] dynamic data back to [OnboardingRequestAboutOccupationEnum].
class OnboardingRequestAboutOccupationEnumTypeTransformer {
  factory OnboardingRequestAboutOccupationEnumTypeTransformer() => _instance ??= const OnboardingRequestAboutOccupationEnumTypeTransformer._();

  const OnboardingRequestAboutOccupationEnumTypeTransformer._();

  String encode(OnboardingRequestAboutOccupationEnum data) => data._value;

  /// Returns the instance of [OnboardingRequestAboutOccupationEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  OnboardingRequestAboutOccupationEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is OnboardingRequestAboutOccupationEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'student': return OnboardingRequestAboutOccupationEnum.student;
        case r'work': return OnboardingRequestAboutOccupationEnum.work;
        case r'other': return OnboardingRequestAboutOccupationEnum.other;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static OnboardingRequestAboutOccupationEnumTypeTransformer? _instance;
}



enum OnboardingRequestAboutPriorDiagnosisEnum {
  true_._(r'true'),
  false_._(r'false'),
  preferNot._(r'prefer_not'),
  ;

  /// Instantiate a new enum with the provided value.
  const OnboardingRequestAboutPriorDiagnosisEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [OnboardingRequestAboutPriorDiagnosisEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static OnboardingRequestAboutPriorDiagnosisEnum? fromJson(dynamic value) => OnboardingRequestAboutPriorDiagnosisEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [OnboardingRequestAboutPriorDiagnosisEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<OnboardingRequestAboutPriorDiagnosisEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <OnboardingRequestAboutPriorDiagnosisEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OnboardingRequestAboutPriorDiagnosisEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [OnboardingRequestAboutPriorDiagnosisEnum] to String,
/// and [decode] dynamic data back to [OnboardingRequestAboutPriorDiagnosisEnum].
class OnboardingRequestAboutPriorDiagnosisEnumTypeTransformer {
  factory OnboardingRequestAboutPriorDiagnosisEnumTypeTransformer() => _instance ??= const OnboardingRequestAboutPriorDiagnosisEnumTypeTransformer._();

  const OnboardingRequestAboutPriorDiagnosisEnumTypeTransformer._();

  String encode(OnboardingRequestAboutPriorDiagnosisEnum data) => data._value;

  /// Returns the instance of [OnboardingRequestAboutPriorDiagnosisEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  OnboardingRequestAboutPriorDiagnosisEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is OnboardingRequestAboutPriorDiagnosisEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'true': return OnboardingRequestAboutPriorDiagnosisEnum.true_;
        case r'false': return OnboardingRequestAboutPriorDiagnosisEnum.false_;
        case r'prefer_not': return OnboardingRequestAboutPriorDiagnosisEnum.preferNot;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static OnboardingRequestAboutPriorDiagnosisEnumTypeTransformer? _instance;
}


