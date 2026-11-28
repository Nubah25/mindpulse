//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Game {
  /// Returns a new [Game] instance.
  Game({
    required this.id,
    required this.title,
    this.titleBn,
    this.config = const {},
    required this.updatedAt,
  });

  String id;

  String title;

  String? titleBn;

  Map<String, Object> config;

  DateTime updatedAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is Game &&
    other.id == id &&
    other.title == title &&
    other.titleBn == titleBn &&
    _deepEquality.equals(other.config, config) &&
    other.updatedAt == updatedAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (title.hashCode) +
    (titleBn == null ? 0 : titleBn!.hashCode) +
    (config.hashCode) +
    (updatedAt.hashCode);

  @override
  String toString() => 'Game[id=$id, title=$title, titleBn=$titleBn, config=$config, updatedAt=$updatedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'title'] = this.title;
    if (this.titleBn != null) {
      json[r'titleBn'] = this.titleBn;
    } else {
      json[r'titleBn'] = null;
    }
      json[r'config'] = this.config;
      json[r'updatedAt'] = this.updatedAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [Game] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Game? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "Game[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "Game[id]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "Game[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "Game[title]" has a null value in JSON.');
        assert(json.containsKey(r'config'), 'Required key "Game[config]" is missing from JSON.');
        assert(json[r'config'] != null, 'Required key "Game[config]" has a null value in JSON.');
        assert(json.containsKey(r'updatedAt'), 'Required key "Game[updatedAt]" is missing from JSON.');
        assert(json[r'updatedAt'] != null, 'Required key "Game[updatedAt]" has a null value in JSON.');
        return true;
      }());

      return Game(
        id: mapValueOfType<String>(json, r'id')!,
        title: mapValueOfType<String>(json, r'title')!,
        titleBn: mapValueOfType<String>(json, r'titleBn'),
        config: mapCastOfType<String, Object>(json, r'config')!,
        updatedAt: mapDateTime(json, r'updatedAt', r'')!,
      );
    }
    return null;
  }

  static List<Game> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <Game>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Game.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Game> mapFromJson(dynamic json) {
    final map = <String, Game>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Game.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Game-objects as value to a dart map
  static Map<String, List<Game>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<Game>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Game.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'title',
    'config',
    'updatedAt',
  };
}

