//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GameUsage {
  /// Returns a new [GameUsage] instance.
  GameUsage({
    required this.gameId,
    required this.title,
    required this.players,
    required this.sessions,
    required this.completionRate,
    this.avgFrustrationDelta,
  });

  String gameId;

  String title;

  /// Null when fewer than 10 people are behind the number.
  int? players;

  /// Null when fewer than 10 people are behind the number.
  int? sessions;

  num? completionRate;

  /// Fresh Slash only. Average change in \"how frustrated or tense\" after a Release round (after − before, 1–5 scale; below zero is calmer). Null when fewer than 10 people answered both.
  num? avgFrustrationDelta;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GameUsage &&
    other.gameId == gameId &&
    other.title == title &&
    other.players == players &&
    other.sessions == sessions &&
    other.completionRate == completionRate &&
    other.avgFrustrationDelta == avgFrustrationDelta;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (gameId.hashCode) +
    (title.hashCode) +
    (players == null ? 0 : players!.hashCode) +
    (sessions == null ? 0 : sessions!.hashCode) +
    (completionRate == null ? 0 : completionRate!.hashCode) +
    (avgFrustrationDelta == null ? 0 : avgFrustrationDelta!.hashCode);

  @override
  String toString() => 'GameUsage[gameId=$gameId, title=$title, players=$players, sessions=$sessions, completionRate=$completionRate, avgFrustrationDelta=$avgFrustrationDelta]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'gameId'] = this.gameId;
      json[r'title'] = this.title;
    if (this.players != null) {
      json[r'players'] = this.players;
    } else {
      json[r'players'] = null;
    }
    if (this.sessions != null) {
      json[r'sessions'] = this.sessions;
    } else {
      json[r'sessions'] = null;
    }
    if (this.completionRate != null) {
      json[r'completionRate'] = this.completionRate;
    } else {
      json[r'completionRate'] = null;
    }
    if (this.avgFrustrationDelta != null) {
      json[r'avgFrustrationDelta'] = this.avgFrustrationDelta;
    } else {
      json[r'avgFrustrationDelta'] = null;
    }
    return json;
  }

  /// Returns a new [GameUsage] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GameUsage? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'gameId'), 'Required key "GameUsage[gameId]" is missing from JSON.');
        assert(json[r'gameId'] != null, 'Required key "GameUsage[gameId]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "GameUsage[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "GameUsage[title]" has a null value in JSON.');
        assert(json.containsKey(r'players'), 'Required key "GameUsage[players]" is missing from JSON.');
        assert(json.containsKey(r'sessions'), 'Required key "GameUsage[sessions]" is missing from JSON.');
        assert(json.containsKey(r'completionRate'), 'Required key "GameUsage[completionRate]" is missing from JSON.');
        return true;
      }());

      return GameUsage(
        gameId: mapValueOfType<String>(json, r'gameId')!,
        title: mapValueOfType<String>(json, r'title')!,
        players: mapValueOfType<int>(json, r'players'),
        sessions: mapValueOfType<int>(json, r'sessions'),
        completionRate: json[r'completionRate'] == null
            ? null
            : num.parse('${json[r'completionRate']}'),
        avgFrustrationDelta: json[r'avgFrustrationDelta'] == null
            ? null
            : num.parse('${json[r'avgFrustrationDelta']}'),
      );
    }
    return null;
  }

  static List<GameUsage> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameUsage>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameUsage.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GameUsage> mapFromJson(dynamic json) {
    final map = <String, GameUsage>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GameUsage.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GameUsage-objects as value to a dart map
  static Map<String, List<GameUsage>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<GameUsage>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GameUsage.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'gameId',
    'title',
    'players',
    'sessions',
    'completionRate',
  };
}

