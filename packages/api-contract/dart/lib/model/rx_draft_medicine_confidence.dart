//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RxDraftMedicineConfidence {
  /// Returns a new [RxDraftMedicineConfidence] instance.
  RxDraftMedicineConfidence({
    this.name,
    this.dose,
    this.frequency,
    this.meal,
    this.duration,
  });

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  num? name;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  num? dose;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  num? frequency;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  num? meal;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  num? duration;

  @override
  bool operator ==(Object other) => identical(this, other) || other is RxDraftMedicineConfidence &&
    other.name == name &&
    other.dose == dose &&
    other.frequency == frequency &&
    other.meal == meal &&
    other.duration == duration;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (name == null ? 0 : name!.hashCode) +
    (dose == null ? 0 : dose!.hashCode) +
    (frequency == null ? 0 : frequency!.hashCode) +
    (meal == null ? 0 : meal!.hashCode) +
    (duration == null ? 0 : duration!.hashCode);

  @override
  String toString() => 'RxDraftMedicineConfidence[name=$name, dose=$dose, frequency=$frequency, meal=$meal, duration=$duration]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.name != null) {
      json[r'name'] = this.name;
    } else {
      json[r'name'] = null;
    }
    if (this.dose != null) {
      json[r'dose'] = this.dose;
    } else {
      json[r'dose'] = null;
    }
    if (this.frequency != null) {
      json[r'frequency'] = this.frequency;
    } else {
      json[r'frequency'] = null;
    }
    if (this.meal != null) {
      json[r'meal'] = this.meal;
    } else {
      json[r'meal'] = null;
    }
    if (this.duration != null) {
      json[r'duration'] = this.duration;
    } else {
      json[r'duration'] = null;
    }
    return json;
  }

  /// Returns a new [RxDraftMedicineConfidence] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RxDraftMedicineConfidence? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return RxDraftMedicineConfidence(
        name: json[r'name'] == null
            ? null
            : num.parse('${json[r'name']}'),
        dose: json[r'dose'] == null
            ? null
            : num.parse('${json[r'dose']}'),
        frequency: json[r'frequency'] == null
            ? null
            : num.parse('${json[r'frequency']}'),
        meal: json[r'meal'] == null
            ? null
            : num.parse('${json[r'meal']}'),
        duration: json[r'duration'] == null
            ? null
            : num.parse('${json[r'duration']}'),
      );
    }
    return null;
  }

  static List<RxDraftMedicineConfidence> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RxDraftMedicineConfidence>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RxDraftMedicineConfidence.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RxDraftMedicineConfidence> mapFromJson(dynamic json) {
    final map = <String, RxDraftMedicineConfidence>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RxDraftMedicineConfidence.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RxDraftMedicineConfidence-objects as value to a dart map
  static Map<String, List<RxDraftMedicineConfidence>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<RxDraftMedicineConfidence>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RxDraftMedicineConfidence.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}

