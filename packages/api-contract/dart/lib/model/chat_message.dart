//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ChatMessage {
  /// Returns a new [ChatMessage] instance.
  ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
    required this.crisisFlag,
    this.safeboxItemShown,
  });

  String id;

  ChatMessageRoleEnum role;

  String content;

  DateTime createdAt;

  bool crisisFlag;

  String? safeboxItemShown;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ChatMessage &&
    other.id == id &&
    other.role == role &&
    other.content == content &&
    other.createdAt == createdAt &&
    other.crisisFlag == crisisFlag &&
    other.safeboxItemShown == safeboxItemShown;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (role.hashCode) +
    (content.hashCode) +
    (createdAt.hashCode) +
    (crisisFlag.hashCode) +
    (safeboxItemShown == null ? 0 : safeboxItemShown!.hashCode);

  @override
  String toString() => 'ChatMessage[id=$id, role=$role, content=$content, createdAt=$createdAt, crisisFlag=$crisisFlag, safeboxItemShown=$safeboxItemShown]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'role'] = this.role;
      json[r'content'] = this.content;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
      json[r'crisisFlag'] = this.crisisFlag;
    if (this.safeboxItemShown != null) {
      json[r'safeboxItemShown'] = this.safeboxItemShown;
    } else {
      json[r'safeboxItemShown'] = null;
    }
    return json;
  }

  /// Returns a new [ChatMessage] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ChatMessage? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "ChatMessage[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "ChatMessage[id]" has a null value in JSON.');
        assert(json.containsKey(r'role'), 'Required key "ChatMessage[role]" is missing from JSON.');
        assert(json[r'role'] != null, 'Required key "ChatMessage[role]" has a null value in JSON.');
        assert(json.containsKey(r'content'), 'Required key "ChatMessage[content]" is missing from JSON.');
        assert(json[r'content'] != null, 'Required key "ChatMessage[content]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "ChatMessage[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "ChatMessage[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'crisisFlag'), 'Required key "ChatMessage[crisisFlag]" is missing from JSON.');
        assert(json[r'crisisFlag'] != null, 'Required key "ChatMessage[crisisFlag]" has a null value in JSON.');
        return true;
      }());

      return ChatMessage(
        id: mapValueOfType<String>(json, r'id')!,
        role: ChatMessageRoleEnum.fromJson(json[r'role'])!,
        content: mapValueOfType<String>(json, r'content')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        crisisFlag: mapValueOfType<bool>(json, r'crisisFlag')!,
        safeboxItemShown: mapValueOfType<String>(json, r'safeboxItemShown'),
      );
    }
    return null;
  }

  static List<ChatMessage> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ChatMessage>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ChatMessage.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ChatMessage> mapFromJson(dynamic json) {
    final map = <String, ChatMessage>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ChatMessage.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ChatMessage-objects as value to a dart map
  static Map<String, List<ChatMessage>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ChatMessage>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ChatMessage.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'role',
    'content',
    'createdAt',
    'crisisFlag',
  };
}


enum ChatMessageRoleEnum {
  user._(r'user'),
  assistant._(r'assistant'),
  system._(r'system'),
  ;

  /// Instantiate a new enum with the provided value.
  const ChatMessageRoleEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [ChatMessageRoleEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static ChatMessageRoleEnum? fromJson(dynamic value) => ChatMessageRoleEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [ChatMessageRoleEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<ChatMessageRoleEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ChatMessageRoleEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ChatMessageRoleEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [ChatMessageRoleEnum] to String,
/// and [decode] dynamic data back to [ChatMessageRoleEnum].
class ChatMessageRoleEnumTypeTransformer {
  factory ChatMessageRoleEnumTypeTransformer() => _instance ??= const ChatMessageRoleEnumTypeTransformer._();

  const ChatMessageRoleEnumTypeTransformer._();

  String encode(ChatMessageRoleEnum data) => data._value;

  /// Returns the instance of [ChatMessageRoleEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  ChatMessageRoleEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is ChatMessageRoleEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'user': return ChatMessageRoleEnum.user;
        case r'assistant': return ChatMessageRoleEnum.assistant;
        case r'system': return ChatMessageRoleEnum.system;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static ChatMessageRoleEnumTypeTransformer? _instance;
}


