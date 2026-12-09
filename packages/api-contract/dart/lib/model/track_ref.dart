//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TrackRef {
  /// Returns a new [TrackRef] instance.
  TrackRef({
    required this.trackId,
  });

  String trackId;

  @override
  bool operator ==(Object other) => identical(this, other) || other is TrackRef &&
    other.trackId == trackId;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (trackId.hashCode);

  @override
  String toString() => 'TrackRef[trackId=$trackId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'trackId'] = this.trackId;
    return json;
  }

  /// Returns a new [TrackRef] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TrackRef? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'trackId'), 'Required key "TrackRef[trackId]" is missing from JSON.');
        assert(json[r'trackId'] != null, 'Required key "TrackRef[trackId]" has a null value in JSON.');
        return true;
      }());

      return TrackRef(
        trackId: mapValueOfType<String>(json, r'trackId')!,
      );
    }
    return null;
  }

  static List<TrackRef> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <TrackRef>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TrackRef.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TrackRef> mapFromJson(dynamic json) {
    final map = <String, TrackRef>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TrackRef.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TrackRef-objects as value to a dart map
  static Map<String, List<TrackRef>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<TrackRef>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TrackRef.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'trackId',
  };
}

