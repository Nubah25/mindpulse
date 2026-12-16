//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReportSummaryJournal {
  /// Returns a new [ReportSummaryJournal] instance.
  ReportSummaryJournal({
    required this.entries,
    this.voiceNotes,
    required this.calm,
    required this.okay,
    required this.low,
  });

  int entries;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  int? voiceNotes;

  int calm;

  int okay;

  int low;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ReportSummaryJournal &&
    other.entries == entries &&
    other.voiceNotes == voiceNotes &&
    other.calm == calm &&
    other.okay == okay &&
    other.low == low;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (entries.hashCode) +
    (voiceNotes == null ? 0 : voiceNotes!.hashCode) +
    (calm.hashCode) +
    (okay.hashCode) +
    (low.hashCode);

  @override
  String toString() => 'ReportSummaryJournal[entries=$entries, voiceNotes=$voiceNotes, calm=$calm, okay=$okay, low=$low]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'entries'] = this.entries;
    if (this.voiceNotes != null) {
      json[r'voiceNotes'] = this.voiceNotes;
    } else {
      json[r'voiceNotes'] = null;
    }
      json[r'calm'] = this.calm;
      json[r'okay'] = this.okay;
      json[r'low'] = this.low;
    return json;
  }

  /// Returns a new [ReportSummaryJournal] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReportSummaryJournal? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'entries'), 'Required key "ReportSummaryJournal[entries]" is missing from JSON.');
        assert(json[r'entries'] != null, 'Required key "ReportSummaryJournal[entries]" has a null value in JSON.');
        assert(json.containsKey(r'calm'), 'Required key "ReportSummaryJournal[calm]" is missing from JSON.');
        assert(json[r'calm'] != null, 'Required key "ReportSummaryJournal[calm]" has a null value in JSON.');
        assert(json.containsKey(r'okay'), 'Required key "ReportSummaryJournal[okay]" is missing from JSON.');
        assert(json[r'okay'] != null, 'Required key "ReportSummaryJournal[okay]" has a null value in JSON.');
        assert(json.containsKey(r'low'), 'Required key "ReportSummaryJournal[low]" is missing from JSON.');
        assert(json[r'low'] != null, 'Required key "ReportSummaryJournal[low]" has a null value in JSON.');
        return true;
      }());

      return ReportSummaryJournal(
        entries: mapValueOfType<int>(json, r'entries')!,
        voiceNotes: mapValueOfType<int>(json, r'voiceNotes'),
        calm: mapValueOfType<int>(json, r'calm')!,
        okay: mapValueOfType<int>(json, r'okay')!,
        low: mapValueOfType<int>(json, r'low')!,
      );
    }
    return null;
  }

  static List<ReportSummaryJournal> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReportSummaryJournal>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReportSummaryJournal.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReportSummaryJournal> mapFromJson(dynamic json) {
    final map = <String, ReportSummaryJournal>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReportSummaryJournal.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReportSummaryJournal-objects as value to a dart map
  static Map<String, List<ReportSummaryJournal>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ReportSummaryJournal>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReportSummaryJournal.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'entries',
    'calm',
    'okay',
    'low',
  };
}

