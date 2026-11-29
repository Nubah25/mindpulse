//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MedicineSuggestion {
  /// Returns a new [MedicineSuggestion] instance.
  MedicineSuggestion({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.disclaimer,
  });

  String id;

  String name;

  String category;

  String description;

  String disclaimer;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MedicineSuggestion &&
    other.id == id &&
    other.name == name &&
    other.category == category &&
    other.description == description &&
    other.disclaimer == disclaimer;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (category.hashCode) +
    (description.hashCode) +
    (disclaimer.hashCode);

  @override
  String toString() => 'MedicineSuggestion[id=$id, name=$name, category=$category, description=$description, disclaimer=$disclaimer]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'name'] = this.name;
      json[r'category'] = this.category;
      json[r'description'] = this.description;
      json[r'disclaimer'] = this.disclaimer;
    return json;
  }

  /// Returns a new [MedicineSuggestion] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MedicineSuggestion? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "MedicineSuggestion[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "MedicineSuggestion[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "MedicineSuggestion[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "MedicineSuggestion[name]" has a null value in JSON.');
        assert(json.containsKey(r'category'), 'Required key "MedicineSuggestion[category]" is missing from JSON.');
        assert(json[r'category'] != null, 'Required key "MedicineSuggestion[category]" has a null value in JSON.');
        assert(json.containsKey(r'description'), 'Required key "MedicineSuggestion[description]" is missing from JSON.');
        assert(json[r'description'] != null, 'Required key "MedicineSuggestion[description]" has a null value in JSON.');
        assert(json.containsKey(r'disclaimer'), 'Required key "MedicineSuggestion[disclaimer]" is missing from JSON.');
        assert(json[r'disclaimer'] != null, 'Required key "MedicineSuggestion[disclaimer]" has a null value in JSON.');
        return true;
      }());

      return MedicineSuggestion(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        category: mapValueOfType<String>(json, r'category')!,
        description: mapValueOfType<String>(json, r'description')!,
        disclaimer: mapValueOfType<String>(json, r'disclaimer')!,
      );
    }
    return null;
  }

  static List<MedicineSuggestion> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MedicineSuggestion>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MedicineSuggestion.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MedicineSuggestion> mapFromJson(dynamic json) {
    final map = <String, MedicineSuggestion>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MedicineSuggestion.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MedicineSuggestion-objects as value to a dart map
  static Map<String, List<MedicineSuggestion>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MedicineSuggestion>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MedicineSuggestion.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'name',
    'category',
    'description',
    'disclaimer',
  };
}

