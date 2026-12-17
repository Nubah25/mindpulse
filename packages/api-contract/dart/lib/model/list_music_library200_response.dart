//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ListMusicLibrary200Response {
  /// Returns a new [ListMusicLibrary200Response] instance.
  ListMusicLibrary200Response({
    this.items = const [],
    required this.nextCursor,
    required this.partial,
    required this.total,
  });

  List<MusicTrack> items;

  String? nextCursor;

  bool partial;

  int total;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ListMusicLibrary200Response &&
    _deepEquality.equals(other.items, items) &&
    other.nextCursor == nextCursor &&
    other.partial == partial &&
    other.total == total;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (items.hashCode) +
    (nextCursor == null ? 0 : nextCursor!.hashCode) +
    (partial.hashCode) +
    (total.hashCode);

  @override
  String toString() => 'ListMusicLibrary200Response[items=$items, nextCursor=$nextCursor, partial=$partial, total=$total]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'items'] = this.items;
    if (this.nextCursor != null) {
      json[r'nextCursor'] = this.nextCursor;
    } else {
      json[r'nextCursor'] = null;
    }
      json[r'partial'] = this.partial;
      json[r'total'] = this.total;
    return json;
  }

  /// Returns a new [ListMusicLibrary200Response] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ListMusicLibrary200Response? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'items'), 'Required key "ListMusicLibrary200Response[items]" is missing from JSON.');
        assert(json[r'items'] != null, 'Required key "ListMusicLibrary200Response[items]" has a null value in JSON.');
        assert(json.containsKey(r'nextCursor'), 'Required key "ListMusicLibrary200Response[nextCursor]" is missing from JSON.');
        assert(json.containsKey(r'partial'), 'Required key "ListMusicLibrary200Response[partial]" is missing from JSON.');
        assert(json[r'partial'] != null, 'Required key "ListMusicLibrary200Response[partial]" has a null value in JSON.');
        assert(json.containsKey(r'total'), 'Required key "ListMusicLibrary200Response[total]" is missing from JSON.');
        assert(json[r'total'] != null, 'Required key "ListMusicLibrary200Response[total]" has a null value in JSON.');
        return true;
      }());

      return ListMusicLibrary200Response(
        items: MusicTrack.listFromJson(json[r'items']),
        nextCursor: mapValueOfType<String>(json, r'nextCursor'),
        partial: mapValueOfType<bool>(json, r'partial')!,
        total: mapValueOfType<int>(json, r'total')!,
      );
    }
    return null;
  }

  static List<ListMusicLibrary200Response> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ListMusicLibrary200Response>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ListMusicLibrary200Response.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ListMusicLibrary200Response> mapFromJson(dynamic json) {
    final map = <String, ListMusicLibrary200Response>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ListMusicLibrary200Response.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ListMusicLibrary200Response-objects as value to a dart map
  static Map<String, List<ListMusicLibrary200Response>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ListMusicLibrary200Response>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ListMusicLibrary200Response.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'items',
    'nextCursor',
    'partial',
    'total',
  };
}

