//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MovePlaylistItemRequest {
  /// Returns a new [MovePlaylistItemRequest] instance.
  MovePlaylistItemRequest({
    required this.index,
  });

  /// Minimum value: 0
  int index;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MovePlaylistItemRequest &&
    other.index == index;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (index.hashCode);

  @override
  String toString() => 'MovePlaylistItemRequest[index=$index]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'index'] = this.index;
    return json;
  }

  /// Returns a new [MovePlaylistItemRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MovePlaylistItemRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'index'), 'Required key "MovePlaylistItemRequest[index]" is missing from JSON.');
        assert(json[r'index'] != null, 'Required key "MovePlaylistItemRequest[index]" has a null value in JSON.');
        return true;
      }());

      return MovePlaylistItemRequest(
        index: mapValueOfType<int>(json, r'index')!,
      );
    }
    return null;
  }

  static List<MovePlaylistItemRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MovePlaylistItemRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MovePlaylistItemRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MovePlaylistItemRequest> mapFromJson(dynamic json) {
    final map = <String, MovePlaylistItemRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MovePlaylistItemRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MovePlaylistItemRequest-objects as value to a dart map
  static Map<String, List<MovePlaylistItemRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MovePlaylistItemRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MovePlaylistItemRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'index',
  };
}

