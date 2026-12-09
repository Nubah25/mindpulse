//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StartListenSession201Response {
  /// Returns a new [StartListenSession201Response] instance.
  StartListenSession201Response({
    required this.id,
    required this.mood,
    this.startedAt,
  });

  String id;

  MusicMood mood;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  DateTime? startedAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is StartListenSession201Response &&
    other.id == id &&
    other.mood == mood &&
    other.startedAt == startedAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (mood.hashCode) +
    (startedAt == null ? 0 : startedAt!.hashCode);

  @override
  String toString() => 'StartListenSession201Response[id=$id, mood=$mood, startedAt=$startedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'mood'] = this.mood;
    if (this.startedAt != null) {
      json[r'startedAt'] = this.startedAt!.toUtc().toIso8601String();
    } else {
      json[r'startedAt'] = null;
    }
    return json;
  }

  /// Returns a new [StartListenSession201Response] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StartListenSession201Response? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "StartListenSession201Response[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "StartListenSession201Response[id]" has a null value in JSON.');
        assert(json.containsKey(r'mood'), 'Required key "StartListenSession201Response[mood]" is missing from JSON.');
        assert(json[r'mood'] != null, 'Required key "StartListenSession201Response[mood]" has a null value in JSON.');
        return true;
      }());

      return StartListenSession201Response(
        id: mapValueOfType<String>(json, r'id')!,
        mood: MusicMood.fromJson(json[r'mood'])!,
        startedAt: mapDateTime(json, r'startedAt', r''),
      );
    }
    return null;
  }

  static List<StartListenSession201Response> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <StartListenSession201Response>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StartListenSession201Response.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StartListenSession201Response> mapFromJson(dynamic json) {
    final map = <String, StartListenSession201Response>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StartListenSession201Response.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StartListenSession201Response-objects as value to a dart map
  static Map<String, List<StartListenSession201Response>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<StartListenSession201Response>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StartListenSession201Response.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'mood',
  };
}

