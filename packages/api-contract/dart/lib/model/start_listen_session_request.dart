//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StartListenSessionRequest {
  /// Returns a new [StartListenSessionRequest] instance.
  StartListenSessionRequest({
    required this.mood,
    this.fallback,
  });

  MusicMood mood;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? fallback;

  @override
  bool operator ==(Object other) => identical(this, other) || other is StartListenSessionRequest &&
    other.mood == mood &&
    other.fallback == fallback;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (mood.hashCode) +
    (fallback == null ? 0 : fallback!.hashCode);

  @override
  String toString() => 'StartListenSessionRequest[mood=$mood, fallback=$fallback]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'mood'] = this.mood;
    if (this.fallback != null) {
      json[r'fallback'] = this.fallback;
    } else {
      json[r'fallback'] = null;
    }
    return json;
  }

  /// Returns a new [StartListenSessionRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StartListenSessionRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'mood'), 'Required key "StartListenSessionRequest[mood]" is missing from JSON.');
        assert(json[r'mood'] != null, 'Required key "StartListenSessionRequest[mood]" has a null value in JSON.');
        return true;
      }());

      return StartListenSessionRequest(
        mood: MusicMood.fromJson(json[r'mood'])!,
        fallback: mapValueOfType<bool>(json, r'fallback'),
      );
    }
    return null;
  }

  static List<StartListenSessionRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <StartListenSessionRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StartListenSessionRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StartListenSessionRequest> mapFromJson(dynamic json) {
    final map = <String, StartListenSessionRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StartListenSessionRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StartListenSessionRequest-objects as value to a dart map
  static Map<String, List<StartListenSessionRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<StartListenSessionRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StartListenSessionRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'mood',
  };
}

