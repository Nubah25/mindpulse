//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WeeklyProgressResultAreas {
  /// Returns a new [WeeklyProgressResultAreas] instance.
  WeeklyProgressResultAreas({
    this.hardest,
    this.improved,
  });

  String? hardest;

  String? improved;

  @override
  bool operator ==(Object other) => identical(this, other) || other is WeeklyProgressResultAreas &&
    other.hardest == hardest &&
    other.improved == improved;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (hardest == null ? 0 : hardest!.hashCode) +
    (improved == null ? 0 : improved!.hashCode);

  @override
  String toString() => 'WeeklyProgressResultAreas[hardest=$hardest, improved=$improved]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.hardest != null) {
      json[r'hardest'] = this.hardest;
    } else {
      json[r'hardest'] = null;
    }
    if (this.improved != null) {
      json[r'improved'] = this.improved;
    } else {
      json[r'improved'] = null;
    }
    return json;
  }

  /// Returns a new [WeeklyProgressResultAreas] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WeeklyProgressResultAreas? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return WeeklyProgressResultAreas(
        hardest: mapValueOfType<String>(json, r'hardest'),
        improved: mapValueOfType<String>(json, r'improved'),
      );
    }
    return null;
  }

  static List<WeeklyProgressResultAreas> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressResultAreas>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressResultAreas.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WeeklyProgressResultAreas> mapFromJson(dynamic json) {
    final map = <String, WeeklyProgressResultAreas>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WeeklyProgressResultAreas.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WeeklyProgressResultAreas-objects as value to a dart map
  static Map<String, List<WeeklyProgressResultAreas>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<WeeklyProgressResultAreas>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WeeklyProgressResultAreas.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}

