//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AuditLogEntry {
  /// Returns a new [AuditLogEntry] instance.
  AuditLogEntry({
    required this.id,
    required this.createdAt,
    required this.actor,
    required this.actorRole,
    required this.action,
    required this.entityType,
    required this.entityId,
    this.details,
  });

  String id;

  DateTime createdAt;

  /// Staff email, or a pseudonym for a patient
  String? actor;

  String? actorRole;

  String action;

  String entityType;

  String? entityId;

  Object? details;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AuditLogEntry &&
    other.id == id &&
    other.createdAt == createdAt &&
    other.actor == actor &&
    other.actorRole == actorRole &&
    other.action == action &&
    other.entityType == entityType &&
    other.entityId == entityId &&
    other.details == details;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (createdAt.hashCode) +
    (actor == null ? 0 : actor!.hashCode) +
    (actorRole == null ? 0 : actorRole!.hashCode) +
    (action.hashCode) +
    (entityType.hashCode) +
    (entityId == null ? 0 : entityId!.hashCode) +
    (details == null ? 0 : details!.hashCode);

  @override
  String toString() => 'AuditLogEntry[id=$id, createdAt=$createdAt, actor=$actor, actorRole=$actorRole, action=$action, entityType=$entityType, entityId=$entityId, details=$details]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
    if (this.actor != null) {
      json[r'actor'] = this.actor;
    } else {
      json[r'actor'] = null;
    }
    if (this.actorRole != null) {
      json[r'actorRole'] = this.actorRole;
    } else {
      json[r'actorRole'] = null;
    }
      json[r'action'] = this.action;
      json[r'entityType'] = this.entityType;
    if (this.entityId != null) {
      json[r'entityId'] = this.entityId;
    } else {
      json[r'entityId'] = null;
    }
    if (this.details != null) {
      json[r'details'] = this.details;
    } else {
      json[r'details'] = null;
    }
    return json;
  }

  /// Returns a new [AuditLogEntry] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AuditLogEntry? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "AuditLogEntry[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "AuditLogEntry[id]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "AuditLogEntry[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "AuditLogEntry[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'actor'), 'Required key "AuditLogEntry[actor]" is missing from JSON.');
        assert(json.containsKey(r'actorRole'), 'Required key "AuditLogEntry[actorRole]" is missing from JSON.');
        assert(json.containsKey(r'action'), 'Required key "AuditLogEntry[action]" is missing from JSON.');
        assert(json[r'action'] != null, 'Required key "AuditLogEntry[action]" has a null value in JSON.');
        assert(json.containsKey(r'entityType'), 'Required key "AuditLogEntry[entityType]" is missing from JSON.');
        assert(json[r'entityType'] != null, 'Required key "AuditLogEntry[entityType]" has a null value in JSON.');
        assert(json.containsKey(r'entityId'), 'Required key "AuditLogEntry[entityId]" is missing from JSON.');
        return true;
      }());

      return AuditLogEntry(
        id: mapValueOfType<String>(json, r'id')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        actor: mapValueOfType<String>(json, r'actor'),
        actorRole: mapValueOfType<String>(json, r'actorRole'),
        action: mapValueOfType<String>(json, r'action')!,
        entityType: mapValueOfType<String>(json, r'entityType')!,
        entityId: mapValueOfType<String>(json, r'entityId'),
        details: mapValueOfType<Object>(json, r'details'),
      );
    }
    return null;
  }

  static List<AuditLogEntry> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AuditLogEntry>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AuditLogEntry.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AuditLogEntry> mapFromJson(dynamic json) {
    final map = <String, AuditLogEntry>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AuditLogEntry.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AuditLogEntry-objects as value to a dart map
  static Map<String, List<AuditLogEntry>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AuditLogEntry>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AuditLogEntry.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'createdAt',
    'actor',
    'actorRole',
    'action',
    'entityType',
    'entityId',
  };
}

