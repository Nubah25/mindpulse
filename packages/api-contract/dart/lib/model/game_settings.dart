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
    required this.volume,
    this.effectsVolume,
    this.musicVolume,
    required this.hapticsOn,
    required this.options,
    required this.feelingPromptsLeftToday,
  });

  /// One sound setting for every game (the games have no music).
  bool soundOn;

  /// The games' sound-effect volume, 0 to 1 (default 0.6).
  num volume;

  /// Same as volume. Read by app versions installed before the one-volume change.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  num? effectsVolume;

  /// Always 0 (no game music). Read by older app versions.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  num? musicVolume;

  bool hapticsOn;

  GameSettingsOptions options;

  /// How many \"How do you feel now?\" prompts may still be shown today (at most 2 a day).
  int feelingPromptsLeftToday;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GameSettings &&
    other.soundOn == soundOn &&
    other.volume == volume &&
    other.effectsVolume == effectsVolume &&
    other.musicVolume == musicVolume &&
    other.hapticsOn == hapticsOn &&
    other.options == options &&
    other.feelingPromptsLeftToday == feelingPromptsLeftToday;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (soundOn.hashCode) +
    (volume.hashCode) +
    (effectsVolume == null ? 0 : effectsVolume!.hashCode) +
    (musicVolume == null ? 0 : musicVolume!.hashCode) +
    (hapticsOn.hashCode) +
    (options.hashCode) +
    (feelingPromptsLeftToday.hashCode);

  @override
  String toString() => 'GameSettings[soundOn=$soundOn, volume=$volume, effectsVolume=$effectsVolume, musicVolume=$musicVolume, hapticsOn=$hapticsOn, options=$options, feelingPromptsLeftToday=$feelingPromptsLeftToday]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'soundOn'] = this.soundOn;
      json[r'volume'] = this.volume;
    if (this.effectsVolume != null) {
      json[r'effectsVolume'] = this.effectsVolume;
    } else {
      json[r'effectsVolume'] = null;
    }
    if (this.musicVolume != null) {
      json[r'musicVolume'] = this.musicVolume;
    } else {
      json[r'musicVolume'] = null;
    }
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
        assert(json.containsKey(r'volume'), 'Required key "GameSettings[volume]" is missing from JSON.');
        assert(json[r'volume'] != null, 'Required key "GameSettings[volume]" has a null value in JSON.');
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
        volume: num.parse('${json[r'volume']}'),
        effectsVolume: json[r'effectsVolume'] == null
            ? null
            : num.parse('${json[r'effectsVolume']}'),
        musicVolume: json[r'musicVolume'] == null
            ? null
            : num.parse('${json[r'musicVolume']}'),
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
    'volume',
    'hapticsOn',
    'options',
    'feelingPromptsLeftToday',
  };
}

