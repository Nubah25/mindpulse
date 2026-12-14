//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GameConfig {
  /// Returns a new [GameConfig] instance.
  GameConfig({
    required this.id,
    required this.version,
    this.updatedAt,
    this.config = const {},
  });

  String id;

  String version;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  DateTime? updatedAt;

  Map<String, Object> config;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GameConfig &&
    other.id == id &&
    other.version == version &&
    other.updatedAt == updatedAt &&
    _deepEquality.equals(other.config, config);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (version.hashCode) +
    (updatedAt == null ? 0 : updatedAt!.hashCode) +
    (config.hashCode);

  @override
  String toString() => 'GameConfig[id=$id, version=$version, updatedAt=$updatedAt, config=$config]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'version'] = this.version;
    if (this.updatedAt != null) {
      json[r'updatedAt'] = this.updatedAt!.toUtc().toIso8601String();
    } else {
      json[r'updatedAt'] = null;
    }
      json[r'config'] = this.config;
    return json;
  }

  /// Returns a new [GameConfig] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GameConfig? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "GameConfig[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "GameConfig[id]" has a null value in JSON.');
        assert(json.containsKey(r'version'), 'Required key "GameConfig[version]" is missing from JSON.');
        assert(json[r'version'] != null, 'Required key "GameConfig[version]" has a null value in JSON.');
        assert(json.containsKey(r'config'), 'Required key "GameConfig[config]" is missing from JSON.');
        assert(json[r'config'] != null, 'Required key "GameConfig[config]" has a null value in JSON.');
        return true;
      }());

      return GameConfig(
        id: mapValueOfType<String>(json, r'id')!,
        version: mapValueOfType<String>(json, r'version')!,
        updatedAt: mapDateTime(json, r'updatedAt', r''),
        config: mapCastOfType<String, Object>(json, r'config')!,
      );
    }
    return null;
  }

  static List<GameConfig> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameConfig>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameConfig.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GameConfig> mapFromJson(dynamic json) {
    final map = <String, GameConfig>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GameConfig.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GameConfig-objects as value to a dart map
  static Map<String, List<GameConfig>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<GameConfig>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GameConfig.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'version',
    'config',
  };
}

