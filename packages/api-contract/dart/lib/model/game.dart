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
    this.sortOrder,
    this.colorTokens = const {},
    this.thumbnailKey,
    this.modes = const [],
    this.goodFor,
  });

  String id;

  String title;

  String? titleBn;

  Map<String, Object> config;

  DateTime updatedAt;

  /// Order in the Games hub (1 = first).
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  int? sortOrder;

  /// The game's colour identity, e.g. {\"from\":\"#FFD8C2\",\"to\":\"#F7B9C4\",\"ink\":\"#3A2A2E\"}.
  Map<String, String> colorTokens;

  String? thumbnailKey;

  List<String> modes;

  /// \"Good for\" tag key: memory, focus, concentration, release, calm.
  String? goodFor;

  @override
  bool operator ==(Object other) => identical(this, other) || other is Game &&
    other.id == id &&
    other.title == title &&
    other.titleBn == titleBn &&
    _deepEquality.equals(other.config, config) &&
    other.updatedAt == updatedAt &&
    other.sortOrder == sortOrder &&
    _deepEquality.equals(other.colorTokens, colorTokens) &&
    other.thumbnailKey == thumbnailKey &&
    _deepEquality.equals(other.modes, modes) &&
    other.goodFor == goodFor;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (title.hashCode) +
    (titleBn == null ? 0 : titleBn!.hashCode) +
    (config.hashCode) +
    (updatedAt.hashCode) +
    (sortOrder == null ? 0 : sortOrder!.hashCode) +
    (colorTokens.hashCode) +
    (thumbnailKey == null ? 0 : thumbnailKey!.hashCode) +
    (modes.hashCode) +
    (goodFor == null ? 0 : goodFor!.hashCode);

  @override
  String toString() => 'Game[id=$id, title=$title, titleBn=$titleBn, config=$config, updatedAt=$updatedAt, sortOrder=$sortOrder, colorTokens=$colorTokens, thumbnailKey=$thumbnailKey, modes=$modes, goodFor=$goodFor]';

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
    if (this.sortOrder != null) {
      json[r'sortOrder'] = this.sortOrder;
    } else {
      json[r'sortOrder'] = null;
    }
      json[r'colorTokens'] = this.colorTokens;
    if (this.thumbnailKey != null) {
      json[r'thumbnailKey'] = this.thumbnailKey;
    } else {
      json[r'thumbnailKey'] = null;
    }
      json[r'modes'] = this.modes;
    if (this.goodFor != null) {
      json[r'goodFor'] = this.goodFor;
    } else {
      json[r'goodFor'] = null;
    }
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
        sortOrder: mapValueOfType<int>(json, r'sortOrder'),
        colorTokens: mapCastOfType<String, String>(json, r'colorTokens') ?? const {},
        thumbnailKey: mapValueOfType<String>(json, r'thumbnailKey'),
        modes: json[r'modes'] is Iterable
            ? (json[r'modes'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        goodFor: mapValueOfType<String>(json, r'goodFor'),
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

