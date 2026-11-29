//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Conversation {
  /// Returns a new [Conversation] instance.
  Conversation({
    required this.id,
    required this.startedAt,
    required this.source_,
    this.messages = const [],
  });

  String id;

  DateTime startedAt;

  String source_;

  List<ChatMessage> messages;

  @override
  bool operator ==(Object other) => identical(this, other) || other is Conversation &&
    other.id == id &&
    other.startedAt == startedAt &&
    other.source_ == source_ &&
    _deepEquality.equals(other.messages, messages);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (startedAt.hashCode) +
    (source_.hashCode) +
    (messages.hashCode);

  @override
  String toString() => 'Conversation[id=$id, startedAt=$startedAt, source_=$source_, messages=$messages]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'startedAt'] = this.startedAt.toUtc().toIso8601String();
      json[r'source'] = this.source_;
      json[r'messages'] = this.messages;
    return json;
  }

  /// Returns a new [Conversation] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Conversation? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "Conversation[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "Conversation[id]" has a null value in JSON.');
        assert(json.containsKey(r'startedAt'), 'Required key "Conversation[startedAt]" is missing from JSON.');
        assert(json[r'startedAt'] != null, 'Required key "Conversation[startedAt]" has a null value in JSON.');
        assert(json.containsKey(r'source'), 'Required key "Conversation[source]" is missing from JSON.');
        assert(json[r'source'] != null, 'Required key "Conversation[source]" has a null value in JSON.');
        return true;
      }());

      return Conversation(
        id: mapValueOfType<String>(json, r'id')!,
        startedAt: mapDateTime(json, r'startedAt', r'')!,
        source_: mapValueOfType<String>(json, r'source')!,
        messages: ChatMessage.listFromJson(json[r'messages']),
      );
    }
    return null;
  }

  static List<Conversation> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <Conversation>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Conversation.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Conversation> mapFromJson(dynamic json) {
    final map = <String, Conversation>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Conversation.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Conversation-objects as value to a dart map
  static Map<String, List<Conversation>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<Conversation>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Conversation.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'startedAt',
    'source',
  };
}

