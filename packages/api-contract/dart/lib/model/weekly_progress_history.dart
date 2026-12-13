//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WeeklyProgressHistory {
  /// Returns a new [WeeklyProgressHistory] instance.
  WeeklyProgressHistory({
    required this.scoringKey,
    required this.bands,
    this.weeks = const [],
  });

  String scoringKey;

  WeeklyProgressHistoryBands bands;

  List<WeeklyProgressHistoryWeeksInner> weeks;

  @override
  bool operator ==(Object other) => identical(this, other) || other is WeeklyProgressHistory &&
    other.scoringKey == scoringKey &&
    other.bands == bands &&
    _deepEquality.equals(other.weeks, weeks);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (scoringKey.hashCode) +
    (bands.hashCode) +
    (weeks.hashCode);

  @override
  String toString() => 'WeeklyProgressHistory[scoringKey=$scoringKey, bands=$bands, weeks=$weeks]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'scoringKey'] = this.scoringKey;
      json[r'bands'] = this.bands;
      json[r'weeks'] = this.weeks;
    return json;
  }

  /// Returns a new [WeeklyProgressHistory] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WeeklyProgressHistory? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'scoringKey'), 'Required key "WeeklyProgressHistory[scoringKey]" is missing from JSON.');
        assert(json[r'scoringKey'] != null, 'Required key "WeeklyProgressHistory[scoringKey]" has a null value in JSON.');
        assert(json.containsKey(r'bands'), 'Required key "WeeklyProgressHistory[bands]" is missing from JSON.');
        assert(json[r'bands'] != null, 'Required key "WeeklyProgressHistory[bands]" has a null value in JSON.');
        assert(json.containsKey(r'weeks'), 'Required key "WeeklyProgressHistory[weeks]" is missing from JSON.');
        assert(json[r'weeks'] != null, 'Required key "WeeklyProgressHistory[weeks]" has a null value in JSON.');
        return true;
      }());

      return WeeklyProgressHistory(
        scoringKey: mapValueOfType<String>(json, r'scoringKey')!,
        bands: WeeklyProgressHistoryBands.fromJson(json[r'bands'])!,
        weeks: WeeklyProgressHistoryWeeksInner.listFromJson(json[r'weeks']),
      );
    }
    return null;
  }

  static List<WeeklyProgressHistory> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressHistory>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressHistory.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WeeklyProgressHistory> mapFromJson(dynamic json) {
    final map = <String, WeeklyProgressHistory>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WeeklyProgressHistory.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WeeklyProgressHistory-objects as value to a dart map
  static Map<String, List<WeeklyProgressHistory>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<WeeklyProgressHistory>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WeeklyProgressHistory.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'scoringKey',
    'bands',
    'weeks',
  };
}

