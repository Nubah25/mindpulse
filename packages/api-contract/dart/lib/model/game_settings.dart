//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GameSettings {
  /// Returns a new [GameSettings] instance.
  GameSettings({
    required this.soundOn,
    required this.effectsVolume,
    required this.musicVolume,
    required this.hapticsOn,
    required this.options,
    required this.feelingPromptsLeftToday,
  });

  bool soundOn;

  num effectsVolume;

  num musicVolume;

  bool hapticsOn;

  GameSettingsOptions options;

  /// How many \"How do you feel now?\" prompts may still be shown today (at most 2 a day).
  int feelingPromptsLeftToday;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GameSettings &&
    other.soundOn == soundOn &&
    other.effectsVolume == effectsVolume &&
    other.musicVolume == musicVolume &&
    other.hapticsOn == hapticsOn &&
    other.options == options &&
    other.feelingPromptsLeftToday == feelingPromptsLeftToday;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (soundOn.hashCode) +
    (effectsVolume.hashCode) +
    (musicVolume.hashCode) +
    (hapticsOn.hashCode) +
    (options.hashCode) +
    (feelingPromptsLeftToday.hashCode);

  @override
  String toString() => 'GameSettings[soundOn=$soundOn, effectsVolume=$effectsVolume, musicVolume=$musicVolume, hapticsOn=$hapticsOn, options=$options, feelingPromptsLeftToday=$feelingPromptsLeftToday]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'soundOn'] = this.soundOn;
      json[r'effectsVolume'] = this.effectsVolume;
      json[r'musicVolume'] = this.musicVolume;
      json[r'hapticsOn'] = this.hapticsOn;
      json[r'options'] = this.options;
      json[r'feelingPromptsLeftToday'] = this.feelingPromptsLeftToday;
    return json;
  }

  /// Returns a new [GameSettings] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GameSettings? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'soundOn'), 'Required key "GameSettings[soundOn]" is missing from JSON.');
        assert(json[r'soundOn'] != null, 'Required key "GameSettings[soundOn]" has a null value in JSON.');
        assert(json.containsKey(r'effectsVolume'), 'Required key "GameSettings[effectsVolume]" is missing from JSON.');
        assert(json[r'effectsVolume'] != null, 'Required key "GameSettings[effectsVolume]" has a null value in JSON.');
        assert(json.containsKey(r'musicVolume'), 'Required key "GameSettings[musicVolume]" is missing from JSON.');
        assert(json[r'musicVolume'] != null, 'Required key "GameSettings[musicVolume]" has a null value in JSON.');
        assert(json.containsKey(r'hapticsOn'), 'Required key "GameSettings[hapticsOn]" is missing from JSON.');
        assert(json[r'hapticsOn'] != null, 'Required key "GameSettings[hapticsOn]" has a null value in JSON.');
        assert(json.containsKey(r'options'), 'Required key "GameSettings[options]" is missing from JSON.');
        assert(json[r'options'] != null, 'Required key "GameSettings[options]" has a null value in JSON.');
        assert(json.containsKey(r'feelingPromptsLeftToday'), 'Required key "GameSettings[feelingPromptsLeftToday]" is missing from JSON.');
        assert(json[r'feelingPromptsLeftToday'] != null, 'Required key "GameSettings[feelingPromptsLeftToday]" has a null value in JSON.');
        return true;
      }());

      return GameSettings(
        soundOn: mapValueOfType<bool>(json, r'soundOn')!,
        effectsVolume: num.parse('${json[r'effectsVolume']}'),
        musicVolume: num.parse('${json[r'musicVolume']}'),
        hapticsOn: mapValueOfType<bool>(json, r'hapticsOn')!,
        options: GameSettingsOptions.fromJson(json[r'options'])!,
        feelingPromptsLeftToday: mapValueOfType<int>(json, r'feelingPromptsLeftToday')!,
      );
    }
    return null;
  }

  static List<GameSettings> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameSettings>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameSettings.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GameSettings> mapFromJson(dynamic json) {
    final map = <String, GameSettings>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GameSettings.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GameSettings-objects as value to a dart map
  static Map<String, List<GameSettings>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<GameSettings>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GameSettings.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'soundOn',
    'effectsVolume',
    'musicVolume',
    'hapticsOn',
    'options',
    'feelingPromptsLeftToday',
  };
}

