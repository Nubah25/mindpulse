//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MedicineLibraryInput {
  /// Returns a new [MedicineLibraryInput] instance.
  MedicineLibraryInput({
    required this.name,
    required this.category,
    required this.description,
    this.minAge,
    this.interactsWith = const [],
    this.contraindicatedAllergies = const [],
    this.isPrescriptionOnly,
    this.disclaimer,
  });

  String name;

  String category;

  String description;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  int? minAge;

  List<String> interactsWith;

  List<String> contraindicatedAllergies;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? isPrescriptionOnly;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? disclaimer;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MedicineLibraryInput &&
    other.name == name &&
    other.category == category &&
    other.description == description &&
    other.minAge == minAge &&
    _deepEquality.equals(other.interactsWith, interactsWith) &&
    _deepEquality.equals(other.contraindicatedAllergies, contraindicatedAllergies) &&
    other.isPrescriptionOnly == isPrescriptionOnly &&
    other.disclaimer == disclaimer;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (name.hashCode) +
    (category.hashCode) +
    (description.hashCode) +
    (minAge == null ? 0 : minAge!.hashCode) +
    (interactsWith.hashCode) +
    (contraindicatedAllergies.hashCode) +
    (isPrescriptionOnly == null ? 0 : isPrescriptionOnly!.hashCode) +
    (disclaimer == null ? 0 : disclaimer!.hashCode);

  @override
  String toString() => 'MedicineLibraryInput[name=$name, category=$category, description=$description, minAge=$minAge, interactsWith=$interactsWith, contraindicatedAllergies=$contraindicatedAllergies, isPrescriptionOnly=$isPrescriptionOnly, disclaimer=$disclaimer]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'name'] = this.name;
      json[r'category'] = this.category;
      json[r'description'] = this.description;
    if (this.minAge != null) {
      json[r'minAge'] = this.minAge;
    } else {
      json[r'minAge'] = null;
    }
      json[r'interactsWith'] = this.interactsWith;
      json[r'contraindicatedAllergies'] = this.contraindicatedAllergies;
    if (this.isPrescriptionOnly != null) {
      json[r'isPrescriptionOnly'] = this.isPrescriptionOnly;
    } else {
      json[r'isPrescriptionOnly'] = null;
    }
    if (this.disclaimer != null) {
      json[r'disclaimer'] = this.disclaimer;
    } else {
      json[r'disclaimer'] = null;
    }
    return json;
  }

  /// Returns a new [MedicineLibraryInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MedicineLibraryInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'name'), 'Required key "MedicineLibraryInput[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "MedicineLibraryInput[name]" has a null value in JSON.');
        assert(json.containsKey(r'category'), 'Required key "MedicineLibraryInput[category]" is missing from JSON.');
        assert(json[r'category'] != null, 'Required key "MedicineLibraryInput[category]" has a null value in JSON.');
        assert(json.containsKey(r'description'), 'Required key "MedicineLibraryInput[description]" is missing from JSON.');
        assert(json[r'description'] != null, 'Required key "MedicineLibraryInput[description]" has a null value in JSON.');
        return true;
      }());

      return MedicineLibraryInput(
        name: mapValueOfType<String>(json, r'name')!,
        category: mapValueOfType<String>(json, r'category')!,
        description: mapValueOfType<String>(json, r'description')!,
        minAge: mapValueOfType<int>(json, r'minAge'),
        interactsWith: json[r'interactsWith'] is Iterable
            ? (json[r'interactsWith'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        contraindicatedAllergies: json[r'contraindicatedAllergies'] is Iterable
            ? (json[r'contraindicatedAllergies'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        isPrescriptionOnly: mapValueOfType<bool>(json, r'isPrescriptionOnly'),
        disclaimer: mapValueOfType<String>(json, r'disclaimer'),
      );
    }
    return null;
  }

  static List<MedicineLibraryInput> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MedicineLibraryInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MedicineLibraryInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MedicineLibraryInput> mapFromJson(dynamic json) {
    final map = <String, MedicineLibraryInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MedicineLibraryInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MedicineLibraryInput-objects as value to a dart map
  static Map<String, List<MedicineLibraryInput>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MedicineLibraryInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MedicineLibraryInput.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
    'category',
    'description',
  };
}

