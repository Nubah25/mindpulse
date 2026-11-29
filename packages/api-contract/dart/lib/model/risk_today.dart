//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RiskToday {
  /// Returns a new [RiskToday] instance.
  RiskToday({
    this.date,
    this.band,
    this.label,
    this.nextStep,
    this.supportEvent,
  });

  String? date;

  String? band;

  String? label;

  String? nextStep;

  SupportEvent? supportEvent;

  @override
  bool operator ==(Object other) => identical(this, other) || other is RiskToday &&
    other.date == date &&
    other.band == band &&
    other.label == label &&
    other.nextStep == nextStep &&
    other.supportEvent == supportEvent;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (date == null ? 0 : date!.hashCode) +
    (band == null ? 0 : band!.hashCode) +
    (label == null ? 0 : label!.hashCode) +
    (nextStep == null ? 0 : nextStep!.hashCode) +
    (supportEvent == null ? 0 : supportEvent!.hashCode);

  @override
  String toString() => 'RiskToday[date=$date, band=$band, label=$label, nextStep=$nextStep, supportEvent=$supportEvent]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.date != null) {
      json[r'date'] = this.date;
    } else {
      json[r'date'] = null;
    }
    if (this.band != null) {
      json[r'band'] = this.band;
    } else {
      json[r'band'] = null;
    }
    if (this.label != null) {
      json[r'label'] = this.label;
    } else {
      json[r'label'] = null;
    }
    if (this.nextStep != null) {
      json[r'nextStep'] = this.nextStep;
    } else {
      json[r'nextStep'] = null;
    }
    if (this.supportEvent != null) {
      json[r'supportEvent'] = this.supportEvent;
    } else {
      json[r'supportEvent'] = null;
    }
    return json;
  }

  /// Returns a new [RiskToday] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RiskToday? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return RiskToday(
        date: mapValueOfType<String>(json, r'date'),
        band: mapValueOfType<String>(json, r'band'),
        label: mapValueOfType<String>(json, r'label'),
        nextStep: mapValueOfType<String>(json, r'nextStep'),
        supportEvent: SupportEvent.fromJson(json[r'supportEvent']),
      );
    }
    return null;
  }

  static List<RiskToday> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RiskToday>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RiskToday.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RiskToday> mapFromJson(dynamic json) {
    final map = <String, RiskToday>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RiskToday.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RiskToday-objects as value to a dart map
  static Map<String, List<RiskToday>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<RiskToday>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RiskToday.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}

