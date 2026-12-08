//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ChatbotVolume {
  /// Returns a new [ChatbotVolume] instance.
  ChatbotVolume({
    required this.messages,
    required this.conversations,
    required this.users,
    required this.flagged,
  });

  int messages;

  int conversations;

  int users;

  int flagged;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ChatbotVolume &&
    other.messages == messages &&
    other.conversations == conversations &&
    other.users == users &&
    other.flagged == flagged;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (messages.hashCode) +
    (conversations.hashCode) +
    (users.hashCode) +
    (flagged.hashCode);

  @override
  String toString() => 'ChatbotVolume[messages=$messages, conversations=$conversations, users=$users, flagged=$flagged]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'messages'] = this.messages;
      json[r'conversations'] = this.conversations;
      json[r'users'] = this.users;
      json[r'flagged'] = this.flagged;
    return json;
  }

  /// Returns a new [ChatbotVolume] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ChatbotVolume? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'messages'), 'Required key "ChatbotVolume[messages]" is missing from JSON.');
        assert(json[r'messages'] != null, 'Required key "ChatbotVolume[messages]" has a null value in JSON.');
        assert(json.containsKey(r'conversations'), 'Required key "ChatbotVolume[conversations]" is missing from JSON.');
        assert(json[r'conversations'] != null, 'Required key "ChatbotVolume[conversations]" has a null value in JSON.');
        assert(json.containsKey(r'users'), 'Required key "ChatbotVolume[users]" is missing from JSON.');
        assert(json[r'users'] != null, 'Required key "ChatbotVolume[users]" has a null value in JSON.');
        assert(json.containsKey(r'flagged'), 'Required key "ChatbotVolume[flagged]" is missing from JSON.');
        assert(json[r'flagged'] != null, 'Required key "ChatbotVolume[flagged]" has a null value in JSON.');
        return true;
      }());

      return ChatbotVolume(
        messages: mapValueOfType<int>(json, r'messages')!,
        conversations: mapValueOfType<int>(json, r'conversations')!,
        users: mapValueOfType<int>(json, r'users')!,
        flagged: mapValueOfType<int>(json, r'flagged')!,
      );
    }
    return null;
  }

  static List<ChatbotVolume> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ChatbotVolume>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ChatbotVolume.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ChatbotVolume> mapFromJson(dynamic json) {
    final map = <String, ChatbotVolume>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ChatbotVolume.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ChatbotVolume-objects as value to a dart map
  static Map<String, List<ChatbotVolume>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ChatbotVolume>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ChatbotVolume.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'messages',
    'conversations',
    'users',
    'flagged',
  };
}

