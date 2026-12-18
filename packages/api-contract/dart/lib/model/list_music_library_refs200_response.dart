//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ListMusicLibraryRefs200Response {
  /// Returns a new [ListMusicLibraryRefs200Response] instance.
  ListMusicLibraryRefs200Response({
    this.refs = const [],
  });

  List<String> refs;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ListMusicLibraryRefs200Response &&
    _deepEquality.equals(other.refs, refs);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (refs.hashCode);

  @override
  String toString() => 'ListMusicLibraryRefs200Response[refs=$refs]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'refs'] = this.refs;
    return json;
  }

  /// Returns a new [ListMusicLibraryRefs200Response] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ListMusicLibraryRefs200Response? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'refs'), 'Required key "ListMusicLibraryRefs200Response[refs]" is missing from JSON.');
        assert(json[r'refs'] != null, 'Required key "ListMusicLibraryRefs200Response[refs]" has a null value in JSON.');
        return true;
      }());

      return ListMusicLibraryRefs200Response(
        refs: json[r'refs'] is Iterable
            ? (json[r'refs'] as Iterable).cast<String>().toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<ListMusicLibraryRefs200Response> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ListMusicLibraryRefs200Response>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ListMusicLibraryRefs200Response.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ListMusicLibraryRefs200Response> mapFromJson(dynamic json) {
    final map = <String, ListMusicLibraryRefs200Response>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ListMusicLibraryRefs200Response.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ListMusicLibraryRefs200Response-objects as value to a dart map
  static Map<String, List<ListMusicLibraryRefs200Response>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ListMusicLibraryRefs200Response>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ListMusicLibraryRefs200Response.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'refs',
  };
}

