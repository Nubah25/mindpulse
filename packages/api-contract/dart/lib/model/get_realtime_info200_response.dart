//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GetRealtimeInfo200Response {
  /// Returns a new [GetRealtimeInfo200Response] instance.
  GetRealtimeInfo200Response({
    required this.enabled,
    required this.path,
    required this.event,
  });

  bool enabled;

  String path;

  String event;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GetRealtimeInfo200Response &&
    other.enabled == enabled &&
    other.path == path &&
    other.event == event;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (enabled.hashCode) +
    (path.hashCode) +
    (event.hashCode);

  @override
  String toString() => 'GetRealtimeInfo200Response[enabled=$enabled, path=$path, event=$event]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'enabled'] = this.enabled;
      json[r'path'] = this.path;
      json[r'event'] = this.event;
    return json;
  }

  /// Returns a new [GetRealtimeInfo200Response] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GetRealtimeInfo200Response? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'enabled'), 'Required key "GetRealtimeInfo200Response[enabled]" is missing from JSON.');
        assert(json[r'enabled'] != null, 'Required key "GetRealtimeInfo200Response[enabled]" has a null value in JSON.');
        assert(json.containsKey(r'path'), 'Required key "GetRealtimeInfo200Response[path]" is missing from JSON.');
        assert(json[r'path'] != null, 'Required key "GetRealtimeInfo200Response[path]" has a null value in JSON.');
        assert(json.containsKey(r'event'), 'Required key "GetRealtimeInfo200Response[event]" is missing from JSON.');
        assert(json[r'event'] != null, 'Required key "GetRealtimeInfo200Response[event]" has a null value in JSON.');
        return true;
      }());

      return GetRealtimeInfo200Response(
        enabled: mapValueOfType<bool>(json, r'enabled')!,
        path: mapValueOfType<String>(json, r'path')!,
        event: mapValueOfType<String>(json, r'event')!,
      );
    }
    return null;
  }

  static List<GetRealtimeInfo200Response> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GetRealtimeInfo200Response>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GetRealtimeInfo200Response.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GetRealtimeInfo200Response> mapFromJson(dynamic json) {
    final map = <String, GetRealtimeInfo200Response>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GetRealtimeInfo200Response.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GetRealtimeInfo200Response-objects as value to a dart map
  static Map<String, List<GetRealtimeInfo200Response>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<GetRealtimeInfo200Response>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GetRealtimeInfo200Response.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'enabled',
    'path',
    'event',
  };
}

