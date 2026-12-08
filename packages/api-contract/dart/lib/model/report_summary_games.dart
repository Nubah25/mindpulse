//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReportSummaryGames {
  /// Returns a new [ReportSummaryGames] instance.
  ReportSummaryGames({
    required this.sessions,
    required this.completed,
    this.favourite,
  });

  int sessions;

  int completed;

  String? favourite;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ReportSummaryGames &&
    other.sessions == sessions &&
    other.completed == completed &&
    other.favourite == favourite;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (sessions.hashCode) +
    (completed.hashCode) +
    (favourite == null ? 0 : favourite!.hashCode);

  @override
  String toString() => 'ReportSummaryGames[sessions=$sessions, completed=$completed, favourite=$favourite]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'sessions'] = this.sessions;
      json[r'completed'] = this.completed;
    if (this.favourite != null) {
      json[r'favourite'] = this.favourite;
    } else {
      json[r'favourite'] = null;
    }
    return json;
  }

  /// Returns a new [ReportSummaryGames] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReportSummaryGames? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'sessions'), 'Required key "ReportSummaryGames[sessions]" is missing from JSON.');
        assert(json[r'sessions'] != null, 'Required key "ReportSummaryGames[sessions]" has a null value in JSON.');
        assert(json.containsKey(r'completed'), 'Required key "ReportSummaryGames[completed]" is missing from JSON.');
        assert(json[r'completed'] != null, 'Required key "ReportSummaryGames[completed]" has a null value in JSON.');
        return true;
      }());

      return ReportSummaryGames(
        sessions: mapValueOfType<int>(json, r'sessions')!,
        completed: mapValueOfType<int>(json, r'completed')!,
        favourite: mapValueOfType<String>(json, r'favourite'),
      );
    }
    return null;
  }

  static List<ReportSummaryGames> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReportSummaryGames>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReportSummaryGames.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReportSummaryGames> mapFromJson(dynamic json) {
    final map = <String, ReportSummaryGames>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReportSummaryGames.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReportSummaryGames-objects as value to a dart map
  static Map<String, List<ReportSummaryGames>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ReportSummaryGames>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReportSummaryGames.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'sessions',
    'completed',
  };
}

