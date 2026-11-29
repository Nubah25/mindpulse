//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ConversationSummary {
  /// Returns a new [ConversationSummary] instance.
  ConversationSummary({
    required this.id,
    required this.startedAt,
    required this.updatedAt,
    required this.source_,
    required this.messageCount,
  });

  String id;

  DateTime startedAt;

  DateTime updatedAt;

  String source_;

  int messageCount;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ConversationSummary &&
    other.id == id &&
    other.startedAt == startedAt &&
    other.updatedAt == updatedAt &&
    other.source_ == source_ &&
    other.messageCount == messageCount;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (startedAt.hashCode) +
    (updatedAt.hashCode) +
    (source_.hashCode) +
    (messageCount.hashCode);

  @override
  String toString() => 'ConversationSummary[id=$id, startedAt=$startedAt, updatedAt=$updatedAt, source_=$source_, messageCount=$messageCount]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'startedAt'] = this.startedAt.toUtc().toIso8601String();
      json[r'updatedAt'] = this.updatedAt.toUtc().toIso8601String();
      json[r'source'] = this.source_;
      json[r'messageCount'] = this.messageCount;
    return json;
  }

  /// Returns a new [ConversationSummary] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ConversationSummary? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "ConversationSummary[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "ConversationSummary[id]" has a null value in JSON.');
        assert(json.containsKey(r'startedAt'), 'Required key "ConversationSummary[startedAt]" is missing from JSON.');
        assert(json[r'startedAt'] != null, 'Required key "ConversationSummary[startedAt]" has a null value in JSON.');
        assert(json.containsKey(r'updatedAt'), 'Required key "ConversationSummary[updatedAt]" is missing from JSON.');
        assert(json[r'updatedAt'] != null, 'Required key "ConversationSummary[updatedAt]" has a null value in JSON.');
        assert(json.containsKey(r'source'), 'Required key "ConversationSummary[source]" is missing from JSON.');
        assert(json[r'source'] != null, 'Required key "ConversationSummary[source]" has a null value in JSON.');
        assert(json.containsKey(r'messageCount'), 'Required key "ConversationSummary[messageCount]" is missing from JSON.');
        assert(json[r'messageCount'] != null, 'Required key "ConversationSummary[messageCount]" has a null value in JSON.');
        return true;
      }());

      return ConversationSummary(
        id: mapValueOfType<String>(json, r'id')!,
        startedAt: mapDateTime(json, r'startedAt', r'')!,
        updatedAt: mapDateTime(json, r'updatedAt', r'')!,
        source_: mapValueOfType<String>(json, r'source')!,
        messageCount: mapValueOfType<int>(json, r'messageCount')!,
      );
    }
    return null;
  }

  static List<ConversationSummary> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ConversationSummary>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ConversationSummary.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ConversationSummary> mapFromJson(dynamic json) {
    final map = <String, ConversationSummary>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ConversationSummary.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ConversationSummary-objects as value to a dart map
  static Map<String, List<ConversationSummary>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ConversationSummary>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ConversationSummary.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'startedAt',
    'updatedAt',
    'source',
    'messageCount',
  };
}

