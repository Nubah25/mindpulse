//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RecordRecentlyPlayed201Response {
  /// Returns a new [RecordRecentlyPlayed201Response] instance.
  RecordRecentlyPlayed201Response({
    required this.ref,
    required this.trackId,
    required this.playedAt,
  });

  String ref;

  String trackId;

  DateTime playedAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is RecordRecentlyPlayed201Response &&
    other.ref == ref &&
    other.trackId == trackId &&
    other.playedAt == playedAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (ref.hashCode) +
    (trackId.hashCode) +
    (playedAt.hashCode);

  @override
  String toString() => 'RecordRecentlyPlayed201Response[ref=$ref, trackId=$trackId, playedAt=$playedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'ref'] = this.ref;
      json[r'trackId'] = this.trackId;
      json[r'playedAt'] = this.playedAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [RecordRecentlyPlayed201Response] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RecordRecentlyPlayed201Response? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'ref'), 'Required key "RecordRecentlyPlayed201Response[ref]" is missing from JSON.');
        assert(json[r'ref'] != null, 'Required key "RecordRecentlyPlayed201Response[ref]" has a null value in JSON.');
        assert(json.containsKey(r'trackId'), 'Required key "RecordRecentlyPlayed201Response[trackId]" is missing from JSON.');
        assert(json[r'trackId'] != null, 'Required key "RecordRecentlyPlayed201Response[trackId]" has a null value in JSON.');
        assert(json.containsKey(r'playedAt'), 'Required key "RecordRecentlyPlayed201Response[playedAt]" is missing from JSON.');
        assert(json[r'playedAt'] != null, 'Required key "RecordRecentlyPlayed201Response[playedAt]" has a null value in JSON.');
        return true;
      }());

      return RecordRecentlyPlayed201Response(
        ref: mapValueOfType<String>(json, r'ref')!,
        trackId: mapValueOfType<String>(json, r'trackId')!,
        playedAt: mapDateTime(json, r'playedAt', r'')!,
      );
    }
    return null;
  }

  static List<RecordRecentlyPlayed201Response> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RecordRecentlyPlayed201Response>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RecordRecentlyPlayed201Response.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RecordRecentlyPlayed201Response> mapFromJson(dynamic json) {
    final map = <String, RecordRecentlyPlayed201Response>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RecordRecentlyPlayed201Response.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RecordRecentlyPlayed201Response-objects as value to a dart map
  static Map<String, List<RecordRecentlyPlayed201Response>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<RecordRecentlyPlayed201Response>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RecordRecentlyPlayed201Response.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'ref',
    'trackId',
    'playedAt',
  };
}

