//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RiskBandCounts {
  /// Returns a new [RiskBandCounts] instance.
  RiskBandCounts({
    required this.low,
    required this.moderate,
    required this.high,
    required this.total,
  });

  /// Null when fewer than 10 people are behind the number.
  int? low;

  /// Null when fewer than 10 people are behind the number.
  int? moderate;

  /// Null when fewer than 10 people are behind the number.
  int? high;

  int total;

  @override
  bool operator ==(Object other) => identical(this, other) || other is RiskBandCounts &&
    other.low == low &&
    other.moderate == moderate &&
    other.high == high &&
    other.total == total;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (low == null ? 0 : low!.hashCode) +
    (moderate == null ? 0 : moderate!.hashCode) +
    (high == null ? 0 : high!.hashCode) +
    (total.hashCode);

  @override
  String toString() => 'RiskBandCounts[low=$low, moderate=$moderate, high=$high, total=$total]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.low != null) {
      json[r'low'] = this.low;
    } else {
      json[r'low'] = null;
    }
    if (this.moderate != null) {
      json[r'moderate'] = this.moderate;
    } else {
      json[r'moderate'] = null;
    }
    if (this.high != null) {
      json[r'high'] = this.high;
    } else {
      json[r'high'] = null;
    }
      json[r'total'] = this.total;
    return json;
  }

  /// Returns a new [RiskBandCounts] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RiskBandCounts? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'low'), 'Required key "RiskBandCounts[low]" is missing from JSON.');
        assert(json.containsKey(r'moderate'), 'Required key "RiskBandCounts[moderate]" is missing from JSON.');
        assert(json.containsKey(r'high'), 'Required key "RiskBandCounts[high]" is missing from JSON.');
        assert(json.containsKey(r'total'), 'Required key "RiskBandCounts[total]" is missing from JSON.');
        assert(json[r'total'] != null, 'Required key "RiskBandCounts[total]" has a null value in JSON.');
        return true;
      }());

      return RiskBandCounts(
        low: mapValueOfType<int>(json, r'low'),
        moderate: mapValueOfType<int>(json, r'moderate'),
        high: mapValueOfType<int>(json, r'high'),
        total: mapValueOfType<int>(json, r'total')!,
      );
    }
    return null;
  }

  static List<RiskBandCounts> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RiskBandCounts>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RiskBandCounts.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RiskBandCounts> mapFromJson(dynamic json) {
    final map = <String, RiskBandCounts>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RiskBandCounts.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RiskBandCounts-objects as value to a dart map
  static Map<String, List<RiskBandCounts>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<RiskBandCounts>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RiskBandCounts.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'low',
    'moderate',
    'high',
    'total',
  };
}

