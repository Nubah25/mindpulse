//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AdminListMusicCategories200Response {
  /// Returns a new [AdminListMusicCategories200Response] instance.
  AdminListMusicCategories200Response({
    this.categories = const [],
  });

  List<MusicCategorySetting> categories;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AdminListMusicCategories200Response &&
    _deepEquality.equals(other.categories, categories);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (categories.hashCode);

  @override
  String toString() => 'AdminListMusicCategories200Response[categories=$categories]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'categories'] = this.categories;
    return json;
  }

  /// Returns a new [AdminListMusicCategories200Response] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AdminListMusicCategories200Response? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'categories'), 'Required key "AdminListMusicCategories200Response[categories]" is missing from JSON.');
        assert(json[r'categories'] != null, 'Required key "AdminListMusicCategories200Response[categories]" has a null value in JSON.');
        return true;
      }());

      return AdminListMusicCategories200Response(
        categories: MusicCategorySetting.listFromJson(json[r'categories']),
      );
    }
    return null;
  }

  static List<AdminListMusicCategories200Response> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AdminListMusicCategories200Response>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AdminListMusicCategories200Response.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AdminListMusicCategories200Response> mapFromJson(dynamic json) {
    final map = <String, AdminListMusicCategories200Response>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AdminListMusicCategories200Response.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AdminListMusicCategories200Response-objects as value to a dart map
  static Map<String, List<AdminListMusicCategories200Response>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AdminListMusicCategories200Response>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AdminListMusicCategories200Response.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'categories',
  };
}

