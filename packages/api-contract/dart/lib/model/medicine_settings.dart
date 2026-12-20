//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MedicineSettings {
  /// Returns a new [MedicineSettings] instance.
  MedicineSettings({
    required this.dailyTimes,
    required this.mealOffsets,
    required this.keepPrescriptionPhotos,
    required this.scanConsentAt,
    required this.timesCheckedAt,
  });

  MedicineDailyTimes dailyTimes;

  MedicineMealOffsets mealOffsets;

  bool keepPrescriptionPhotos;

  DateTime? scanConsentAt;

  DateTime? timesCheckedAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MedicineSettings &&
    other.dailyTimes == dailyTimes &&
    other.mealOffsets == mealOffsets &&
    other.keepPrescriptionPhotos == keepPrescriptionPhotos &&
    other.scanConsentAt == scanConsentAt &&
    other.timesCheckedAt == timesCheckedAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (dailyTimes.hashCode) +
    (mealOffsets.hashCode) +
    (keepPrescriptionPhotos.hashCode) +
    (scanConsentAt == null ? 0 : scanConsentAt!.hashCode) +
    (timesCheckedAt == null ? 0 : timesCheckedAt!.hashCode);

  @override
  String toString() => 'MedicineSettings[dailyTimes=$dailyTimes, mealOffsets=$mealOffsets, keepPrescriptionPhotos=$keepPrescriptionPhotos, scanConsentAt=$scanConsentAt, timesCheckedAt=$timesCheckedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'dailyTimes'] = this.dailyTimes;
      json[r'mealOffsets'] = this.mealOffsets;
      json[r'keepPrescriptionPhotos'] = this.keepPrescriptionPhotos;
    if (this.scanConsentAt != null) {
      json[r'scanConsentAt'] = this.scanConsentAt!.toUtc().toIso8601String();
    } else {
      json[r'scanConsentAt'] = null;
    }
    if (this.timesCheckedAt != null) {
      json[r'timesCheckedAt'] = this.timesCheckedAt!.toUtc().toIso8601String();
    } else {
      json[r'timesCheckedAt'] = null;
    }
    return json;
  }

  /// Returns a new [MedicineSettings] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MedicineSettings? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'dailyTimes'), 'Required key "MedicineSettings[dailyTimes]" is missing from JSON.');
        assert(json[r'dailyTimes'] != null, 'Required key "MedicineSettings[dailyTimes]" has a null value in JSON.');
        assert(json.containsKey(r'mealOffsets'), 'Required key "MedicineSettings[mealOffsets]" is missing from JSON.');
        assert(json[r'mealOffsets'] != null, 'Required key "MedicineSettings[mealOffsets]" has a null value in JSON.');
        assert(json.containsKey(r'keepPrescriptionPhotos'), 'Required key "MedicineSettings[keepPrescriptionPhotos]" is missing from JSON.');
        assert(json[r'keepPrescriptionPhotos'] != null, 'Required key "MedicineSettings[keepPrescriptionPhotos]" has a null value in JSON.');
        assert(json.containsKey(r'scanConsentAt'), 'Required key "MedicineSettings[scanConsentAt]" is missing from JSON.');
        assert(json.containsKey(r'timesCheckedAt'), 'Required key "MedicineSettings[timesCheckedAt]" is missing from JSON.');
        return true;
      }());

      return MedicineSettings(
        dailyTimes: MedicineDailyTimes.fromJson(json[r'dailyTimes'])!,
        mealOffsets: MedicineMealOffsets.fromJson(json[r'mealOffsets'])!,
        keepPrescriptionPhotos: mapValueOfType<bool>(json, r'keepPrescriptionPhotos')!,
        scanConsentAt: mapDateTime(json, r'scanConsentAt', r''),
        timesCheckedAt: mapDateTime(json, r'timesCheckedAt', r''),
      );
    }
    return null;
  }

  static List<MedicineSettings> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MedicineSettings>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MedicineSettings.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MedicineSettings> mapFromJson(dynamic json) {
    final map = <String, MedicineSettings>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MedicineSettings.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MedicineSettings-objects as value to a dart map
  static Map<String, List<MedicineSettings>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MedicineSettings>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MedicineSettings.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'dailyTimes',
    'mealOffsets',
    'keepPrescriptionPhotos',
    'scanConsentAt',
    'timesCheckedAt',
  };
}

