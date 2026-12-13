//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WeeklyProgressResult {
  /// Returns a new [WeeklyProgressResult] instance.
  WeeklyProgressResult({
    required this.record,
    this.previous,
    required this.areas,
    required this.nextStep,
    required this.phq9Early,
    this.supportEvent,
    required this.disclaimer,
  });

  WeeklyProgressRecord record;

  WeeklyProgressResultPrevious? previous;

  WeeklyProgressResultAreas areas;

  WeeklyProgressResultNextStepEnum nextStep;

  /// The monthly check was brought forward
  bool phq9Early;

  SupportEvent? supportEvent;

  WeeklyProgressQuestionsIntro disclaimer;

  @override
  bool operator ==(Object other) => identical(this, other) || other is WeeklyProgressResult &&
    other.record == record &&
    other.previous == previous &&
    other.areas == areas &&
    other.nextStep == nextStep &&
    other.phq9Early == phq9Early &&
    other.supportEvent == supportEvent &&
    other.disclaimer == disclaimer;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (record.hashCode) +
    (previous == null ? 0 : previous!.hashCode) +
    (areas.hashCode) +
    (nextStep.hashCode) +
    (phq9Early.hashCode) +
    (supportEvent == null ? 0 : supportEvent!.hashCode) +
    (disclaimer.hashCode);

  @override
  String toString() => 'WeeklyProgressResult[record=$record, previous=$previous, areas=$areas, nextStep=$nextStep, phq9Early=$phq9Early, supportEvent=$supportEvent, disclaimer=$disclaimer]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'record'] = this.record;
    if (this.previous != null) {
      json[r'previous'] = this.previous;
    } else {
      json[r'previous'] = null;
    }
      json[r'areas'] = this.areas;
      json[r'nextStep'] = this.nextStep;
      json[r'phq9Early'] = this.phq9Early;
    if (this.supportEvent != null) {
      json[r'supportEvent'] = this.supportEvent;
    } else {
      json[r'supportEvent'] = null;
    }
      json[r'disclaimer'] = this.disclaimer;
    return json;
  }

  /// Returns a new [WeeklyProgressResult] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WeeklyProgressResult? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'record'), 'Required key "WeeklyProgressResult[record]" is missing from JSON.');
        assert(json[r'record'] != null, 'Required key "WeeklyProgressResult[record]" has a null value in JSON.');
        assert(json.containsKey(r'areas'), 'Required key "WeeklyProgressResult[areas]" is missing from JSON.');
        assert(json[r'areas'] != null, 'Required key "WeeklyProgressResult[areas]" has a null value in JSON.');
        assert(json.containsKey(r'nextStep'), 'Required key "WeeklyProgressResult[nextStep]" is missing from JSON.');
        assert(json[r'nextStep'] != null, 'Required key "WeeklyProgressResult[nextStep]" has a null value in JSON.');
        assert(json.containsKey(r'phq9Early'), 'Required key "WeeklyProgressResult[phq9Early]" is missing from JSON.');
        assert(json[r'phq9Early'] != null, 'Required key "WeeklyProgressResult[phq9Early]" has a null value in JSON.');
        assert(json.containsKey(r'disclaimer'), 'Required key "WeeklyProgressResult[disclaimer]" is missing from JSON.');
        assert(json[r'disclaimer'] != null, 'Required key "WeeklyProgressResult[disclaimer]" has a null value in JSON.');
        return true;
      }());

      return WeeklyProgressResult(
        record: WeeklyProgressRecord.fromJson(json[r'record'])!,
        previous: WeeklyProgressResultPrevious.fromJson(json[r'previous']),
        areas: WeeklyProgressResultAreas.fromJson(json[r'areas'])!,
        nextStep: WeeklyProgressResultNextStepEnum.fromJson(json[r'nextStep'])!,
        phq9Early: mapValueOfType<bool>(json, r'phq9Early')!,
        supportEvent: SupportEvent.fromJson(json[r'supportEvent']),
        disclaimer: WeeklyProgressQuestionsIntro.fromJson(json[r'disclaimer'])!,
      );
    }
    return null;
  }

  static List<WeeklyProgressResult> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressResult>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressResult.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WeeklyProgressResult> mapFromJson(dynamic json) {
    final map = <String, WeeklyProgressResult>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WeeklyProgressResult.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WeeklyProgressResult-objects as value to a dart map
  static Map<String, List<WeeklyProgressResult>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<WeeklyProgressResult>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WeeklyProgressResult.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'record',
    'areas',
    'nextStep',
    'phq9Early',
    'disclaimer',
  };
}


enum WeeklyProgressResultNextStepEnum {
  encourage._(r'encourage'),
  extraSupport._(r'extra_support'),
  professional._(r'professional'),
  ;

  /// Instantiate a new enum with the provided value.
  const WeeklyProgressResultNextStepEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [WeeklyProgressResultNextStepEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static WeeklyProgressResultNextStepEnum? fromJson(dynamic value) => WeeklyProgressResultNextStepEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [WeeklyProgressResultNextStepEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<WeeklyProgressResultNextStepEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <WeeklyProgressResultNextStepEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyProgressResultNextStepEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [WeeklyProgressResultNextStepEnum] to String,
/// and [decode] dynamic data back to [WeeklyProgressResultNextStepEnum].
class WeeklyProgressResultNextStepEnumTypeTransformer {
  factory WeeklyProgressResultNextStepEnumTypeTransformer() => _instance ??= const WeeklyProgressResultNextStepEnumTypeTransformer._();

  const WeeklyProgressResultNextStepEnumTypeTransformer._();

  String encode(WeeklyProgressResultNextStepEnum data) => data._value;

  /// Returns the instance of [WeeklyProgressResultNextStepEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  WeeklyProgressResultNextStepEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is WeeklyProgressResultNextStepEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'encourage': return WeeklyProgressResultNextStepEnum.encourage;
        case r'extra_support': return WeeklyProgressResultNextStepEnum.extraSupport;
        case r'professional': return WeeklyProgressResultNextStepEnum.professional;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static WeeklyProgressResultNextStepEnumTypeTransformer? _instance;
}


