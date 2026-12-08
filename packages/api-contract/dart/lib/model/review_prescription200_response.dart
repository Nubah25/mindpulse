//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReviewPrescription200Response {
  /// Returns a new [ReviewPrescription200Response] instance.
  ReviewPrescription200Response({
    required this.id,
    this.reviewedAt,
    this.reviewNote,
  });

  String id;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  DateTime? reviewedAt;

  String? reviewNote;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ReviewPrescription200Response &&
    other.id == id &&
    other.reviewedAt == reviewedAt &&
    other.reviewNote == reviewNote;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (reviewedAt == null ? 0 : reviewedAt!.hashCode) +
    (reviewNote == null ? 0 : reviewNote!.hashCode);

  @override
  String toString() => 'ReviewPrescription200Response[id=$id, reviewedAt=$reviewedAt, reviewNote=$reviewNote]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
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
    return json;
  }

  /// Returns a new [ReviewPrescription200Response] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReviewPrescription200Response? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "ReviewPrescription200Response[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "ReviewPrescription200Response[id]" has a null value in JSON.');
        return true;
      }());

      return ReviewPrescription200Response(
        id: mapValueOfType<String>(json, r'id')!,
        reviewedAt: mapDateTime(json, r'reviewedAt', r''),
        reviewNote: mapValueOfType<String>(json, r'reviewNote'),
      );
    }
    return null;
  }

  static List<ReviewPrescription200Response> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReviewPrescription200Response>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReviewPrescription200Response.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReviewPrescription200Response> mapFromJson(dynamic json) {
    final map = <String, ReviewPrescription200Response>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReviewPrescription200Response.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReviewPrescription200Response-objects as value to a dart map
  static Map<String, List<ReviewPrescription200Response>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ReviewPrescription200Response>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReviewPrescription200Response.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
  };
}

