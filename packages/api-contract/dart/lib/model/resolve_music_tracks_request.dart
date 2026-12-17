//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ResolveMusicTracksRequest {
  /// Returns a new [ResolveMusicTracksRequest] instance.
  ResolveMusicTracksRequest({
    this.refs = const [],
  });

  List<String> refs;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ResolveMusicTracksRequest &&
    _deepEquality.equals(other.refs, refs);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (refs.hashCode);

  @override
  String toString() => 'ResolveMusicTracksRequest[refs=$refs]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'refs'] = this.refs;
    return json;
  }

  /// Returns a new [ResolveMusicTracksRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ResolveMusicTracksRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'refs'), 'Required key "ResolveMusicTracksRequest[refs]" is missing from JSON.');
        assert(json[r'refs'] != null, 'Required key "ResolveMusicTracksRequest[refs]" has a null value in JSON.');
        return true;
      }());

      return ResolveMusicTracksRequest(
        refs: json[r'refs'] is Iterable
            ? (json[r'refs'] as Iterable).cast<String>().toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<ResolveMusicTracksRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ResolveMusicTracksRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ResolveMusicTracksRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ResolveMusicTracksRequest> mapFromJson(dynamic json) {
    final map = <String, ResolveMusicTracksRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ResolveMusicTracksRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ResolveMusicTracksRequest-objects as value to a dart map
  static Map<String, List<ResolveMusicTracksRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ResolveMusicTracksRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ResolveMusicTracksRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'refs',
  };
}

