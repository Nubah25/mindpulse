//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AdminCreateQuestionSetVersion201Response {
  /// Returns a new [AdminCreateQuestionSetVersion201Response] instance.
  AdminCreateQuestionSetVersion201Response({
    required this.id,
    required this.type,
    required this.version,
    required this.isActive,
  });

  String id;

  String type;

  int version;

  bool isActive;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AdminCreateQuestionSetVersion201Response &&
    other.id == id &&
    other.type == type &&
    other.version == version &&
    other.isActive == isActive;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (type.hashCode) +
    (version.hashCode) +
    (isActive.hashCode);

  @override
  String toString() => 'AdminCreateQuestionSetVersion201Response[id=$id, type=$type, version=$version, isActive=$isActive]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'type'] = this.type;
      json[r'version'] = this.version;
      json[r'isActive'] = this.isActive;
    return json;
  }

  /// Returns a new [AdminCreateQuestionSetVersion201Response] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AdminCreateQuestionSetVersion201Response? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "AdminCreateQuestionSetVersion201Response[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "AdminCreateQuestionSetVersion201Response[id]" has a null value in JSON.');
        assert(json.containsKey(r'type'), 'Required key "AdminCreateQuestionSetVersion201Response[type]" is missing from JSON.');
        assert(json[r'type'] != null, 'Required key "AdminCreateQuestionSetVersion201Response[type]" has a null value in JSON.');
        assert(json.containsKey(r'version'), 'Required key "AdminCreateQuestionSetVersion201Response[version]" is missing from JSON.');
        assert(json[r'version'] != null, 'Required key "AdminCreateQuestionSetVersion201Response[version]" has a null value in JSON.');
        assert(json.containsKey(r'isActive'), 'Required key "AdminCreateQuestionSetVersion201Response[isActive]" is missing from JSON.');
        assert(json[r'isActive'] != null, 'Required key "AdminCreateQuestionSetVersion201Response[isActive]" has a null value in JSON.');
        return true;
      }());

      return AdminCreateQuestionSetVersion201Response(
        id: mapValueOfType<String>(json, r'id')!,
        type: mapValueOfType<String>(json, r'type')!,
        version: mapValueOfType<int>(json, r'version')!,
        isActive: mapValueOfType<bool>(json, r'isActive')!,
      );
    }
    return null;
  }

  static List<AdminCreateQuestionSetVersion201Response> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AdminCreateQuestionSetVersion201Response>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AdminCreateQuestionSetVersion201Response.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AdminCreateQuestionSetVersion201Response> mapFromJson(dynamic json) {
    final map = <String, AdminCreateQuestionSetVersion201Response>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AdminCreateQuestionSetVersion201Response.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AdminCreateQuestionSetVersion201Response-objects as value to a dart map
  static Map<String, List<AdminCreateQuestionSetVersion201Response>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AdminCreateQuestionSetVersion201Response>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AdminCreateQuestionSetVersion201Response.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'type',
    'version',
    'isActive',
  };
}

