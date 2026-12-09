//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AddYoutubeFavoriteRequest {
  /// Returns a new [AddYoutubeFavoriteRequest] instance.
  AddYoutubeFavoriteRequest({
    required this.url,
    this.mood,
  });

  String url;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  MusicMood? mood;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AddYoutubeFavoriteRequest &&
    other.url == url &&
    other.mood == mood;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (url.hashCode) +
    (mood == null ? 0 : mood!.hashCode);

  @override
  String toString() => 'AddYoutubeFavoriteRequest[url=$url, mood=$mood]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'url'] = this.url;
    if (this.mood != null) {
      json[r'mood'] = this.mood;
    } else {
      json[r'mood'] = null;
    }
    return json;
  }

  /// Returns a new [AddYoutubeFavoriteRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AddYoutubeFavoriteRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'url'), 'Required key "AddYoutubeFavoriteRequest[url]" is missing from JSON.');
        assert(json[r'url'] != null, 'Required key "AddYoutubeFavoriteRequest[url]" has a null value in JSON.');
        return true;
      }());

      return AddYoutubeFavoriteRequest(
        url: mapValueOfType<String>(json, r'url')!,
        mood: MusicMood.fromJson(json[r'mood']),
      );
    }
    return null;
  }

  static List<AddYoutubeFavoriteRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AddYoutubeFavoriteRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AddYoutubeFavoriteRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AddYoutubeFavoriteRequest> mapFromJson(dynamic json) {
    final map = <String, AddYoutubeFavoriteRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AddYoutubeFavoriteRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AddYoutubeFavoriteRequest-objects as value to a dart map
  static Map<String, List<AddYoutubeFavoriteRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AddYoutubeFavoriteRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AddYoutubeFavoriteRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'url',
  };
}

