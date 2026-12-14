//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GameSessionInput {
  /// Returns a new [GameSessionInput] instance.
  GameSessionInput({
    required this.startedAt,
    this.endedAt,
    required this.completed,
    required this.localHour,
    this.metrics = const {},
    this.freeText,
    this.mode,
    this.feelingAfter,
    this.source_,
  });

  DateTime startedAt;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  DateTime? endedAt;

  bool completed;

  /// Minimum value: 0
  /// Maximum value: 23
  int localHour;

  Map<String, Object> metrics;

  /// Only kept for games that collect free text (Echoes of Joy's reflection); runs through the crisis check.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? freeText;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? mode;

  /// Optional \"How do you feel now?\" after playing (1 low … 5 good).
  ///
  /// Minimum value: 1
  /// Maximum value: 5
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  int? feelingAfter;

  GameSessionInputSource_Enum? source_;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GameSessionInput &&
    other.startedAt == startedAt &&
    other.endedAt == endedAt &&
    other.completed == completed &&
    other.localHour == localHour &&
    _deepEquality.equals(other.metrics, metrics) &&
    other.freeText == freeText &&
    other.mode == mode &&
    other.feelingAfter == feelingAfter &&
    other.source_ == source_;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (startedAt.hashCode) +
    (endedAt == null ? 0 : endedAt!.hashCode) +
    (completed.hashCode) +
    (localHour.hashCode) +
    (metrics.hashCode) +
    (freeText == null ? 0 : freeText!.hashCode) +
    (mode == null ? 0 : mode!.hashCode) +
    (feelingAfter == null ? 0 : feelingAfter!.hashCode) +
    (source_ == null ? 0 : source_!.hashCode);

  @override
  String toString() => 'GameSessionInput[startedAt=$startedAt, endedAt=$endedAt, completed=$completed, localHour=$localHour, metrics=$metrics, freeText=$freeText, mode=$mode, feelingAfter=$feelingAfter, source_=$source_]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'startedAt'] = this.startedAt.toUtc().toIso8601String();
    if (this.endedAt != null) {
      json[r'endedAt'] = this.endedAt!.toUtc().toIso8601String();
    } else {
      json[r'endedAt'] = null;
    }
      json[r'completed'] = this.completed;
      json[r'localHour'] = this.localHour;
      json[r'metrics'] = this.metrics;
    if (this.freeText != null) {
      json[r'freeText'] = this.freeText;
    } else {
      json[r'freeText'] = null;
    }
    if (this.mode != null) {
      json[r'mode'] = this.mode;
    } else {
      json[r'mode'] = null;
    }
    if (this.feelingAfter != null) {
      json[r'feelingAfter'] = this.feelingAfter;
    } else {
      json[r'feelingAfter'] = null;
    }
    if (this.source_ != null) {
      json[r'source'] = this.source_;
    } else {
      json[r'source'] = null;
    }
    return json;
  }

  /// Returns a new [GameSessionInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GameSessionInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'startedAt'), 'Required key "GameSessionInput[startedAt]" is missing from JSON.');
        assert(json[r'startedAt'] != null, 'Required key "GameSessionInput[startedAt]" has a null value in JSON.');
        assert(json.containsKey(r'completed'), 'Required key "GameSessionInput[completed]" is missing from JSON.');
        assert(json[r'completed'] != null, 'Required key "GameSessionInput[completed]" has a null value in JSON.');
        assert(json.containsKey(r'localHour'), 'Required key "GameSessionInput[localHour]" is missing from JSON.');
        assert(json[r'localHour'] != null, 'Required key "GameSessionInput[localHour]" has a null value in JSON.');
        assert(json.containsKey(r'metrics'), 'Required key "GameSessionInput[metrics]" is missing from JSON.');
        assert(json[r'metrics'] != null, 'Required key "GameSessionInput[metrics]" has a null value in JSON.');
        return true;
      }());

      return GameSessionInput(
        startedAt: mapDateTime(json, r'startedAt', r'')!,
        endedAt: mapDateTime(json, r'endedAt', r''),
        completed: mapValueOfType<bool>(json, r'completed')!,
        localHour: mapValueOfType<int>(json, r'localHour')!,
        metrics: mapCastOfType<String, Object>(json, r'metrics')!,
        freeText: mapValueOfType<String>(json, r'freeText'),
        mode: mapValueOfType<String>(json, r'mode'),
        feelingAfter: mapValueOfType<int>(json, r'feelingAfter'),
        source_: GameSessionInputSource_Enum.fromJson(json[r'source']),
      );
    }
    return null;
  }

  static List<GameSessionInput> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameSessionInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameSessionInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GameSessionInput> mapFromJson(dynamic json) {
    final map = <String, GameSessionInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GameSessionInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GameSessionInput-objects as value to a dart map
  static Map<String, List<GameSessionInput>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<GameSessionInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GameSessionInput.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'startedAt',
    'completed',
    'localHour',
    'metrics',
  };
}


enum GameSessionInputSource_Enum {
  mobile._(r'mobile'),
  web._(r'web'),
  ;

  /// Instantiate a new enum with the provided value.
  const GameSessionInputSource_Enum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [GameSessionInputSource_Enum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static GameSessionInputSource_Enum? fromJson(dynamic value) => GameSessionInputSource_EnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [GameSessionInputSource_Enum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<GameSessionInputSource_Enum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameSessionInputSource_Enum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameSessionInputSource_Enum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [GameSessionInputSource_Enum] to String,
/// and [decode] dynamic data back to [GameSessionInputSource_Enum].
class GameSessionInputSource_EnumTypeTransformer {
  factory GameSessionInputSource_EnumTypeTransformer() => _instance ??= const GameSessionInputSource_EnumTypeTransformer._();

  const GameSessionInputSource_EnumTypeTransformer._();

  String encode(GameSessionInputSource_Enum data) => data._value;

  /// Returns the instance of [GameSessionInputSource_Enum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  GameSessionInputSource_Enum? decode(dynamic data, {bool allowNull = true}) {
    if (data is GameSessionInputSource_Enum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'mobile': return GameSessionInputSource_Enum.mobile;
        case r'web': return GameSessionInputSource_Enum.web;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static GameSessionInputSource_EnumTypeTransformer? _instance;
}


