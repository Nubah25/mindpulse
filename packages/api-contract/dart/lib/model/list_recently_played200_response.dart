//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ListRecentlyPlayed200Response {
  /// Returns a new [ListRecentlyPlayed200Response] instance.
  ListRecentlyPlayed200Response({
    this.items = const [],
    required this.nextCursor,
    required this.partial,
  });

  List<ListRecentlyPlayed200ResponseItemsInner> items;

  ModelNull nextCursor;

  bool partial;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ListRecentlyPlayed200Response &&
    _deepEquality.equals(other.items, items) &&
    other.nextCursor == nextCursor &&
    other.partial == partial;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (items.hashCode) +
    (nextCursor.hashCode) +
    (partial.hashCode);

  @override
  String toString() => 'ListRecentlyPlayed200Response[items=$items, nextCursor=$nextCursor, partial=$partial]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'items'] = this.items;
      json[r'nextCursor'] = this.nextCursor;
      json[r'partial'] = this.partial;
    return json;
  }

  /// Returns a new [ListRecentlyPlayed200Response] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ListRecentlyPlayed200Response? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'items'), 'Required key "ListRecentlyPlayed200Response[items]" is missing from JSON.');
        assert(json[r'items'] != null, 'Required key "ListRecentlyPlayed200Response[items]" has a null value in JSON.');
        assert(json.containsKey(r'nextCursor'), 'Required key "ListRecentlyPlayed200Response[nextCursor]" is missing from JSON.');
        assert(json[r'nextCursor'] != null, 'Required key "ListRecentlyPlayed200Response[nextCursor]" has a null value in JSON.');
        assert(json.containsKey(r'partial'), 'Required key "ListRecentlyPlayed200Response[partial]" is missing from JSON.');
        assert(json[r'partial'] != null, 'Required key "ListRecentlyPlayed200Response[partial]" has a null value in JSON.');
        return true;
      }());

      return ListRecentlyPlayed200Response(
        items: ListRecentlyPlayed200ResponseItemsInner.listFromJson(json[r'items']),
        nextCursor: ModelNull.fromJson(json[r'nextCursor'])!,
        partial: mapValueOfType<bool>(json, r'partial')!,
      );
    }
    return null;
  }

  static List<ListRecentlyPlayed200Response> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ListRecentlyPlayed200Response>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ListRecentlyPlayed200Response.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ListRecentlyPlayed200Response> mapFromJson(dynamic json) {
    final map = <String, ListRecentlyPlayed200Response>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ListRecentlyPlayed200Response.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ListRecentlyPlayed200Response-objects as value to a dart map
  static Map<String, List<ListRecentlyPlayed200Response>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ListRecentlyPlayed200Response>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ListRecentlyPlayed200Response.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'items',
    'nextCursor',
    'partial',
  };
}

