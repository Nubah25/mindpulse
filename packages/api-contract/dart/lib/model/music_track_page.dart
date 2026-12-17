//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicTrackPage {
  /// Returns a new [MusicTrackPage] instance.
  MusicTrackPage({
    this.items = const [],
    required this.nextCursor,
    required this.partial,
  });

  List<MusicCatalogueTrack> items;

  String? nextCursor;

  /// A source couldn't be reached; these are the songs that could be
  bool partial;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicTrackPage &&
    _deepEquality.equals(other.items, items) &&
    other.nextCursor == nextCursor &&
    other.partial == partial;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (items.hashCode) +
    (nextCursor == null ? 0 : nextCursor!.hashCode) +
    (partial.hashCode);

  @override
  String toString() => 'MusicTrackPage[items=$items, nextCursor=$nextCursor, partial=$partial]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'items'] = this.items;
    if (this.nextCursor != null) {
      json[r'nextCursor'] = this.nextCursor;
    } else {
      json[r'nextCursor'] = null;
    }
      json[r'partial'] = this.partial;
    return json;
  }

  /// Returns a new [MusicTrackPage] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicTrackPage? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'items'), 'Required key "MusicTrackPage[items]" is missing from JSON.');
        assert(json[r'items'] != null, 'Required key "MusicTrackPage[items]" has a null value in JSON.');
        assert(json.containsKey(r'nextCursor'), 'Required key "MusicTrackPage[nextCursor]" is missing from JSON.');
        assert(json.containsKey(r'partial'), 'Required key "MusicTrackPage[partial]" is missing from JSON.');
        assert(json[r'partial'] != null, 'Required key "MusicTrackPage[partial]" has a null value in JSON.');
        return true;
      }());

      return MusicTrackPage(
        items: MusicCatalogueTrack.listFromJson(json[r'items']),
        nextCursor: mapValueOfType<String>(json, r'nextCursor'),
        partial: mapValueOfType<bool>(json, r'partial')!,
      );
    }
    return null;
  }

  static List<MusicTrackPage> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicTrackPage>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicTrackPage.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicTrackPage> mapFromJson(dynamic json) {
    final map = <String, MusicTrackPage>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicTrackPage.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicTrackPage-objects as value to a dart map
  static Map<String, List<MusicTrackPage>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicTrackPage>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicTrackPage.listFromJson(entry.value, growable: growable,);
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

