//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AuditLogPage {
  /// Returns a new [AuditLogPage] instance.
  AuditLogPage({
    this.items = const [],
    required this.nextBefore,
    this.entityTypes = const [],
    this.actions = const [],
  });

  List<AuditLogEntry> items;

  String? nextBefore;

  List<String> entityTypes;

  List<String> actions;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AuditLogPage &&
    _deepEquality.equals(other.items, items) &&
    other.nextBefore == nextBefore &&
    _deepEquality.equals(other.entityTypes, entityTypes) &&
    _deepEquality.equals(other.actions, actions);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (items.hashCode) +
    (nextBefore == null ? 0 : nextBefore!.hashCode) +
    (entityTypes.hashCode) +
    (actions.hashCode);

  @override
  String toString() => 'AuditLogPage[items=$items, nextBefore=$nextBefore, entityTypes=$entityTypes, actions=$actions]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'items'] = this.items;
    if (this.nextBefore != null) {
      json[r'nextBefore'] = this.nextBefore;
    } else {
      json[r'nextBefore'] = null;
    }
      json[r'entityTypes'] = this.entityTypes;
      json[r'actions'] = this.actions;
    return json;
  }

  /// Returns a new [AuditLogPage] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AuditLogPage? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'items'), 'Required key "AuditLogPage[items]" is missing from JSON.');
        assert(json[r'items'] != null, 'Required key "AuditLogPage[items]" has a null value in JSON.');
        assert(json.containsKey(r'nextBefore'), 'Required key "AuditLogPage[nextBefore]" is missing from JSON.');
        assert(json.containsKey(r'entityTypes'), 'Required key "AuditLogPage[entityTypes]" is missing from JSON.');
        assert(json[r'entityTypes'] != null, 'Required key "AuditLogPage[entityTypes]" has a null value in JSON.');
        assert(json.containsKey(r'actions'), 'Required key "AuditLogPage[actions]" is missing from JSON.');
        assert(json[r'actions'] != null, 'Required key "AuditLogPage[actions]" has a null value in JSON.');
        return true;
      }());

      return AuditLogPage(
        items: AuditLogEntry.listFromJson(json[r'items']),
        nextBefore: mapValueOfType<String>(json, r'nextBefore'),
        entityTypes: json[r'entityTypes'] is Iterable
            ? (json[r'entityTypes'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        actions: json[r'actions'] is Iterable
            ? (json[r'actions'] as Iterable).cast<String>().toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<AuditLogPage> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AuditLogPage>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AuditLogPage.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AuditLogPage> mapFromJson(dynamic json) {
    final map = <String, AuditLogPage>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AuditLogPage.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AuditLogPage-objects as value to a dart map
  static Map<String, List<AuditLogPage>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AuditLogPage>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AuditLogPage.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'items',
    'nextBefore',
    'entityTypes',
    'actions',
  };
}

