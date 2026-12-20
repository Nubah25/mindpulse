//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrescriptionScan {
  /// Returns a new [PrescriptionScan] instance.
  PrescriptionScan({
    required this.id,
    required this.status,
    required this.errorCode,
    required this.pages,
    required this.photosDeleted,
    required this.photoExpiresAt,
    required this.doctorName,
    required this.prescribedOn,
    required this.createdAt,
    required this.confirmedAt,
    required this.draft,
  });

  String id;

  PrescriptionScanStatusEnum status;

  /// When failed: not_prescription, nothing_read, timeout, invalid_output, reader_error, reader_unavailable, image_missing or internal.
  String? errorCode;

  int pages;

  bool photosDeleted;

  /// When the photo of a scan never checked (ready to check or couldn't read) is deleted, 30 days after it was sent; null otherwise.
  DateTime? photoExpiresAt;

  String? doctorName;

  DateTime? prescribedOn;

  DateTime createdAt;

  DateTime? confirmedAt;

  /// Only on GET /medicine/prescription-scans/{id} while needs_review.
  RxDraft? draft;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PrescriptionScan &&
    other.id == id &&
    other.status == status &&
    other.errorCode == errorCode &&
    other.pages == pages &&
    other.photosDeleted == photosDeleted &&
    other.photoExpiresAt == photoExpiresAt &&
    other.doctorName == doctorName &&
    other.prescribedOn == prescribedOn &&
    other.createdAt == createdAt &&
    other.confirmedAt == confirmedAt &&
    other.draft == draft;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (status.hashCode) +
    (errorCode == null ? 0 : errorCode!.hashCode) +
    (pages.hashCode) +
    (photosDeleted.hashCode) +
    (photoExpiresAt == null ? 0 : photoExpiresAt!.hashCode) +
    (doctorName == null ? 0 : doctorName!.hashCode) +
    (prescribedOn == null ? 0 : prescribedOn!.hashCode) +
    (createdAt.hashCode) +
    (confirmedAt == null ? 0 : confirmedAt!.hashCode) +
    (draft == null ? 0 : draft!.hashCode);

  @override
  String toString() => 'PrescriptionScan[id=$id, status=$status, errorCode=$errorCode, pages=$pages, photosDeleted=$photosDeleted, photoExpiresAt=$photoExpiresAt, doctorName=$doctorName, prescribedOn=$prescribedOn, createdAt=$createdAt, confirmedAt=$confirmedAt, draft=$draft]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'status'] = this.status;
    if (this.errorCode != null) {
      json[r'errorCode'] = this.errorCode;
    } else {
      json[r'errorCode'] = null;
    }
      json[r'pages'] = this.pages;
      json[r'photosDeleted'] = this.photosDeleted;
    if (this.photoExpiresAt != null) {
      json[r'photoExpiresAt'] = this.photoExpiresAt!.toUtc().toIso8601String();
    } else {
      json[r'photoExpiresAt'] = null;
    }
    if (this.doctorName != null) {
      json[r'doctorName'] = this.doctorName;
    } else {
      json[r'doctorName'] = null;
    }
    if (this.prescribedOn != null) {
      json[r'prescribedOn'] = _dateFormatter.format(this.prescribedOn!);
    } else {
      json[r'prescribedOn'] = null;
    }
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
    if (this.confirmedAt != null) {
      json[r'confirmedAt'] = this.confirmedAt!.toUtc().toIso8601String();
    } else {
      json[r'confirmedAt'] = null;
    }
    if (this.draft != null) {
      json[r'draft'] = this.draft;
    } else {
      json[r'draft'] = null;
    }
    return json;
  }

  /// Returns a new [PrescriptionScan] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrescriptionScan? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "PrescriptionScan[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "PrescriptionScan[id]" has a null value in JSON.');
        assert(json.containsKey(r'status'), 'Required key "PrescriptionScan[status]" is missing from JSON.');
        assert(json[r'status'] != null, 'Required key "PrescriptionScan[status]" has a null value in JSON.');
        assert(json.containsKey(r'errorCode'), 'Required key "PrescriptionScan[errorCode]" is missing from JSON.');
        assert(json.containsKey(r'pages'), 'Required key "PrescriptionScan[pages]" is missing from JSON.');
        assert(json[r'pages'] != null, 'Required key "PrescriptionScan[pages]" has a null value in JSON.');
        assert(json.containsKey(r'photosDeleted'), 'Required key "PrescriptionScan[photosDeleted]" is missing from JSON.');
        assert(json[r'photosDeleted'] != null, 'Required key "PrescriptionScan[photosDeleted]" has a null value in JSON.');
        assert(json.containsKey(r'photoExpiresAt'), 'Required key "PrescriptionScan[photoExpiresAt]" is missing from JSON.');
        assert(json.containsKey(r'doctorName'), 'Required key "PrescriptionScan[doctorName]" is missing from JSON.');
        assert(json.containsKey(r'prescribedOn'), 'Required key "PrescriptionScan[prescribedOn]" is missing from JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "PrescriptionScan[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "PrescriptionScan[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'confirmedAt'), 'Required key "PrescriptionScan[confirmedAt]" is missing from JSON.');
        assert(json.containsKey(r'draft'), 'Required key "PrescriptionScan[draft]" is missing from JSON.');
        return true;
      }());

      return PrescriptionScan(
        id: mapValueOfType<String>(json, r'id')!,
        status: PrescriptionScanStatusEnum.fromJson(json[r'status'])!,
        errorCode: mapValueOfType<String>(json, r'errorCode'),
        pages: mapValueOfType<int>(json, r'pages')!,
        photosDeleted: mapValueOfType<bool>(json, r'photosDeleted')!,
        photoExpiresAt: mapDateTime(json, r'photoExpiresAt', r''),
        doctorName: mapValueOfType<String>(json, r'doctorName'),
        prescribedOn: mapDateTime(json, r'prescribedOn', r''),
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        confirmedAt: mapDateTime(json, r'confirmedAt', r''),
        draft: RxDraft.fromJson(json[r'draft']),
      );
    }
    return null;
  }

  static List<PrescriptionScan> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PrescriptionScan>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrescriptionScan.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrescriptionScan> mapFromJson(dynamic json) {
    final map = <String, PrescriptionScan>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrescriptionScan.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrescriptionScan-objects as value to a dart map
  static Map<String, List<PrescriptionScan>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PrescriptionScan>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrescriptionScan.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'status',
    'errorCode',
    'pages',
    'photosDeleted',
    'photoExpiresAt',
    'doctorName',
    'prescribedOn',
    'createdAt',
    'confirmedAt',
    'draft',
  };
}


