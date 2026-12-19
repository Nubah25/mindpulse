//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MedicineSchedule {
  /// Returns a new [MedicineSchedule] instance.
  MedicineSchedule({
    required this.timezone,
    required this.from,
    required this.to,
    this.doseTimes = const [],
    this.prompts = const [],
  });

  String timezone;

  DateTime from;

  DateTime to;

  /// Upcoming doses; those at the same minute together (one notification).
  List<DoseTime> doseTimes;

  List<MedicinePrompt> prompts;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MedicineSchedule &&
    other.timezone == timezone &&
    other.from == from &&
    other.to == to &&
    _deepEquality.equals(other.doseTimes, doseTimes) &&
    _deepEquality.equals(other.prompts, prompts);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (timezone.hashCode) +
    (from.hashCode) +
    (to.hashCode) +
    (doseTimes.hashCode) +
    (prompts.hashCode);

  @override
  String toString() => 'MedicineSchedule[timezone=$timezone, from=$from, to=$to, doseTimes=$doseTimes, prompts=$prompts]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'timezone'] = this.timezone;
      json[r'from'] = _dateFormatter.format(this.from);
      json[r'to'] = _dateFormatter.format(this.to);
      json[r'doseTimes'] = this.doseTimes;
      json[r'prompts'] = this.prompts;
    return json;
  }

  /// Returns a new [MedicineSchedule] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MedicineSchedule? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'timezone'), 'Required key "MedicineSchedule[timezone]" is missing from JSON.');
        assert(json[r'timezone'] != null, 'Required key "MedicineSchedule[timezone]" has a null value in JSON.');
        assert(json.containsKey(r'from'), 'Required key "MedicineSchedule[from]" is missing from JSON.');
        assert(json[r'from'] != null, 'Required key "MedicineSchedule[from]" has a null value in JSON.');
        assert(json.containsKey(r'to'), 'Required key "MedicineSchedule[to]" is missing from JSON.');
        assert(json[r'to'] != null, 'Required key "MedicineSchedule[to]" has a null value in JSON.');
        assert(json.containsKey(r'doseTimes'), 'Required key "MedicineSchedule[doseTimes]" is missing from JSON.');
        assert(json[r'doseTimes'] != null, 'Required key "MedicineSchedule[doseTimes]" has a null value in JSON.');
        assert(json.containsKey(r'prompts'), 'Required key "MedicineSchedule[prompts]" is missing from JSON.');
        assert(json[r'prompts'] != null, 'Required key "MedicineSchedule[prompts]" has a null value in JSON.');
        return true;
      }());

      return MedicineSchedule(
        timezone: mapValueOfType<String>(json, r'timezone')!,
        from: mapDateTime(json, r'from', r'')!,
        to: mapDateTime(json, r'to', r'')!,
        doseTimes: DoseTime.listFromJson(json[r'doseTimes']),
        prompts: MedicinePrompt.listFromJson(json[r'prompts']),
      );
    }
    return null;
  }

  static List<MedicineSchedule> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MedicineSchedule>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MedicineSchedule.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MedicineSchedule> mapFromJson(dynamic json) {
    final map = <String, MedicineSchedule>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MedicineSchedule.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MedicineSchedule-objects as value to a dart map
  static Map<String, List<MedicineSchedule>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MedicineSchedule>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MedicineSchedule.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'timezone',
    'from',
    'to',
    'doseTimes',
    'prompts',
  };
}

