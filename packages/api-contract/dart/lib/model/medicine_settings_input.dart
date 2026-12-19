//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MedicineSettingsInput {
  /// Returns a new [MedicineSettingsInput] instance.
  MedicineSettingsInput({
    this.dailyTimes,
    this.mealOffsets,
    this.keepPrescriptionPhotos,
    this.scanConsent,
    this.timesChecked,
  });

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  MedicineDailyTimes? dailyTimes;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  MedicineMealOffsets? mealOffsets;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? keepPrescriptionPhotos;

  /// true agrees to sending prescription photos to Gemini; false withdraws.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? scanConsent;

  MedicineSettingsInputTimesCheckedEnum? timesChecked;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MedicineSettingsInput &&
    other.dailyTimes == dailyTimes &&
    other.mealOffsets == mealOffsets &&
    other.keepPrescriptionPhotos == keepPrescriptionPhotos &&
    other.scanConsent == scanConsent &&
    other.timesChecked == timesChecked;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (dailyTimes == null ? 0 : dailyTimes!.hashCode) +
    (mealOffsets == null ? 0 : mealOffsets!.hashCode) +
    (keepPrescriptionPhotos == null ? 0 : keepPrescriptionPhotos!.hashCode) +
    (scanConsent == null ? 0 : scanConsent!.hashCode) +
    (timesChecked == null ? 0 : timesChecked!.hashCode);

  @override
  String toString() => 'MedicineSettingsInput[dailyTimes=$dailyTimes, mealOffsets=$mealOffsets, keepPrescriptionPhotos=$keepPrescriptionPhotos, scanConsent=$scanConsent, timesChecked=$timesChecked]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.dailyTimes != null) {
      json[r'dailyTimes'] = this.dailyTimes;
    } else {
      json[r'dailyTimes'] = null;
    }
    if (this.mealOffsets != null) {
      json[r'mealOffsets'] = this.mealOffsets;
    } else {
      json[r'mealOffsets'] = null;
    }
    if (this.keepPrescriptionPhotos != null) {
      json[r'keepPrescriptionPhotos'] = this.keepPrescriptionPhotos;
    } else {
      json[r'keepPrescriptionPhotos'] = null;
    }
    if (this.scanConsent != null) {
      json[r'scanConsent'] = this.scanConsent;
    } else {
      json[r'scanConsent'] = null;
    }
    if (this.timesChecked != null) {
      json[r'timesChecked'] = this.timesChecked;
    } else {
      json[r'timesChecked'] = null;
    }
    return json;
  }

  /// Returns a new [MedicineSettingsInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MedicineSettingsInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return MedicineSettingsInput(
        dailyTimes: MedicineDailyTimes.fromJson(json[r'dailyTimes']),
        mealOffsets: MedicineMealOffsets.fromJson(json[r'mealOffsets']),
        keepPrescriptionPhotos: mapValueOfType<bool>(json, r'keepPrescriptionPhotos'),
        scanConsent: mapValueOfType<bool>(json, r'scanConsent'),
        timesChecked: MedicineSettingsInputTimesCheckedEnum.fromJson(json[r'timesChecked']),
      );
    }
    return null;
  }

  static List<MedicineSettingsInput> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MedicineSettingsInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MedicineSettingsInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MedicineSettingsInput> mapFromJson(dynamic json) {
    final map = <String, MedicineSettingsInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MedicineSettingsInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MedicineSettingsInput-objects as value to a dart map
  static Map<String, List<MedicineSettingsInput>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MedicineSettingsInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MedicineSettingsInput.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}


enum MedicineSettingsInputTimesCheckedEnum {
  true_._('true'),
  ;

  /// Instantiate a new enum with the provided value.
  const MedicineSettingsInputTimesCheckedEnum._(this._value);

  /// The underlying value of this enum member.
  final bool _value;

  @override
  String toString() => _value.toString();

  /// Encodes this enum as a value suitable for JSON.
  bool toJson() => _value;

  /// Returns the instance of [MedicineSettingsInputTimesCheckedEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static MedicineSettingsInputTimesCheckedEnum? fromJson(dynamic value) => MedicineSettingsInputTimesCheckedEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [MedicineSettingsInputTimesCheckedEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<MedicineSettingsInputTimesCheckedEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MedicineSettingsInputTimesCheckedEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MedicineSettingsInputTimesCheckedEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [MedicineSettingsInputTimesCheckedEnum] to bool,
/// and [decode] dynamic data back to [MedicineSettingsInputTimesCheckedEnum].
class MedicineSettingsInputTimesCheckedEnumTypeTransformer {
  factory MedicineSettingsInputTimesCheckedEnumTypeTransformer() => _instance ??= const MedicineSettingsInputTimesCheckedEnumTypeTransformer._();

  const MedicineSettingsInputTimesCheckedEnumTypeTransformer._();

  bool encode(MedicineSettingsInputTimesCheckedEnum data) => data._value;

  /// Returns the instance of [MedicineSettingsInputTimesCheckedEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  MedicineSettingsInputTimesCheckedEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is MedicineSettingsInputTimesCheckedEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case 'true': return MedicineSettingsInputTimesCheckedEnum.true_;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static MedicineSettingsInputTimesCheckedEnumTypeTransformer? _instance;
}


