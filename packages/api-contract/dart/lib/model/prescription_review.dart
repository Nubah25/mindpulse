//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrescriptionReview {
  /// Returns a new [PrescriptionReview] instance.
  PrescriptionReview({
    required this.id,
    required this.filename,
    required this.mimeType,
    required this.sizeBytes,
    required this.createdAt,
    this.reviewedAt,
    this.reviewNote,
    required this.patient,
  });

  String id;

  String filename;

  String mimeType;

  int sizeBytes;

  DateTime createdAt;

  DateTime? reviewedAt;

  String? reviewNote;

  PrescriptionReviewPatient patient;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PrescriptionReview &&
    other.id == id &&
    other.filename == filename &&
    other.mimeType == mimeType &&
    other.sizeBytes == sizeBytes &&
    other.createdAt == createdAt &&
    other.reviewedAt == reviewedAt &&
    other.reviewNote == reviewNote &&
    other.patient == patient;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (filename.hashCode) +
    (mimeType.hashCode) +
    (sizeBytes.hashCode) +
    (createdAt.hashCode) +
    (reviewedAt == null ? 0 : reviewedAt!.hashCode) +
    (reviewNote == null ? 0 : reviewNote!.hashCode) +
    (patient.hashCode);

  @override
  String toString() => 'PrescriptionReview[id=$id, filename=$filename, mimeType=$mimeType, sizeBytes=$sizeBytes, createdAt=$createdAt, reviewedAt=$reviewedAt, reviewNote=$reviewNote, patient=$patient]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'filename'] = this.filename;
      json[r'mimeType'] = this.mimeType;
      json[r'sizeBytes'] = this.sizeBytes;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
    if (this.reviewedAt != null) {
      json[r'reviewedAt'] = this.reviewedAt!.toUtc().toIso8601String();
    } else {
      json[r'reviewedAt'] = null;
    }
    if (this.reviewNote != null) {
      json[r'reviewNote'] = this.reviewNote;
    } else {
      json[r'reviewNote'] = null;
    }
      json[r'patient'] = this.patient;
    return json;
  }

  /// Returns a new [PrescriptionReview] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrescriptionReview? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "PrescriptionReview[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "PrescriptionReview[id]" has a null value in JSON.');
        assert(json.containsKey(r'filename'), 'Required key "PrescriptionReview[filename]" is missing from JSON.');
        assert(json[r'filename'] != null, 'Required key "PrescriptionReview[filename]" has a null value in JSON.');
        assert(json.containsKey(r'mimeType'), 'Required key "PrescriptionReview[mimeType]" is missing from JSON.');
        assert(json[r'mimeType'] != null, 'Required key "PrescriptionReview[mimeType]" has a null value in JSON.');
        assert(json.containsKey(r'sizeBytes'), 'Required key "PrescriptionReview[sizeBytes]" is missing from JSON.');
        assert(json[r'sizeBytes'] != null, 'Required key "PrescriptionReview[sizeBytes]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "PrescriptionReview[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "PrescriptionReview[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'patient'), 'Required key "PrescriptionReview[patient]" is missing from JSON.');
        assert(json[r'patient'] != null, 'Required key "PrescriptionReview[patient]" has a null value in JSON.');
        return true;
      }());

      return PrescriptionReview(
        id: mapValueOfType<String>(json, r'id')!,
        filename: mapValueOfType<String>(json, r'filename')!,
        mimeType: mapValueOfType<String>(json, r'mimeType')!,
        sizeBytes: mapValueOfType<int>(json, r'sizeBytes')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        reviewedAt: mapDateTime(json, r'reviewedAt', r''),
        reviewNote: mapValueOfType<String>(json, r'reviewNote'),
        patient: PrescriptionReviewPatient.fromJson(json[r'patient'])!,
      );
    }
    return null;
  }

  static List<PrescriptionReview> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PrescriptionReview>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrescriptionReview.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrescriptionReview> mapFromJson(dynamic json) {
    final map = <String, PrescriptionReview>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrescriptionReview.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrescriptionReview-objects as value to a dart map
  static Map<String, List<PrescriptionReview>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PrescriptionReview>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrescriptionReview.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'filename',
    'mimeType',
    'sizeBytes',
    'createdAt',
    'patient',
  };
}

