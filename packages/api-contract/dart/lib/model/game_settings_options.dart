//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GameSettingsOptions {
  /// Returns a new [GameSettingsOptions] instance.
  GameSettingsOptions({
    this.tapToSlice,
    this.canvasSync,
  });

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? tapToSlice;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? canvasSync;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GameSettingsOptions &&
    other.tapToSlice == tapToSlice &&
    other.canvasSync == canvasSync;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (tapToSlice == null ? 0 : tapToSlice!.hashCode) +
    (canvasSync == null ? 0 : canvasSync!.hashCode);

  @override
  String toString() => 'GameSettingsOptions[tapToSlice=$tapToSlice, canvasSync=$canvasSync]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.tapToSlice != null) {
      json[r'tapToSlice'] = this.tapToSlice;
    } else {
      json[r'tapToSlice'] = null;
    }
    if (this.canvasSync != null) {
      json[r'canvasSync'] = this.canvasSync;
    } else {
      json[r'canvasSync'] = null;
    }
    return json;
  }

  /// Returns a new [GameSettingsOptions] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GameSettingsOptions? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return GameSettingsOptions(
        tapToSlice: mapValueOfType<bool>(json, r'tapToSlice'),
        canvasSync: mapValueOfType<bool>(json, r'canvasSync'),
      );
    }
    return null;
  }

  static List<GameSettingsOptions> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameSettingsOptions>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameSettingsOptions.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GameSettingsOptions> mapFromJson(dynamic json) {
    final map = <String, GameSettingsOptions>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GameSettingsOptions.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GameSettingsOptions-objects as value to a dart map
  static Map<String, List<GameSettingsOptions>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<GameSettingsOptions>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GameSettingsOptions.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}

