//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReportSummaryEarlier {
  /// Returns a new [ReportSummaryEarlier] instance.
  ReportSummaryEarlier({
    required this.daily,
    required this.weekly,
    required this.from,
    required this.to,
    this.mood,
    this.sleepHours,
  });

  int daily;

  int weekly;

  DateTime from;

  DateTime to;

  String? mood;

  num? sleepHours;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ReportSummaryEarlier &&
    other.daily == daily &&
    other.weekly == weekly &&
    other.from == from &&
    other.to == to &&
    other.mood == mood &&
    other.sleepHours == sleepHours;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (daily.hashCode) +
    (weekly.hashCode) +
    (from.hashCode) +
    (to.hashCode) +
    (mood == null ? 0 : mood!.hashCode) +
    (sleepHours == null ? 0 : sleepHours!.hashCode);

  @override
  String toString() => 'ReportSummaryEarlier[daily=$daily, weekly=$weekly, from=$from, to=$to, mood=$mood, sleepHours=$sleepHours]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'daily'] = this.daily;
      json[r'weekly'] = this.weekly;
      json[r'from'] = _dateFormatter.format(this.from);
      json[r'to'] = _dateFormatter.format(this.to);
    if (this.mood != null) {
      json[r'mood'] = this.mood;
    } else {
      json[r'mood'] = null;
    }
    if (this.sleepHours != null) {
      json[r'sleepHours'] = this.sleepHours;
    } else {
      json[r'sleepHours'] = null;
    }
    return json;
  }

  /// Returns a new [ReportSummaryEarlier] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReportSummaryEarlier? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'daily'), 'Required key "ReportSummaryEarlier[daily]" is missing from JSON.');
        assert(json[r'daily'] != null, 'Required key "ReportSummaryEarlier[daily]" has a null value in JSON.');
        assert(json.containsKey(r'weekly'), 'Required key "ReportSummaryEarlier[weekly]" is missing from JSON.');
        assert(json[r'weekly'] != null, 'Required key "ReportSummaryEarlier[weekly]" has a null value in JSON.');
        assert(json.containsKey(r'from'), 'Required key "ReportSummaryEarlier[from]" is missing from JSON.');
        assert(json[r'from'] != null, 'Required key "ReportSummaryEarlier[from]" has a null value in JSON.');
        assert(json.containsKey(r'to'), 'Required key "ReportSummaryEarlier[to]" is missing from JSON.');
        assert(json[r'to'] != null, 'Required key "ReportSummaryEarlier[to]" has a null value in JSON.');
        return true;
      }());

      return ReportSummaryEarlier(
        daily: mapValueOfType<int>(json, r'daily')!,
        weekly: mapValueOfType<int>(json, r'weekly')!,
        from: mapDateTime(json, r'from', r'')!,
        to: mapDateTime(json, r'to', r'')!,
        mood: mapValueOfType<String>(json, r'mood'),
        sleepHours: json[r'sleepHours'] == null
            ? null
            : num.parse('${json[r'sleepHours']}'),
      );
    }
    return null;
  }

  static List<ReportSummaryEarlier> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReportSummaryEarlier>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReportSummaryEarlier.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReportSummaryEarlier> mapFromJson(dynamic json) {
    final map = <String, ReportSummaryEarlier>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReportSummaryEarlier.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReportSummaryEarlier-objects as value to a dart map
  static Map<String, List<ReportSummaryEarlier>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ReportSummaryEarlier>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReportSummaryEarlier.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'daily',
    'weekly',
    'from',
    'to',
  };
}

