//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AddPlaylistItem201Response {
  /// Returns a new [AddPlaylistItem201Response] instance.
  AddPlaylistItem201Response({
    required this.trackId,
    required this.added,
  });

  String trackId;

  bool added;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AddPlaylistItem201Response &&
    other.trackId == trackId &&
    other.added == added;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (trackId.hashCode) +
    (added.hashCode);

  @override
  String toString() => 'AddPlaylistItem201Response[trackId=$trackId, added=$added]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'trackId'] = this.trackId;
      json[r'added'] = this.added;
    return json;
  }

  /// Returns a new [AddPlaylistItem201Response] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AddPlaylistItem201Response? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'trackId'), 'Required key "AddPlaylistItem201Response[trackId]" is missing from JSON.');
        assert(json[r'trackId'] != null, 'Required key "AddPlaylistItem201Response[trackId]" has a null value in JSON.');
        assert(json.containsKey(r'added'), 'Required key "AddPlaylistItem201Response[added]" is missing from JSON.');
        assert(json[r'added'] != null, 'Required key "AddPlaylistItem201Response[added]" has a null value in JSON.');
        return true;
      }());

      return AddPlaylistItem201Response(
        trackId: mapValueOfType<String>(json, r'trackId')!,
        added: mapValueOfType<bool>(json, r'added')!,
      );
    }
    return null;
  }

  static List<AddPlaylistItem201Response> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AddPlaylistItem201Response>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AddPlaylistItem201Response.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AddPlaylistItem201Response> mapFromJson(dynamic json) {
    final map = <String, AddPlaylistItem201Response>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AddPlaylistItem201Response.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AddPlaylistItem201Response-objects as value to a dart map
  static Map<String, List<AddPlaylistItem201Response>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AddPlaylistItem201Response>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AddPlaylistItem201Response.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'trackId',
    'added',
  };
}

