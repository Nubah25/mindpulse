//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReportSummaryDayLabels {
  /// Returns a new [ReportSummaryDayLabels] instance.
  ReportSummaryDayLabels({
    required this.goodStretch,
    required this.steady,
    required this.tougher,
  });

  int goodStretch;

  int steady;

  int tougher;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ReportSummaryDayLabels &&
    other.goodStretch == goodStretch &&
    other.steady == steady &&
    other.tougher == tougher;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (goodStretch.hashCode) +
    (steady.hashCode) +
    (tougher.hashCode);

  @override
  String toString() => 'ReportSummaryDayLabels[goodStretch=$goodStretch, steady=$steady, tougher=$tougher]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'goodStretch'] = this.goodStretch;
      json[r'steady'] = this.steady;
      json[r'tougher'] = this.tougher;
    return json;
  }

  /// Returns a new [ReportSummaryDayLabels] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReportSummaryDayLabels? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'goodStretch'), 'Required key "ReportSummaryDayLabels[goodStretch]" is missing from JSON.');
        assert(json[r'goodStretch'] != null, 'Required key "ReportSummaryDayLabels[goodStretch]" has a null value in JSON.');
        assert(json.containsKey(r'steady'), 'Required key "ReportSummaryDayLabels[steady]" is missing from JSON.');
        assert(json[r'steady'] != null, 'Required key "ReportSummaryDayLabels[steady]" has a null value in JSON.');
        assert(json.containsKey(r'tougher'), 'Required key "ReportSummaryDayLabels[tougher]" is missing from JSON.');
        assert(json[r'tougher'] != null, 'Required key "ReportSummaryDayLabels[tougher]" has a null value in JSON.');
        return true;
      }());

      return ReportSummaryDayLabels(
        goodStretch: mapValueOfType<int>(json, r'goodStretch')!,
        steady: mapValueOfType<int>(json, r'steady')!,
        tougher: mapValueOfType<int>(json, r'tougher')!,
      );
    }
    return null;
  }

  static List<ReportSummaryDayLabels> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReportSummaryDayLabels>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReportSummaryDayLabels.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReportSummaryDayLabels> mapFromJson(dynamic json) {
    final map = <String, ReportSummaryDayLabels>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReportSummaryDayLabels.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReportSummaryDayLabels-objects as value to a dart map
  static Map<String, List<ReportSummaryDayLabels>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ReportSummaryDayLabels>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReportSummaryDayLabels.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'goodStretch',
    'steady',
    'tougher',
  };
}

