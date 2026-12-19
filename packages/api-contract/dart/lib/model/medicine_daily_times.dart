//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MedicineDailyTimes {
  /// Returns a new [MedicineDailyTimes] instance.
  MedicineDailyTimes({
    required this.wake,
    required this.breakfast,
    required this.lunch,
    required this.dinner,
    required this.bedtime,
  });

  String wake;

  String breakfast;

  String lunch;

  String dinner;

  String bedtime;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MedicineDailyTimes &&
    other.wake == wake &&
    other.breakfast == breakfast &&
    other.lunch == lunch &&
    other.dinner == dinner &&
    other.bedtime == bedtime;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (wake.hashCode) +
    (breakfast.hashCode) +
    (lunch.hashCode) +
    (dinner.hashCode) +
    (bedtime.hashCode);

  @override
  String toString() => 'MedicineDailyTimes[wake=$wake, breakfast=$breakfast, lunch=$lunch, dinner=$dinner, bedtime=$bedtime]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'wake'] = this.wake;
      json[r'breakfast'] = this.breakfast;
      json[r'lunch'] = this.lunch;
      json[r'dinner'] = this.dinner;
      json[r'bedtime'] = this.bedtime;
    return json;
  }

  /// Returns a new [MedicineDailyTimes] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MedicineDailyTimes? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'wake'), 'Required key "MedicineDailyTimes[wake]" is missing from JSON.');
        assert(json[r'wake'] != null, 'Required key "MedicineDailyTimes[wake]" has a null value in JSON.');
        assert(json.containsKey(r'breakfast'), 'Required key "MedicineDailyTimes[breakfast]" is missing from JSON.');
        assert(json[r'breakfast'] != null, 'Required key "MedicineDailyTimes[breakfast]" has a null value in JSON.');
        assert(json.containsKey(r'lunch'), 'Required key "MedicineDailyTimes[lunch]" is missing from JSON.');
        assert(json[r'lunch'] != null, 'Required key "MedicineDailyTimes[lunch]" has a null value in JSON.');
        assert(json.containsKey(r'dinner'), 'Required key "MedicineDailyTimes[dinner]" is missing from JSON.');
        assert(json[r'dinner'] != null, 'Required key "MedicineDailyTimes[dinner]" has a null value in JSON.');
        assert(json.containsKey(r'bedtime'), 'Required key "MedicineDailyTimes[bedtime]" is missing from JSON.');
        assert(json[r'bedtime'] != null, 'Required key "MedicineDailyTimes[bedtime]" has a null value in JSON.');
        return true;
      }());

      return MedicineDailyTimes(
        wake: mapValueOfType<String>(json, r'wake')!,
        breakfast: mapValueOfType<String>(json, r'breakfast')!,
        lunch: mapValueOfType<String>(json, r'lunch')!,
        dinner: mapValueOfType<String>(json, r'dinner')!,
        bedtime: mapValueOfType<String>(json, r'bedtime')!,
      );
    }
    return null;
  }

  static List<MedicineDailyTimes> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MedicineDailyTimes>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MedicineDailyTimes.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MedicineDailyTimes> mapFromJson(dynamic json) {
    final map = <String, MedicineDailyTimes>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MedicineDailyTimes.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MedicineDailyTimes-objects as value to a dart map
  static Map<String, List<MedicineDailyTimes>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MedicineDailyTimes>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MedicineDailyTimes.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'wake',
    'breakfast',
    'lunch',
    'dinner',
    'bedtime',
  };
}

