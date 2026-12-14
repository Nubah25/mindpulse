//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GameSessionBatchItem {
  /// Returns a new [GameSessionBatchItem] instance.
  GameSessionBatchItem({
    required this.startedAt,
    this.endedAt,
    required this.completed,
    required this.localHour,
    this.metrics = const {},
    this.freeText,
    this.mode,
    this.feelingAfter,
    this.source_,
    required this.clientId,
    required this.gameId,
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

  GameSessionBatchItemSource_Enum? source_;

  /// Generated on the device, so an offline batch sent twice is stored once.
  String clientId;

  String gameId;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GameSessionBatchItem &&
    other.startedAt == startedAt &&
    other.endedAt == endedAt &&
    other.completed == completed &&
    other.localHour == localHour &&
    _deepEquality.equals(other.metrics, metrics) &&
    other.freeText == freeText &&
    other.mode == mode &&
    other.feelingAfter == feelingAfter &&
    other.source_ == source_ &&
    other.clientId == clientId &&
    other.gameId == gameId;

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
    (source_ == null ? 0 : source_!.hashCode) +
    (clientId.hashCode) +
    (gameId.hashCode);

  @override
  String toString() => 'GameSessionBatchItem[startedAt=$startedAt, endedAt=$endedAt, completed=$completed, localHour=$localHour, metrics=$metrics, freeText=$freeText, mode=$mode, feelingAfter=$feelingAfter, source_=$source_, clientId=$clientId, gameId=$gameId]';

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
      json[r'clientId'] = this.clientId;
      json[r'gameId'] = this.gameId;
    return json;
  }

  /// Returns a new [GameSessionBatchItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GameSessionBatchItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'startedAt'), 'Required key "GameSessionBatchItem[startedAt]" is missing from JSON.');
        assert(json[r'startedAt'] != null, 'Required key "GameSessionBatchItem[startedAt]" has a null value in JSON.');
        assert(json.containsKey(r'completed'), 'Required key "GameSessionBatchItem[completed]" is missing from JSON.');
        assert(json[r'completed'] != null, 'Required key "GameSessionBatchItem[completed]" has a null value in JSON.');
        assert(json.containsKey(r'localHour'), 'Required key "GameSessionBatchItem[localHour]" is missing from JSON.');
        assert(json[r'localHour'] != null, 'Required key "GameSessionBatchItem[localHour]" has a null value in JSON.');
        assert(json.containsKey(r'metrics'), 'Required key "GameSessionBatchItem[metrics]" is missing from JSON.');
        assert(json[r'metrics'] != null, 'Required key "GameSessionBatchItem[metrics]" has a null value in JSON.');
        assert(json.containsKey(r'clientId'), 'Required key "GameSessionBatchItem[clientId]" is missing from JSON.');
        assert(json[r'clientId'] != null, 'Required key "GameSessionBatchItem[clientId]" has a null value in JSON.');
        assert(json.containsKey(r'gameId'), 'Required key "GameSessionBatchItem[gameId]" is missing from JSON.');
        assert(json[r'gameId'] != null, 'Required key "GameSessionBatchItem[gameId]" has a null value in JSON.');
        return true;
      }());

      return GameSessionBatchItem(
        startedAt: mapDateTime(json, r'startedAt', r'')!,
        endedAt: mapDateTime(json, r'endedAt', r''),
        completed: mapValueOfType<bool>(json, r'completed')!,
        localHour: mapValueOfType<int>(json, r'localHour')!,
        metrics: mapCastOfType<String, Object>(json, r'metrics')!,
        freeText: mapValueOfType<String>(json, r'freeText'),
        mode: mapValueOfType<String>(json, r'mode'),
        feelingAfter: mapValueOfType<int>(json, r'feelingAfter'),
        source_: GameSessionBatchItemSource_Enum.fromJson(json[r'source']),
        clientId: mapValueOfType<String>(json, r'clientId')!,
        gameId: mapValueOfType<String>(json, r'gameId')!,
      );
    }
    return null;
  }

  static List<GameSessionBatchItem> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameSessionBatchItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameSessionBatchItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GameSessionBatchItem> mapFromJson(dynamic json) {
    final map = <String, GameSessionBatchItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GameSessionBatchItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GameSessionBatchItem-objects as value to a dart map
  static Map<String, List<GameSessionBatchItem>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<GameSessionBatchItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GameSessionBatchItem.listFromJson(entry.value, growable: growable,);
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
    'clientId',
    'gameId',
  };
}


enum GameSessionBatchItemSource_Enum {
  mobile._(r'mobile'),
  web._(r'web'),
  ;

  /// Instantiate a new enum with the provided value.
  const GameSessionBatchItemSource_Enum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [GameSessionBatchItemSource_Enum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static GameSessionBatchItemSource_Enum? fromJson(dynamic value) => GameSessionBatchItemSource_EnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [GameSessionBatchItemSource_Enum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<GameSessionBatchItemSource_Enum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameSessionBatchItemSource_Enum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameSessionBatchItemSource_Enum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [GameSessionBatchItemSource_Enum] to String,
/// and [decode] dynamic data back to [GameSessionBatchItemSource_Enum].
class GameSessionBatchItemSource_EnumTypeTransformer {
  factory GameSessionBatchItemSource_EnumTypeTransformer() => _instance ??= const GameSessionBatchItemSource_EnumTypeTransformer._();

  const GameSessionBatchItemSource_EnumTypeTransformer._();

  String encode(GameSessionBatchItemSource_Enum data) => data._value;

  /// Returns the instance of [GameSessionBatchItemSource_Enum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  GameSessionBatchItemSource_Enum? decode(dynamic data, {bool allowNull = true}) {
    if (data is GameSessionBatchItemSource_Enum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'mobile': return GameSessionBatchItemSource_Enum.mobile;
        case r'web': return GameSessionBatchItemSource_Enum.web;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static GameSessionBatchItemSource_EnumTypeTransformer? _instance;
}


