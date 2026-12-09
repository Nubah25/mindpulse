//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ChatReply {
  /// Returns a new [ChatReply] instance.
  ChatReply({
    required this.userMessage,
    required this.assistantMessage,
    required this.riskLevel,
    this.supportEvent,
    this.safeboxSuggestion,
    this.support,
    required this.fallback,
    this.safety,
    this.musicMood,
  });

  ChatMessage userMessage;

  ChatMessage assistantMessage;

  ChatReplyRiskLevelEnum riskLevel;

  SupportEvent? supportEvent;

  SafeboxSuggestion? safeboxSuggestion;

  EmergencySupport? support;

  bool fallback;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? safety;

  /// Show a music card for this mood (only when they asked for music or accepted an offer; never on risky turns)
  MusicMood? musicMood;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ChatReply &&
    other.userMessage == userMessage &&
    other.assistantMessage == assistantMessage &&
    other.riskLevel == riskLevel &&
    other.supportEvent == supportEvent &&
    other.safeboxSuggestion == safeboxSuggestion &&
    other.support == support &&
    other.fallback == fallback &&
    other.safety == safety &&
    other.musicMood == musicMood;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (userMessage.hashCode) +
    (assistantMessage.hashCode) +
    (riskLevel.hashCode) +
    (supportEvent == null ? 0 : supportEvent!.hashCode) +
    (safeboxSuggestion == null ? 0 : safeboxSuggestion!.hashCode) +
    (support == null ? 0 : support!.hashCode) +
    (fallback.hashCode) +
    (safety == null ? 0 : safety!.hashCode) +
    (musicMood == null ? 0 : musicMood!.hashCode);

  @override
  String toString() => 'ChatReply[userMessage=$userMessage, assistantMessage=$assistantMessage, riskLevel=$riskLevel, supportEvent=$supportEvent, safeboxSuggestion=$safeboxSuggestion, support=$support, fallback=$fallback, safety=$safety, musicMood=$musicMood]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'userMessage'] = this.userMessage;
      json[r'assistantMessage'] = this.assistantMessage;
      json[r'riskLevel'] = this.riskLevel;
    if (this.supportEvent != null) {
      json[r'supportEvent'] = this.supportEvent;
    } else {
      json[r'supportEvent'] = null;
    }
    if (this.safeboxSuggestion != null) {
      json[r'safeboxSuggestion'] = this.safeboxSuggestion;
    } else {
      json[r'safeboxSuggestion'] = null;
    }
    if (this.support != null) {
      json[r'support'] = this.support;
    } else {
      json[r'support'] = null;
    }
      json[r'fallback'] = this.fallback;
    if (this.safety != null) {
      json[r'safety'] = this.safety;
    } else {
      json[r'safety'] = null;
    }
    if (this.musicMood != null) {
      json[r'musicMood'] = this.musicMood;
    } else {
      json[r'musicMood'] = null;
    }
    return json;
  }

  /// Returns a new [ChatReply] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ChatReply? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'userMessage'), 'Required key "ChatReply[userMessage]" is missing from JSON.');
        assert(json[r'userMessage'] != null, 'Required key "ChatReply[userMessage]" has a null value in JSON.');
        assert(json.containsKey(r'assistantMessage'), 'Required key "ChatReply[assistantMessage]" is missing from JSON.');
        assert(json[r'assistantMessage'] != null, 'Required key "ChatReply[assistantMessage]" has a null value in JSON.');
        assert(json.containsKey(r'riskLevel'), 'Required key "ChatReply[riskLevel]" is missing from JSON.');
        assert(json[r'riskLevel'] != null, 'Required key "ChatReply[riskLevel]" has a null value in JSON.');
        assert(json.containsKey(r'fallback'), 'Required key "ChatReply[fallback]" is missing from JSON.');
        assert(json[r'fallback'] != null, 'Required key "ChatReply[fallback]" has a null value in JSON.');
        return true;
      }());

      return ChatReply(
        userMessage: ChatMessage.fromJson(json[r'userMessage'])!,
        assistantMessage: ChatMessage.fromJson(json[r'assistantMessage'])!,
        riskLevel: ChatReplyRiskLevelEnum.fromJson(json[r'riskLevel'])!,
        supportEvent: SupportEvent.fromJson(json[r'supportEvent']),
        safeboxSuggestion: SafeboxSuggestion.fromJson(json[r'safeboxSuggestion']),
        support: EmergencySupport.fromJson(json[r'support']),
        fallback: mapValueOfType<bool>(json, r'fallback')!,
        safety: mapValueOfType<bool>(json, r'safety'),
        musicMood: MusicMood.fromJson(json[r'musicMood']),
      );
    }
    return null;
  }

  static List<ChatReply> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ChatReply>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ChatReply.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ChatReply> mapFromJson(dynamic json) {
    final map = <String, ChatReply>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ChatReply.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ChatReply-objects as value to a dart map
  static Map<String, List<ChatReply>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ChatReply>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ChatReply.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'userMessage',
    'assistantMessage',
    'riskLevel',
    'fallback',
  };
}


enum ChatReplyRiskLevelEnum {
  none._(r'none'),
  concern._(r'concern'),
  crisis._(r'crisis'),
  ;

  /// Instantiate a new enum with the provided value.
  const ChatReplyRiskLevelEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [ChatReplyRiskLevelEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static ChatReplyRiskLevelEnum? fromJson(dynamic value) => ChatReplyRiskLevelEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [ChatReplyRiskLevelEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<ChatReplyRiskLevelEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ChatReplyRiskLevelEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ChatReplyRiskLevelEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [ChatReplyRiskLevelEnum] to String,
/// and [decode] dynamic data back to [ChatReplyRiskLevelEnum].
class ChatReplyRiskLevelEnumTypeTransformer {
  factory ChatReplyRiskLevelEnumTypeTransformer() => _instance ??= const ChatReplyRiskLevelEnumTypeTransformer._();

  const ChatReplyRiskLevelEnumTypeTransformer._();

  String encode(ChatReplyRiskLevelEnum data) => data._value;

  /// Returns the instance of [ChatReplyRiskLevelEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  ChatReplyRiskLevelEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is ChatReplyRiskLevelEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'none': return ChatReplyRiskLevelEnum.none;
        case r'concern': return ChatReplyRiskLevelEnum.concern;
        case r'crisis': return ChatReplyRiskLevelEnum.crisis;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static ChatReplyRiskLevelEnumTypeTransformer? _instance;
}


