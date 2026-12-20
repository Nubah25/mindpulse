//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MedicineMealOffsets {
  /// Returns a new [MedicineMealOffsets] instance.
  MedicineMealOffsets({
    required this.before,
    required this.after,
  });

  /// Minimum value: 0
  /// Maximum value: 120
  int before;

  /// Minimum value: 0
  /// Maximum value: 120
  int after;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MedicineMealOffsets &&
    other.before == before &&
    other.after == after;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (before.hashCode) +
    (after.hashCode);

  @override
  String toString() => 'MedicineMealOffsets[before=$before, after=$after]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'before'] = this.before;
      json[r'after'] = this.after;
    return json;
  }

  /// Returns a new [MedicineMealOffsets] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MedicineMealOffsets? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'before'), 'Required key "MedicineMealOffsets[before]" is missing from JSON.');
        assert(json[r'before'] != null, 'Required key "MedicineMealOffsets[before]" has a null value in JSON.');
        assert(json.containsKey(r'after'), 'Required key "MedicineMealOffsets[after]" is missing from JSON.');
        assert(json[r'after'] != null, 'Required key "MedicineMealOffsets[after]" has a null value in JSON.');
        return true;
      }());

      return MedicineMealOffsets(
        before: mapValueOfType<int>(json, r'before')!,
        after: mapValueOfType<int>(json, r'after')!,
      );
    }
    return null;
  }

  static List<MedicineMealOffsets> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MedicineMealOffsets>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MedicineMealOffsets.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MedicineMealOffsets> mapFromJson(dynamic json) {
    final map = <String, MedicineMealOffsets>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MedicineMealOffsets.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MedicineMealOffsets-objects as value to a dart map
  static Map<String, List<MedicineMealOffsets>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MedicineMealOffsets>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MedicineMealOffsets.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'before',
    'after',
  };
}

