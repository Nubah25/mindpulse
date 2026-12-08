//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ModelReportsUsageInner {
  /// Returns a new [ModelReportsUsageInner] instance.
  ModelReportsUsageInner({
    required this.modelVersion,
    required this.days,
  });

  String modelVersion;

  int days;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ModelReportsUsageInner &&
    other.modelVersion == modelVersion &&
    other.days == days;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (modelVersion.hashCode) +
    (days.hashCode);

  @override
  String toString() => 'ModelReportsUsageInner[modelVersion=$modelVersion, days=$days]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'modelVersion'] = this.modelVersion;
      json[r'days'] = this.days;
    return json;
  }

  /// Returns a new [ModelReportsUsageInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ModelReportsUsageInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'modelVersion'), 'Required key "ModelReportsUsageInner[modelVersion]" is missing from JSON.');
        assert(json[r'modelVersion'] != null, 'Required key "ModelReportsUsageInner[modelVersion]" has a null value in JSON.');
        assert(json.containsKey(r'days'), 'Required key "ModelReportsUsageInner[days]" is missing from JSON.');
        assert(json[r'days'] != null, 'Required key "ModelReportsUsageInner[days]" has a null value in JSON.');
        return true;
      }());

      return ModelReportsUsageInner(
        modelVersion: mapValueOfType<String>(json, r'modelVersion')!,
        days: mapValueOfType<int>(json, r'days')!,
      );
    }
    return null;
  }

  static List<ModelReportsUsageInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ModelReportsUsageInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ModelReportsUsageInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ModelReportsUsageInner> mapFromJson(dynamic json) {
    final map = <String, ModelReportsUsageInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ModelReportsUsageInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ModelReportsUsageInner-objects as value to a dart map
  static Map<String, List<ModelReportsUsageInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ModelReportsUsageInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ModelReportsUsageInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'modelVersion',
    'days',
  };
}

