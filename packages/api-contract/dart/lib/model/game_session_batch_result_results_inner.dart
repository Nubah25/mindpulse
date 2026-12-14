//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GameSessionBatchResultResultsInner {
  /// Returns a new [GameSessionBatchResultResultsInner] instance.
  GameSessionBatchResultResultsInner({
    required this.clientId,
    required this.status,
    this.error,
    this.message,
    this.session,
    this.riskLevel,
    this.supportEvent,
  });

  String clientId;

  GameSessionBatchResultResultsInnerStatusEnum status;

  /// not_found, game_retired or validation_error
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? error;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? message;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  GameSessionBatchResultResultsInnerSession? session;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? riskLevel;

  SupportEvent? supportEvent;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GameSessionBatchResultResultsInner &&
    other.clientId == clientId &&
    other.status == status &&
    other.error == error &&
    other.message == message &&
    other.session == session &&
    other.riskLevel == riskLevel &&
    other.supportEvent == supportEvent;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (clientId.hashCode) +
    (status.hashCode) +
    (error == null ? 0 : error!.hashCode) +
    (message == null ? 0 : message!.hashCode) +
    (session == null ? 0 : session!.hashCode) +
    (riskLevel == null ? 0 : riskLevel!.hashCode) +
    (supportEvent == null ? 0 : supportEvent!.hashCode);

  @override
  String toString() => 'GameSessionBatchResultResultsInner[clientId=$clientId, status=$status, error=$error, message=$message, session=$session, riskLevel=$riskLevel, supportEvent=$supportEvent]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'clientId'] = this.clientId;
      json[r'status'] = this.status;
    if (this.error != null) {
      json[r'error'] = this.error;
    } else {
      json[r'error'] = null;
    }
    if (this.message != null) {
      json[r'message'] = this.message;
    } else {
      json[r'message'] = null;
    }
    if (this.session != null) {
      json[r'session'] = this.session;
    } else {
      json[r'session'] = null;
    }
    if (this.riskLevel != null) {
      json[r'riskLevel'] = this.riskLevel;
    } else {
      json[r'riskLevel'] = null;
    }
    if (this.supportEvent != null) {
      json[r'supportEvent'] = this.supportEvent;
    } else {
      json[r'supportEvent'] = null;
    }
    return json;
  }

  /// Returns a new [GameSessionBatchResultResultsInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GameSessionBatchResultResultsInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'clientId'), 'Required key "GameSessionBatchResultResultsInner[clientId]" is missing from JSON.');
        assert(json[r'clientId'] != null, 'Required key "GameSessionBatchResultResultsInner[clientId]" has a null value in JSON.');
        assert(json.containsKey(r'status'), 'Required key "GameSessionBatchResultResultsInner[status]" is missing from JSON.');
        assert(json[r'status'] != null, 'Required key "GameSessionBatchResultResultsInner[status]" has a null value in JSON.');
        return true;
      }());

      return GameSessionBatchResultResultsInner(
        clientId: mapValueOfType<String>(json, r'clientId')!,
        status: GameSessionBatchResultResultsInnerStatusEnum.fromJson(json[r'status'])!,
        error: mapValueOfType<String>(json, r'error'),
        message: mapValueOfType<String>(json, r'message'),
        session: GameSessionBatchResultResultsInnerSession.fromJson(json[r'session']),
        riskLevel: mapValueOfType<String>(json, r'riskLevel'),
        supportEvent: SupportEvent.fromJson(json[r'supportEvent']),
      );
    }
    return null;
  }

  static List<GameSessionBatchResultResultsInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameSessionBatchResultResultsInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameSessionBatchResultResultsInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GameSessionBatchResultResultsInner> mapFromJson(dynamic json) {
    final map = <String, GameSessionBatchResultResultsInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GameSessionBatchResultResultsInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GameSessionBatchResultResultsInner-objects as value to a dart map
  static Map<String, List<GameSessionBatchResultResultsInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<GameSessionBatchResultResultsInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GameSessionBatchResultResultsInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'clientId',
    'status',
  };
}


enum GameSessionBatchResultResultsInnerStatusEnum {
  created._(r'created'),
  duplicate._(r'duplicate'),
  rejected._(r'rejected'),
  ;

  /// Instantiate a new enum with the provided value.
  const GameSessionBatchResultResultsInnerStatusEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [GameSessionBatchResultResultsInnerStatusEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static GameSessionBatchResultResultsInnerStatusEnum? fromJson(dynamic value) => GameSessionBatchResultResultsInnerStatusEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [GameSessionBatchResultResultsInnerStatusEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<GameSessionBatchResultResultsInnerStatusEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameSessionBatchResultResultsInnerStatusEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameSessionBatchResultResultsInnerStatusEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [GameSessionBatchResultResultsInnerStatusEnum] to String,
/// and [decode] dynamic data back to [GameSessionBatchResultResultsInnerStatusEnum].
class GameSessionBatchResultResultsInnerStatusEnumTypeTransformer {
  factory GameSessionBatchResultResultsInnerStatusEnumTypeTransformer() => _instance ??= const GameSessionBatchResultResultsInnerStatusEnumTypeTransformer._();

  const GameSessionBatchResultResultsInnerStatusEnumTypeTransformer._();

  String encode(GameSessionBatchResultResultsInnerStatusEnum data) => data._value;

  /// Returns the instance of [GameSessionBatchResultResultsInnerStatusEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  GameSessionBatchResultResultsInnerStatusEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is GameSessionBatchResultResultsInnerStatusEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'created': return GameSessionBatchResultResultsInnerStatusEnum.created;
        case r'duplicate': return GameSessionBatchResultResultsInnerStatusEnum.duplicate;
        case r'rejected': return GameSessionBatchResultResultsInnerStatusEnum.rejected;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static GameSessionBatchResultResultsInnerStatusEnumTypeTransformer? _instance;
}


