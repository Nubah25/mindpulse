//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WpScores {
  /// Returns a new [WpScores] instance.
  WpScores({
    required this.wpOverall,
    required this.wpSleep,
    required this.wpInterest,
    required this.wpEnergy,
    required this.wpMood,
  });

  /// Minimum value: 0
  /// Maximum value: 3
  int wpOverall;

  /// Minimum value: 0
  /// Maximum value: 3
  int wpSleep;

  /// Minimum value: 0
  /// Maximum value: 3
  int wpInterest;

  /// Minimum value: 0
  /// Maximum value: 3
  int wpEnergy;

  /// Minimum value: 0
  /// Maximum value: 3
  int wpMood;

  @override
  bool operator ==(Object other) => identical(this, other) || other is WpScores &&
    other.wpOverall == wpOverall &&
    other.wpSleep == wpSleep &&
    other.wpInterest == wpInterest &&
    other.wpEnergy == wpEnergy &&
    other.wpMood == wpMood;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (wpOverall.hashCode) +
    (wpSleep.hashCode) +
    (wpInterest.hashCode) +
    (wpEnergy.hashCode) +
    (wpMood.hashCode);

  @override
  String toString() => 'WpScores[wpOverall=$wpOverall, wpSleep=$wpSleep, wpInterest=$wpInterest, wpEnergy=$wpEnergy, wpMood=$wpMood]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'wp_overall'] = this.wpOverall;
      json[r'wp_sleep'] = this.wpSleep;
      json[r'wp_interest'] = this.wpInterest;
      json[r'wp_energy'] = this.wpEnergy;
      json[r'wp_mood'] = this.wpMood;
    return json;
  }

  /// Returns a new [WpScores] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WpScores? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'wp_overall'), 'Required key "WpScores[wp_overall]" is missing from JSON.');
        assert(json[r'wp_overall'] != null, 'Required key "WpScores[wp_overall]" has a null value in JSON.');
        assert(json.containsKey(r'wp_sleep'), 'Required key "WpScores[wp_sleep]" is missing from JSON.');
        assert(json[r'wp_sleep'] != null, 'Required key "WpScores[wp_sleep]" has a null value in JSON.');
        assert(json.containsKey(r'wp_interest'), 'Required key "WpScores[wp_interest]" is missing from JSON.');
        assert(json[r'wp_interest'] != null, 'Required key "WpScores[wp_interest]" has a null value in JSON.');
        assert(json.containsKey(r'wp_energy'), 'Required key "WpScores[wp_energy]" is missing from JSON.');
        assert(json[r'wp_energy'] != null, 'Required key "WpScores[wp_energy]" has a null value in JSON.');
        assert(json.containsKey(r'wp_mood'), 'Required key "WpScores[wp_mood]" is missing from JSON.');
        assert(json[r'wp_mood'] != null, 'Required key "WpScores[wp_mood]" has a null value in JSON.');
        return true;
      }());

      return WpScores(
        wpOverall: mapValueOfType<int>(json, r'wp_overall')!,
        wpSleep: mapValueOfType<int>(json, r'wp_sleep')!,
        wpInterest: mapValueOfType<int>(json, r'wp_interest')!,
        wpEnergy: mapValueOfType<int>(json, r'wp_energy')!,
        wpMood: mapValueOfType<int>(json, r'wp_mood')!,
      );
    }
    return null;
  }

  static List<WpScores> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WpScores>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WpScores.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WpScores> mapFromJson(dynamic json) {
    final map = <String, WpScores>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WpScores.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WpScores-objects as value to a dart map
  static Map<String, List<WpScores>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<WpScores>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WpScores.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'wp_overall',
    'wp_sleep',
    'wp_interest',
    'wp_energy',
    'wp_mood',
  };
}

