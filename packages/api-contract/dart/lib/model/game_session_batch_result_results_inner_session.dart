//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GameSessionBatchResultResultsInnerSession {
  /// Returns a new [GameSessionBatchResultResultsInnerSession] instance.
  GameSessionBatchResultResultsInnerSession({
    this.id,
    this.gameId,
    this.startedAt,
    this.completed,
    this.mode,
  });

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? id;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? gameId;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? startedAt;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? completed;

  String? mode;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GameSessionBatchResultResultsInnerSession &&
    other.id == id &&
    other.gameId == gameId &&
    other.startedAt == startedAt &&
    other.completed == completed &&
    other.mode == mode;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id == null ? 0 : id!.hashCode) +
    (gameId == null ? 0 : gameId!.hashCode) +
    (startedAt == null ? 0 : startedAt!.hashCode) +
    (completed == null ? 0 : completed!.hashCode) +
    (mode == null ? 0 : mode!.hashCode);

  @override
  String toString() => 'GameSessionBatchResultResultsInnerSession[id=$id, gameId=$gameId, startedAt=$startedAt, completed=$completed, mode=$mode]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.id != null) {
      json[r'id'] = this.id;
    } else {
      json[r'id'] = null;
    }
    if (this.gameId != null) {
      json[r'gameId'] = this.gameId;
    } else {
      json[r'gameId'] = null;
    }
    if (this.startedAt != null) {
      json[r'startedAt'] = this.startedAt;
    } else {
      json[r'startedAt'] = null;
    }
    if (this.completed != null) {
      json[r'completed'] = this.completed;
    } else {
      json[r'completed'] = null;
    }
    if (this.mode != null) {
      json[r'mode'] = this.mode;
    } else {
      json[r'mode'] = null;
    }
    return json;
  }

  /// Returns a new [GameSessionBatchResultResultsInnerSession] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GameSessionBatchResultResultsInnerSession? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return GameSessionBatchResultResultsInnerSession(
        id: mapValueOfType<String>(json, r'id'),
        gameId: mapValueOfType<String>(json, r'gameId'),
        startedAt: mapValueOfType<String>(json, r'startedAt'),
        completed: mapValueOfType<bool>(json, r'completed'),
        mode: mapValueOfType<String>(json, r'mode'),
      );
    }
    return null;
  }

  static List<GameSessionBatchResultResultsInnerSession> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameSessionBatchResultResultsInnerSession>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameSessionBatchResultResultsInnerSession.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GameSessionBatchResultResultsInnerSession> mapFromJson(dynamic json) {
    final map = <String, GameSessionBatchResultResultsInnerSession>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GameSessionBatchResultResultsInnerSession.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GameSessionBatchResultResultsInnerSession-objects as value to a dart map
  static Map<String, List<GameSessionBatchResultResultsInnerSession>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<GameSessionBatchResultResultsInnerSession>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GameSessionBatchResultResultsInnerSession.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}

