//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GameProgress {
  /// Returns a new [GameProgress] instance.
  GameProgress({
    required this.gameId,
    this.state = const {},
    this.platform,
    required this.updatedAt,
    this.applied,
  });

  String gameId;

  Map<String, Object> state;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? platform;

  DateTime updatedAt;

  /// false when a newer change was already saved (last write wins).
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? applied;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GameProgress &&
    other.gameId == gameId &&
    _deepEquality.equals(other.state, state) &&
    other.platform == platform &&
    other.updatedAt == updatedAt &&
    other.applied == applied;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (gameId.hashCode) +
    (state.hashCode) +
    (platform == null ? 0 : platform!.hashCode) +
    (updatedAt.hashCode) +
    (applied == null ? 0 : applied!.hashCode);

  @override
  String toString() => 'GameProgress[gameId=$gameId, state=$state, platform=$platform, updatedAt=$updatedAt, applied=$applied]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'gameId'] = this.gameId;
      json[r'state'] = this.state;
    if (this.platform != null) {
      json[r'platform'] = this.platform;
    } else {
      json[r'platform'] = null;
    }
      json[r'updatedAt'] = this.updatedAt.toUtc().toIso8601String();
    if (this.applied != null) {
      json[r'applied'] = this.applied;
    } else {
      json[r'applied'] = null;
    }
    return json;
  }

  /// Returns a new [GameProgress] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GameProgress? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'gameId'), 'Required key "GameProgress[gameId]" is missing from JSON.');
        assert(json[r'gameId'] != null, 'Required key "GameProgress[gameId]" has a null value in JSON.');
        assert(json.containsKey(r'state'), 'Required key "GameProgress[state]" is missing from JSON.');
        assert(json[r'state'] != null, 'Required key "GameProgress[state]" has a null value in JSON.');
        assert(json.containsKey(r'updatedAt'), 'Required key "GameProgress[updatedAt]" is missing from JSON.');
        assert(json[r'updatedAt'] != null, 'Required key "GameProgress[updatedAt]" has a null value in JSON.');
        return true;
      }());

      return GameProgress(
        gameId: mapValueOfType<String>(json, r'gameId')!,
        state: mapCastOfType<String, Object>(json, r'state')!,
        platform: mapValueOfType<String>(json, r'platform'),
        updatedAt: mapDateTime(json, r'updatedAt', r'')!,
        applied: mapValueOfType<bool>(json, r'applied'),
      );
    }
    return null;
  }

  static List<GameProgress> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameProgress>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameProgress.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GameProgress> mapFromJson(dynamic json) {
    final map = <String, GameProgress>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GameProgress.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GameProgress-objects as value to a dart map
  static Map<String, List<GameProgress>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<GameProgress>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GameProgress.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'gameId',
    'state',
    'updatedAt',
  };
}

