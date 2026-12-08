//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrescriptionUpload {
  /// Returns a new [PrescriptionUpload] instance.
  PrescriptionUpload({
    required this.id,
    required this.filename,
    required this.mimeType,
    required this.sizeBytes,
    this.reviewedAt,
    required this.createdAt,
    this.reviewNote,
  });

  String id;

  String filename;

  String mimeType;

  int sizeBytes;

  DateTime? reviewedAt;

  DateTime createdAt;

  String? reviewNote;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PrescriptionUpload &&
    other.id == id &&
    other.filename == filename &&
    other.mimeType == mimeType &&
    other.sizeBytes == sizeBytes &&
    other.reviewedAt == reviewedAt &&
    other.createdAt == createdAt &&
    other.reviewNote == reviewNote;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (filename.hashCode) +
    (mimeType.hashCode) +
    (sizeBytes.hashCode) +
    (reviewedAt == null ? 0 : reviewedAt!.hashCode) +
    (createdAt.hashCode) +
    (reviewNote == null ? 0 : reviewNote!.hashCode);

  @override
  String toString() => 'PrescriptionUpload[id=$id, filename=$filename, mimeType=$mimeType, sizeBytes=$sizeBytes, reviewedAt=$reviewedAt, createdAt=$createdAt, reviewNote=$reviewNote]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'filename'] = this.filename;
      json[r'mimeType'] = this.mimeType;
      json[r'sizeBytes'] = this.sizeBytes;
    if (this.reviewedAt != null) {
      json[r'reviewedAt'] = this.reviewedAt!.toUtc().toIso8601String();
    } else {
      json[r'reviewedAt'] = null;
    }
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
    if (this.reviewNote != null) {
      json[r'reviewNote'] = this.reviewNote;
    } else {
      json[r'reviewNote'] = null;
    }
    return json;
  }

  /// Returns a new [PrescriptionUpload] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrescriptionUpload? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "PrescriptionUpload[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "PrescriptionUpload[id]" has a null value in JSON.');
        assert(json.containsKey(r'filename'), 'Required key "PrescriptionUpload[filename]" is missing from JSON.');
        assert(json[r'filename'] != null, 'Required key "PrescriptionUpload[filename]" has a null value in JSON.');
        assert(json.containsKey(r'mimeType'), 'Required key "PrescriptionUpload[mimeType]" is missing from JSON.');
        assert(json[r'mimeType'] != null, 'Required key "PrescriptionUpload[mimeType]" has a null value in JSON.');
        assert(json.containsKey(r'sizeBytes'), 'Required key "PrescriptionUpload[sizeBytes]" is missing from JSON.');
        assert(json[r'sizeBytes'] != null, 'Required key "PrescriptionUpload[sizeBytes]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "PrescriptionUpload[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "PrescriptionUpload[createdAt]" has a null value in JSON.');
        return true;
      }());

      return PrescriptionUpload(
        id: mapValueOfType<String>(json, r'id')!,
        filename: mapValueOfType<String>(json, r'filename')!,
        mimeType: mapValueOfType<String>(json, r'mimeType')!,
        sizeBytes: mapValueOfType<int>(json, r'sizeBytes')!,
        reviewedAt: mapDateTime(json, r'reviewedAt', r''),
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        reviewNote: mapValueOfType<String>(json, r'reviewNote'),
      );
    }
    return null;
  }

  static List<PrescriptionUpload> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PrescriptionUpload>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrescriptionUpload.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrescriptionUpload> mapFromJson(dynamic json) {
    final map = <String, PrescriptionUpload>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrescriptionUpload.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrescriptionUpload-objects as value to a dart map
  static Map<String, List<PrescriptionUpload>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PrescriptionUpload>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrescriptionUpload.listFromJson(entry.value, growable: growable,);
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
  };
}