enum PrescriptionScanStatusEnum {
  processing._(r'processing'),
  needsReview._(r'needs_review'),
  confirmed._(r'confirmed'),
  failed._(r'failed'),
  ;

  /// Instantiate a new enum with the provided value.
  const PrescriptionScanStatusEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [PrescriptionScanStatusEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static PrescriptionScanStatusEnum? fromJson(dynamic value) => PrescriptionScanStatusEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [PrescriptionScanStatusEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<PrescriptionScanStatusEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PrescriptionScanStatusEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrescriptionScanStatusEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [PrescriptionScanStatusEnum] to String,
/// and [decode] dynamic data back to [PrescriptionScanStatusEnum].
class PrescriptionScanStatusEnumTypeTransformer {
  factory PrescriptionScanStatusEnumTypeTransformer() => _instance ??= const PrescriptionScanStatusEnumTypeTransformer._();

  const PrescriptionScanStatusEnumTypeTransformer._();

  String encode(PrescriptionScanStatusEnum data) => data._value;

  /// Returns the instance of [PrescriptionScanStatusEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  PrescriptionScanStatusEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is PrescriptionScanStatusEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'processing': return PrescriptionScanStatusEnum.processing;
        case r'needs_review': return PrescriptionScanStatusEnum.needsReview;
        case r'confirmed': return PrescriptionScanStatusEnum.confirmed;
        case r'failed': return PrescriptionScanStatusEnum.failed;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static PrescriptionScanStatusEnumTypeTransformer? _instance;
}


