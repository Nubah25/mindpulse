//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GameSettingsInput {
  /// Returns a new [GameSettingsInput] instance.
  GameSettingsInput({
    this.soundOn,
    this.effectsVolume,
    this.musicVolume,
    this.hapticsOn,
    this.options,
  });

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? soundOn;

  /// Minimum value: 0
  /// Maximum value: 1
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  num? effectsVolume;

  /// Minimum value: 0
  /// Maximum value: 1
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  num? musicVolume;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? hapticsOn;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  GameSettingsOptions? options;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GameSettingsInput &&
    other.soundOn == soundOn &&
    other.effectsVolume == effectsVolume &&
    other.musicVolume == musicVolume &&
    other.hapticsOn == hapticsOn &&
    other.options == options;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (soundOn == null ? 0 : soundOn!.hashCode) +
    (effectsVolume == null ? 0 : effectsVolume!.hashCode) +
    (musicVolume == null ? 0 : musicVolume!.hashCode) +
    (hapticsOn == null ? 0 : hapticsOn!.hashCode) +
    (options == null ? 0 : options!.hashCode);

  @override
  String toString() => 'GameSettingsInput[soundOn=$soundOn, effectsVolume=$effectsVolume, musicVolume=$musicVolume, hapticsOn=$hapticsOn, options=$options]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.soundOn != null) {
      json[r'soundOn'] = this.soundOn;
    } else {
      json[r'soundOn'] = null;
    }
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
    if (this.hapticsOn != null) {
      json[r'hapticsOn'] = this.hapticsOn;
    } else {
      json[r'hapticsOn'] = null;
    }
    if (this.options != null) {
      json[r'options'] = this.options;
    } else {
      json[r'options'] = null;
    }
    return json;
  }

  /// Returns a new [GameSettingsInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GameSettingsInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return GameSettingsInput(
        soundOn: mapValueOfType<bool>(json, r'soundOn'),
        effectsVolume: json[r'effectsVolume'] == null
            ? null
            : num.parse('${json[r'effectsVolume']}'),
        musicVolume: json[r'musicVolume'] == null
            ? null
            : num.parse('${json[r'musicVolume']}'),
        hapticsOn: mapValueOfType<bool>(json, r'hapticsOn'),
        options: GameSettingsOptions.fromJson(json[r'options']),
      );
    }
    return null;
  }

  static List<GameSettingsInput> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameSettingsInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameSettingsInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GameSettingsInput> mapFromJson(dynamic json) {
    final map = <String, GameSettingsInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GameSettingsInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GameSettingsInput-objects as value to a dart map
  static Map<String, List<GameSettingsInput>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<GameSettingsInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GameSettingsInput.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}

