//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReorderPlaylistRequest {
  /// Returns a new [ReorderPlaylistRequest] instance.
  ReorderPlaylistRequest({
    this.trackIds = const [],
  });

  List<String> trackIds;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ReorderPlaylistRequest &&
    _deepEquality.equals(other.trackIds, trackIds);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (trackIds.hashCode);

  @override
  String toString() => 'ReorderPlaylistRequest[trackIds=$trackIds]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'trackIds'] = this.trackIds;
    return json;
  }

  /// Returns a new [ReorderPlaylistRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReorderPlaylistRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'trackIds'), 'Required key "ReorderPlaylistRequest[trackIds]" is missing from JSON.');
        assert(json[r'trackIds'] != null, 'Required key "ReorderPlaylistRequest[trackIds]" has a null value in JSON.');
        return true;
      }());

      return ReorderPlaylistRequest(
        trackIds: json[r'trackIds'] is Iterable
            ? (json[r'trackIds'] as Iterable).cast<String>().toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<ReorderPlaylistRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReorderPlaylistRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReorderPlaylistRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReorderPlaylistRequest> mapFromJson(dynamic json) {
    final map = <String, ReorderPlaylistRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReorderPlaylistRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReorderPlaylistRequest-objects as value to a dart map
  static Map<String, List<ReorderPlaylistRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ReorderPlaylistRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReorderPlaylistRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'trackIds',
  };
}

