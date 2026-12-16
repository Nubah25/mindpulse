//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MoodCanvasSaved {
  /// Returns a new [MoodCanvasSaved] instance.
  MoodCanvasSaved({
    required this.id,
    required this.applied,
  });

  String id;

  bool applied;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MoodCanvasSaved &&
    other.id == id &&
    other.applied == applied;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (applied.hashCode);

  @override
  String toString() => 'MoodCanvasSaved[id=$id, applied=$applied]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'applied'] = this.applied;
    return json;
  }

  /// Returns a new [MoodCanvasSaved] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MoodCanvasSaved? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "MoodCanvasSaved[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "MoodCanvasSaved[id]" has a null value in JSON.');
        assert(json.containsKey(r'applied'), 'Required key "MoodCanvasSaved[applied]" is missing from JSON.');
        assert(json[r'applied'] != null, 'Required key "MoodCanvasSaved[applied]" has a null value in JSON.');
        return true;
      }());

      return MoodCanvasSaved(
        id: mapValueOfType<String>(json, r'id')!,
        applied: mapValueOfType<bool>(json, r'applied')!,
      );
    }
    return null;
  }

  static List<MoodCanvasSaved> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MoodCanvasSaved>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MoodCanvasSaved.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MoodCanvasSaved> mapFromJson(dynamic json) {
    final map = <String, MoodCanvasSaved>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MoodCanvasSaved.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MoodCanvasSaved-objects as value to a dart map
  static Map<String, List<MoodCanvasSaved>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MoodCanvasSaved>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MoodCanvasSaved.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'applied',
  };
}

