//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GameSessionBatchResult {
  /// Returns a new [GameSessionBatchResult] instance.
  GameSessionBatchResult({
    this.results = const [],
    this.support,
  });

  List<GameSessionBatchResultResultsInner> results;

  EmergencySupport? support;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GameSessionBatchResult &&
    _deepEquality.equals(other.results, results) &&
    other.support == support;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (results.hashCode) +
    (support == null ? 0 : support!.hashCode);

  @override
  String toString() => 'GameSessionBatchResult[results=$results, support=$support]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'results'] = this.results;
    if (this.support != null) {
      json[r'support'] = this.support;
    } else {
      json[r'support'] = null;
    }
    return json;
  }

  /// Returns a new [GameSessionBatchResult] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GameSessionBatchResult? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'results'), 'Required key "GameSessionBatchResult[results]" is missing from JSON.');
        assert(json[r'results'] != null, 'Required key "GameSessionBatchResult[results]" has a null value in JSON.');
        return true;
      }());

      return GameSessionBatchResult(
        results: GameSessionBatchResultResultsInner.listFromJson(json[r'results']),
        support: EmergencySupport.fromJson(json[r'support']),
      );
    }
    return null;
  }

  static List<GameSessionBatchResult> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameSessionBatchResult>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameSessionBatchResult.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GameSessionBatchResult> mapFromJson(dynamic json) {
    final map = <String, GameSessionBatchResult>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GameSessionBatchResult.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GameSessionBatchResult-objects as value to a dart map
  static Map<String, List<GameSessionBatchResult>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<GameSessionBatchResult>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GameSessionBatchResult.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'results',
  };
}

