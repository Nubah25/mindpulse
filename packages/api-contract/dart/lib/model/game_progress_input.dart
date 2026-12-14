//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GameProgressInput {
  /// Returns a new [GameProgressInput] instance.
  GameProgressInput({
    this.state = const {},
    required this.updatedAt,
    this.platform,
  });

  Map<String, Object> state;

  DateTime updatedAt;

  GameProgressInputPlatformEnum? platform;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GameProgressInput &&
    _deepEquality.equals(other.state, state) &&
    other.updatedAt == updatedAt &&
    other.platform == platform;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (state.hashCode) +
    (updatedAt.hashCode) +
    (platform == null ? 0 : platform!.hashCode);

  @override
  String toString() => 'GameProgressInput[state=$state, updatedAt=$updatedAt, platform=$platform]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'state'] = this.state;
      json[r'updatedAt'] = this.updatedAt.toUtc().toIso8601String();
    if (this.platform != null) {
      json[r'platform'] = this.platform;
    } else {
      json[r'platform'] = null;
    }
    return json;
  }

  /// Returns a new [GameProgressInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GameProgressInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'state'), 'Required key "GameProgressInput[state]" is missing from JSON.');
        assert(json[r'state'] != null, 'Required key "GameProgressInput[state]" has a null value in JSON.');
        assert(json.containsKey(r'updatedAt'), 'Required key "GameProgressInput[updatedAt]" is missing from JSON.');
        assert(json[r'updatedAt'] != null, 'Required key "GameProgressInput[updatedAt]" has a null value in JSON.');
        return true;
      }());

      return GameProgressInput(
        state: mapCastOfType<String, Object>(json, r'state')!,
        updatedAt: mapDateTime(json, r'updatedAt', r'')!,
        platform: GameProgressInputPlatformEnum.fromJson(json[r'platform']),
      );
    }
    return null;
  }

  static List<GameProgressInput> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameProgressInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameProgressInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GameProgressInput> mapFromJson(dynamic json) {
    final map = <String, GameProgressInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GameProgressInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GameProgressInput-objects as value to a dart map
  static Map<String, List<GameProgressInput>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<GameProgressInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GameProgressInput.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'state',
    'updatedAt',
  };
}


enum GameProgressInputPlatformEnum {
  mobile._(r'mobile'),
  web._(r'web'),
  ;

  /// Instantiate a new enum with the provided value.
  const GameProgressInputPlatformEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [GameProgressInputPlatformEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static GameProgressInputPlatformEnum? fromJson(dynamic value) => GameProgressInputPlatformEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [GameProgressInputPlatformEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<GameProgressInputPlatformEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameProgressInputPlatformEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameProgressInputPlatformEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [GameProgressInputPlatformEnum] to String,
/// and [decode] dynamic data back to [GameProgressInputPlatformEnum].
class GameProgressInputPlatformEnumTypeTransformer {
  factory GameProgressInputPlatformEnumTypeTransformer() => _instance ??= const GameProgressInputPlatformEnumTypeTransformer._();

  const GameProgressInputPlatformEnumTypeTransformer._();

  String encode(GameProgressInputPlatformEnum data) => data._value;

  /// Returns the instance of [GameProgressInputPlatformEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  GameProgressInputPlatformEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is GameProgressInputPlatformEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'mobile': return GameProgressInputPlatformEnum.mobile;
        case r'web': return GameProgressInputPlatformEnum.web;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static GameProgressInputPlatformEnumTypeTransformer? _instance;
}


