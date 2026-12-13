//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WeeklyProgressResultPrevious {
  /// Returns a new [WeeklyProgressResultPrevious] instance.
  WeeklyProgressResultPrevious({
    this.submittedAt,
    this.total,
    this.band,
    this.scores,
  });

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  DateTime? submittedAt;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  num? total;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? band;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  WpScores? scores;

  @override
  bool operator ==(Object other) => identical(this, other) || other is WeeklyProgressResultPrevious &&
    other.submittedAt == submittedAt &&
    other.total == total &&
    other.band == band &&
    other.scores == scores;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (submittedAt == null ? 0 : submittedAt!.hashCode) +
    (total == null ? 0 : total!.hashCode) +
    (band == null ? 0 : band!.hashCode) +
    (scores == null ? 0 : scores!.hashCode);

  @override
  String toString() => 'WeeklyProgressResultPrevious[submittedAt=$submittedAt, total=$total, band=$band, scores=$scores]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.submittedAt != null) {
      json[r'submittedAt'] = this.submittedAt!.toUtc().toIso8601String();
    } else {
      json[r'submittedAt'] = null;
    }
    if (this.total != null) {
      json[r'total'] = this.total;
    } else {
      json[r'total'] = null;
    }
    if (this.band != null) {
      json[r'band'] = this.band;
    } else {
      json[r'band'] = null;
    }
    if (this.scores != null) {
      json[r'scores'] = this.scores;
    } else {
      json[r'scores'] = null;
    }
    return json;
  }

  /// Returns a new [WeeklyProgressResultPrevious] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WeeklyProgressResultPrevious? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return WeeklyProgressResultPrevious(
        submittedAt: mapDateTime(json, r'submittedAt', r''),
        total: json[r'total'] == null
            ? null
            : num.parse('${json[r'total']}'),
        band: mapValueOfType<String>(json, r'band'),
        scores: WpScores.fromJson(json[r'scores']),
      );
    }
    return null;
  }

  static List<WeeklyProgressResultPrevious> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressResultPrevious>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressResultPrevious.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WeeklyProgressResultPrevious> mapFromJson(dynamic json) {
    final map = <String, WeeklyProgressResultPrevious>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WeeklyProgressResultPrevious.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WeeklyProgressResultPrevious-objects as value to a dart map
  static Map<String, List<WeeklyProgressResultPrevious>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<WeeklyProgressResultPrevious>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WeeklyProgressResultPrevious.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}

