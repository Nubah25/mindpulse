//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WeeklyProgressHistoryBands {
  /// Returns a new [WeeklyProgressHistoryBands] instance.
  WeeklyProgressHistoryBands({
    this.low = const [],
    this.moderate = const [],
    this.high = const [],
  });

  List<int> low;

  List<int> moderate;

  List<int> high;

  @override
  bool operator ==(Object other) => identical(this, other) || other is WeeklyProgressHistoryBands &&
    _deepEquality.equals(other.low, low) &&
    _deepEquality.equals(other.moderate, moderate) &&
    _deepEquality.equals(other.high, high);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (low.hashCode) +
    (moderate.hashCode) +
    (high.hashCode);

  @override
  String toString() => 'WeeklyProgressHistoryBands[low=$low, moderate=$moderate, high=$high]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'low'] = this.low;
      json[r'moderate'] = this.moderate;
      json[r'high'] = this.high;
    return json;
  }

  /// Returns a new [WeeklyProgressHistoryBands] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WeeklyProgressHistoryBands? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return WeeklyProgressHistoryBands(
        low: json[r'low'] is Iterable
            ? (json[r'low'] as Iterable).cast<int>().toList(growable: false)
            : const [],
        moderate: json[r'moderate'] is Iterable
            ? (json[r'moderate'] as Iterable).cast<int>().toList(growable: false)
            : const [],
        high: json[r'high'] is Iterable
            ? (json[r'high'] as Iterable).cast<int>().toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<WeeklyProgressHistoryBands> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressHistoryBands>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressHistoryBands.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WeeklyProgressHistoryBands> mapFromJson(dynamic json) {
    final map = <String, WeeklyProgressHistoryBands>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WeeklyProgressHistoryBands.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WeeklyProgressHistoryBands-objects as value to a dart map
  static Map<String, List<WeeklyProgressHistoryBands>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<WeeklyProgressHistoryBands>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WeeklyProgressHistoryBands.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}

