//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MedicineLibraryItem {
  /// Returns a new [MedicineLibraryItem] instance.
  MedicineLibraryItem({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.minAge,
    this.interactsWith = const [],
    this.contraindicatedAllergies = const [],
    required this.isPrescriptionOnly,
    required this.disclaimer,
    required this.status,
    this.reviewedAt,
    this.reviewedBy,
    this.reviewNote,
    required this.updatedAt,
  });

  String id;

  String name;

  String category;

  String description;

  int minAge;

  List<String> interactsWith;

  List<String> contraindicatedAllergies;

  bool isPrescriptionOnly;

  String disclaimer;

  MedicineLibraryItemStatusEnum status;

  DateTime? reviewedAt;

  String? reviewedBy;

  String? reviewNote;

  DateTime updatedAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MedicineLibraryItem &&
    other.id == id &&
    other.name == name &&
    other.category == category &&
    other.description == description &&
    other.minAge == minAge &&
    _deepEquality.equals(other.interactsWith, interactsWith) &&
    _deepEquality.equals(other.contraindicatedAllergies, contraindicatedAllergies) &&
    other.isPrescriptionOnly == isPrescriptionOnly &&
    other.disclaimer == disclaimer &&
    other.status == status &&
    other.reviewedAt == reviewedAt &&
    other.reviewedBy == reviewedBy &&
    other.reviewNote == reviewNote &&
    other.updatedAt == updatedAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (category.hashCode) +
    (description.hashCode) +
    (minAge.hashCode) +
    (interactsWith.hashCode) +
    (contraindicatedAllergies.hashCode) +
    (isPrescriptionOnly.hashCode) +
    (disclaimer.hashCode) +
    (status.hashCode) +
    (reviewedAt == null ? 0 : reviewedAt!.hashCode) +
    (reviewedBy == null ? 0 : reviewedBy!.hashCode) +
    (reviewNote == null ? 0 : reviewNote!.hashCode) +
    (updatedAt.hashCode);

  @override
  String toString() => 'MedicineLibraryItem[id=$id, name=$name, category=$category, description=$description, minAge=$minAge, interactsWith=$interactsWith, contraindicatedAllergies=$contraindicatedAllergies, isPrescriptionOnly=$isPrescriptionOnly, disclaimer=$disclaimer, status=$status, reviewedAt=$reviewedAt, reviewedBy=$reviewedBy, reviewNote=$reviewNote, updatedAt=$updatedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'name'] = this.name;
      json[r'category'] = this.category;
      json[r'description'] = this.description;
      json[r'minAge'] = this.minAge;
      json[r'interactsWith'] = this.interactsWith;
      json[r'contraindicatedAllergies'] = this.contraindicatedAllergies;
      json[r'isPrescriptionOnly'] = this.isPrescriptionOnly;
      json[r'disclaimer'] = this.disclaimer;
      json[r'status'] = this.status;
    if (this.reviewedAt != null) {
      json[r'reviewedAt'] = this.reviewedAt!.toUtc().toIso8601String();
    } else {
      json[r'reviewedAt'] = null;
    }
    if (this.reviewedBy != null) {
      json[r'reviewedBy'] = this.reviewedBy;
    } else {
      json[r'reviewedBy'] = null;
    }
    if (this.reviewNote != null) {
      json[r'reviewNote'] = this.reviewNote;
    } else {
      json[r'reviewNote'] = null;
    }
      json[r'updatedAt'] = this.updatedAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [MedicineLibraryItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MedicineLibraryItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "MedicineLibraryItem[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "MedicineLibraryItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "MedicineLibraryItem[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "MedicineLibraryItem[name]" has a null value in JSON.');
        assert(json.containsKey(r'category'), 'Required key "MedicineLibraryItem[category]" is missing from JSON.');
        assert(json[r'category'] != null, 'Required key "MedicineLibraryItem[category]" has a null value in JSON.');
        assert(json.containsKey(r'description'), 'Required key "MedicineLibraryItem[description]" is missing from JSON.');
        assert(json[r'description'] != null, 'Required key "MedicineLibraryItem[description]" has a null value in JSON.');
        assert(json.containsKey(r'minAge'), 'Required key "MedicineLibraryItem[minAge]" is missing from JSON.');
        assert(json[r'minAge'] != null, 'Required key "MedicineLibraryItem[minAge]" has a null value in JSON.');
        assert(json.containsKey(r'interactsWith'), 'Required key "MedicineLibraryItem[interactsWith]" is missing from JSON.');
        assert(json[r'interactsWith'] != null, 'Required key "MedicineLibraryItem[interactsWith]" has a null value in JSON.');
        assert(json.containsKey(r'contraindicatedAllergies'), 'Required key "MedicineLibraryItem[contraindicatedAllergies]" is missing from JSON.');
        assert(json[r'contraindicatedAllergies'] != null, 'Required key "MedicineLibraryItem[contraindicatedAllergies]" has a null value in JSON.');
        assert(json.containsKey(r'isPrescriptionOnly'), 'Required key "MedicineLibraryItem[isPrescriptionOnly]" is missing from JSON.');
        assert(json[r'isPrescriptionOnly'] != null, 'Required key "MedicineLibraryItem[isPrescriptionOnly]" has a null value in JSON.');
        assert(json.containsKey(r'disclaimer'), 'Required key "MedicineLibraryItem[disclaimer]" is missing from JSON.');
        assert(json[r'disclaimer'] != null, 'Required key "MedicineLibraryItem[disclaimer]" has a null value in JSON.');
        assert(json.containsKey(r'status'), 'Required key "MedicineLibraryItem[status]" is missing from JSON.');
        assert(json[r'status'] != null, 'Required key "MedicineLibraryItem[status]" has a null value in JSON.');
        assert(json.containsKey(r'updatedAt'), 'Required key "MedicineLibraryItem[updatedAt]" is missing from JSON.');
        assert(json[r'updatedAt'] != null, 'Required key "MedicineLibraryItem[updatedAt]" has a null value in JSON.');
        return true;
      }());

      return MedicineLibraryItem(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        category: mapValueOfType<String>(json, r'category')!,
        description: mapValueOfType<String>(json, r'description')!,
        minAge: mapValueOfType<int>(json, r'minAge')!,
        interactsWith: json[r'interactsWith'] is Iterable
            ? (json[r'interactsWith'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        contraindicatedAllergies: json[r'contraindicatedAllergies'] is Iterable
            ? (json[r'contraindicatedAllergies'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        isPrescriptionOnly: mapValueOfType<bool>(json, r'isPrescriptionOnly')!,
        disclaimer: mapValueOfType<String>(json, r'disclaimer')!,
        status: MedicineLibraryItemStatusEnum.fromJson(json[r'status'])!,
        reviewedAt: mapDateTime(json, r'reviewedAt', r''),
        reviewedBy: mapValueOfType<String>(json, r'reviewedBy'),
        reviewNote: mapValueOfType<String>(json, r'reviewNote'),
        updatedAt: mapDateTime(json, r'updatedAt', r'')!,
      );
    }
    return null;
  }

  static List<MedicineLibraryItem> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MedicineLibraryItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MedicineLibraryItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MedicineLibraryItem> mapFromJson(dynamic json) {
    final map = <String, MedicineLibraryItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MedicineLibraryItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MedicineLibraryItem-objects as value to a dart map
  static Map<String, List<MedicineLibraryItem>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MedicineLibraryItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MedicineLibraryItem.listFromJson(entry.value, growable: growable,);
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
    'minAge',
    'interactsWith',
    'contraindicatedAllergies',
    'isPrescriptionOnly',
    'disclaimer',
    'status',
    'updatedAt',
  };
}


enum MedicineLibraryItemStatusEnum {
  draft._(r'draft'),
  inReview._(r'in_review'),
  approved._(r'approved'),
  retired._(r'retired'),
  ;

  /// Instantiate a new enum with the provided value.
  const MedicineLibraryItemStatusEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [MedicineLibraryItemStatusEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static MedicineLibraryItemStatusEnum? fromJson(dynamic value) => MedicineLibraryItemStatusEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [MedicineLibraryItemStatusEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<MedicineLibraryItemStatusEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MedicineLibraryItemStatusEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MedicineLibraryItemStatusEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [MedicineLibraryItemStatusEnum] to String,
/// and [decode] dynamic data back to [MedicineLibraryItemStatusEnum].
class MedicineLibraryItemStatusEnumTypeTransformer {
  factory MedicineLibraryItemStatusEnumTypeTransformer() => _instance ??= const MedicineLibraryItemStatusEnumTypeTransformer._();

  const MedicineLibraryItemStatusEnumTypeTransformer._();

  String encode(MedicineLibraryItemStatusEnum data) => data._value;

  /// Returns the instance of [MedicineLibraryItemStatusEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  MedicineLibraryItemStatusEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is MedicineLibraryItemStatusEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'draft': return MedicineLibraryItemStatusEnum.draft;
        case r'in_review': return MedicineLibraryItemStatusEnum.inReview;
        case r'approved': return MedicineLibraryItemStatusEnum.approved;
        case r'retired': return MedicineLibraryItemStatusEnum.retired;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static MedicineLibraryItemStatusEnumTypeTransformer? _instance;
}


