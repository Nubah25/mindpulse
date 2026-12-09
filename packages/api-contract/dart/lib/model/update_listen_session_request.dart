//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpdateListenSessionRequest {
  /// Returns a new [UpdateListenSessionRequest] instance.
  UpdateListenSessionRequest({
    this.moodAfter,
    this.trackIds = const [],
    this.seconds,
    this.ended,
  });

  MusicMood? moodAfter;

  List<String> trackIds;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  int? seconds;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? ended;

  @override
  bool operator ==(Object other) => identical(this, other) || other is UpdateListenSessionRequest &&
    other.moodAfter == moodAfter &&
    _deepEquality.equals(other.trackIds, trackIds) &&
    other.seconds == seconds &&
    other.ended == ended;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (moodAfter == null ? 0 : moodAfter!.hashCode) +
    (trackIds.hashCode) +
    (seconds == null ? 0 : seconds!.hashCode) +
    (ended == null ? 0 : ended!.hashCode);

  @override
  String toString() => 'UpdateListenSessionRequest[moodAfter=$moodAfter, trackIds=$trackIds, seconds=$seconds, ended=$ended]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.moodAfter != null) {
      json[r'moodAfter'] = this.moodAfter;
    } else {
      json[r'moodAfter'] = null;
    }
      json[r'trackIds'] = this.trackIds;
    if (this.seconds != null) {
      json[r'seconds'] = this.seconds;
    } else {
      json[r'seconds'] = null;
    }
    if (this.ended != null) {
      json[r'ended'] = this.ended;
    } else {
      json[r'ended'] = null;
    }
    return json;
  }

  /// Returns a new [UpdateListenSessionRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpdateListenSessionRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return UpdateListenSessionRequest(
        moodAfter: MusicMood.fromJson(json[r'moodAfter']),
        trackIds: json[r'trackIds'] is Iterable
            ? (json[r'trackIds'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        seconds: mapValueOfType<int>(json, r'seconds'),
        ended: mapValueOfType<bool>(json, r'ended'),
      );
    }
    return null;
  }

  static List<UpdateListenSessionRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <UpdateListenSessionRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpdateListenSessionRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpdateListenSessionRequest> mapFromJson(dynamic json) {
    final map = <String, UpdateListenSessionRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpdateListenSessionRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpdateListenSessionRequest-objects as value to a dart map
  static Map<String, List<UpdateListenSessionRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<UpdateListenSessionRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpdateListenSessionRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}

