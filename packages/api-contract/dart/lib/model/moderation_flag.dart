//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ModerationFlag {
  /// Returns a new [ModerationFlag] instance.
  ModerationFlag({
    required this.id,
    required this.subject,
    required this.sourceType,
    required this.reason,
    required this.status,
    required this.createdAt,
    required this.resolvedAt,
  });

  String id;

  /// Pseudonym (P-XXXXXX), never a name or email
  String? subject;

  ModerationFlagSourceTypeEnum sourceType;

  String reason;

  ModerationFlagStatusEnum status;

  DateTime createdAt;

  DateTime? resolvedAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ModerationFlag &&
    other.id == id &&
    other.subject == subject &&
    other.sourceType == sourceType &&
    other.reason == reason &&
    other.status == status &&
    other.createdAt == createdAt &&
    other.resolvedAt == resolvedAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (subject == null ? 0 : subject!.hashCode) +
    (sourceType.hashCode) +
    (reason.hashCode) +
    (status.hashCode) +
    (createdAt.hashCode) +
    (resolvedAt == null ? 0 : resolvedAt!.hashCode);

  @override
  String toString() => 'ModerationFlag[id=$id, subject=$subject, sourceType=$sourceType, reason=$reason, status=$status, createdAt=$createdAt, resolvedAt=$resolvedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
    if (this.subject != null) {
      json[r'subject'] = this.subject;
    } else {
      json[r'subject'] = null;
    }
      json[r'sourceType'] = this.sourceType;
      json[r'reason'] = this.reason;
      json[r'status'] = this.status;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
    if (this.resolvedAt != null) {
      json[r'resolvedAt'] = this.resolvedAt!.toUtc().toIso8601String();
    } else {
      json[r'resolvedAt'] = null;
    }
    return json;
  }

  /// Returns a new [ModerationFlag] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ModerationFlag? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "ModerationFlag[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "ModerationFlag[id]" has a null value in JSON.');
        assert(json.containsKey(r'subject'), 'Required key "ModerationFlag[subject]" is missing from JSON.');
        assert(json.containsKey(r'sourceType'), 'Required key "ModerationFlag[sourceType]" is missing from JSON.');
        assert(json[r'sourceType'] != null, 'Required key "ModerationFlag[sourceType]" has a null value in JSON.');
        assert(json.containsKey(r'reason'), 'Required key "ModerationFlag[reason]" is missing from JSON.');
        assert(json[r'reason'] != null, 'Required key "ModerationFlag[reason]" has a null value in JSON.');
        assert(json.containsKey(r'status'), 'Required key "ModerationFlag[status]" is missing from JSON.');
        assert(json[r'status'] != null, 'Required key "ModerationFlag[status]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "ModerationFlag[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "ModerationFlag[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'resolvedAt'), 'Required key "ModerationFlag[resolvedAt]" is missing from JSON.');
        return true;
      }());

      return ModerationFlag(
        id: mapValueOfType<String>(json, r'id')!,
        subject: mapValueOfType<String>(json, r'subject'),
        sourceType: ModerationFlagSourceTypeEnum.fromJson(json[r'sourceType'])!,
        reason: mapValueOfType<String>(json, r'reason')!,
        status: ModerationFlagStatusEnum.fromJson(json[r'status'])!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        resolvedAt: mapDateTime(json, r'resolvedAt', r''),
      );
    }
    return null;
  }

  static List<ModerationFlag> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ModerationFlag>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ModerationFlag.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ModerationFlag> mapFromJson(dynamic json) {
    final map = <String, ModerationFlag>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ModerationFlag.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ModerationFlag-objects as value to a dart map
  static Map<String, List<ModerationFlag>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ModerationFlag>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ModerationFlag.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'subject',
    'sourceType',
    'reason',
    'status',
    'createdAt',
    'resolvedAt',
  };
}


enum ModerationFlagSourceTypeEnum {
  journal._(r'journal'),
  chat._(r'chat'),
  game._(r'game'),
  ;

  /// Instantiate a new enum with the provided value.
  const ModerationFlagSourceTypeEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [ModerationFlagSourceTypeEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static ModerationFlagSourceTypeEnum? fromJson(dynamic value) => ModerationFlagSourceTypeEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [ModerationFlagSourceTypeEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<ModerationFlagSourceTypeEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ModerationFlagSourceTypeEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ModerationFlagSourceTypeEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [ModerationFlagSourceTypeEnum] to String,
/// and [decode] dynamic data back to [ModerationFlagSourceTypeEnum].
class ModerationFlagSourceTypeEnumTypeTransformer {
  factory ModerationFlagSourceTypeEnumTypeTransformer() => _instance ??= const ModerationFlagSourceTypeEnumTypeTransformer._();

  const ModerationFlagSourceTypeEnumTypeTransformer._();

  String encode(ModerationFlagSourceTypeEnum data) => data._value;

  /// Returns the instance of [ModerationFlagSourceTypeEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  ModerationFlagSourceTypeEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is ModerationFlagSourceTypeEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'journal': return ModerationFlagSourceTypeEnum.journal;
        case r'chat': return ModerationFlagSourceTypeEnum.chat;
        case r'game': return ModerationFlagSourceTypeEnum.game;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static ModerationFlagSourceTypeEnumTypeTransformer? _instance;
}



enum ModerationFlagStatusEnum {
  open._(r'open'),
  reviewed._(r'reviewed'),
  dismissed._(r'dismissed'),
  ;

  /// Instantiate a new enum with the provided value.
  const ModerationFlagStatusEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [ModerationFlagStatusEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static ModerationFlagStatusEnum? fromJson(dynamic value) => ModerationFlagStatusEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [ModerationFlagStatusEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<ModerationFlagStatusEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ModerationFlagStatusEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ModerationFlagStatusEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [ModerationFlagStatusEnum] to String,
/// and [decode] dynamic data back to [ModerationFlagStatusEnum].
class ModerationFlagStatusEnumTypeTransformer {
  factory ModerationFlagStatusEnumTypeTransformer() => _instance ??= const ModerationFlagStatusEnumTypeTransformer._();

  const ModerationFlagStatusEnumTypeTransformer._();

  String encode(ModerationFlagStatusEnum data) => data._value;

  /// Returns the instance of [ModerationFlagStatusEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  ModerationFlagStatusEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is ModerationFlagStatusEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'open': return ModerationFlagStatusEnum.open;
        case r'reviewed': return ModerationFlagStatusEnum.reviewed;
        case r'dismissed': return ModerationFlagStatusEnum.dismissed;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static ModerationFlagStatusEnumTypeTransformer? _instance;
}


