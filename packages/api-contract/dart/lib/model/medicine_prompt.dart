//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MedicinePrompt {
  /// Returns a new [MedicinePrompt] instance.
  MedicinePrompt({
    required this.kind,
    required this.prescriptionId,
    required this.name,
    required this.date,
    required this.time,
    required this.at,
  });

  MedicinePromptKindEnum kind;

  String prescriptionId;

  String name;

  DateTime date;

  String time;

  DateTime at;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MedicinePrompt &&
    other.kind == kind &&
    other.prescriptionId == prescriptionId &&
    other.name == name &&
    other.date == date &&
    other.time == time &&
    other.at == at;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (kind.hashCode) +
    (prescriptionId.hashCode) +
    (name.hashCode) +
    (date.hashCode) +
    (time.hashCode) +
    (at.hashCode);

  @override
  String toString() => 'MedicinePrompt[kind=$kind, prescriptionId=$prescriptionId, name=$name, date=$date, time=$time, at=$at]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'kind'] = this.kind;
      json[r'prescriptionId'] = this.prescriptionId;
      json[r'name'] = this.name;
      json[r'date'] = _dateFormatter.format(this.date);
      json[r'time'] = this.time;
      json[r'at'] = this.at.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [MedicinePrompt] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MedicinePrompt? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'), 'Required key "MedicinePrompt[kind]" is missing from JSON.');
        assert(json[r'kind'] != null, 'Required key "MedicinePrompt[kind]" has a null value in JSON.');
        assert(json.containsKey(r'prescriptionId'), 'Required key "MedicinePrompt[prescriptionId]" is missing from JSON.');
        assert(json[r'prescriptionId'] != null, 'Required key "MedicinePrompt[prescriptionId]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "MedicinePrompt[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "MedicinePrompt[name]" has a null value in JSON.');
        assert(json.containsKey(r'date'), 'Required key "MedicinePrompt[date]" is missing from JSON.');
        assert(json[r'date'] != null, 'Required key "MedicinePrompt[date]" has a null value in JSON.');
        assert(json.containsKey(r'time'), 'Required key "MedicinePrompt[time]" is missing from JSON.');
        assert(json[r'time'] != null, 'Required key "MedicinePrompt[time]" has a null value in JSON.');
        assert(json.containsKey(r'at'), 'Required key "MedicinePrompt[at]" is missing from JSON.');
        assert(json[r'at'] != null, 'Required key "MedicinePrompt[at]" has a null value in JSON.');
        return true;
      }());

      return MedicinePrompt(
        kind: MedicinePromptKindEnum.fromJson(json[r'kind'])!,
        prescriptionId: mapValueOfType<String>(json, r'prescriptionId')!,
        name: mapValueOfType<String>(json, r'name')!,
        date: mapDateTime(json, r'date', r'')!,
        time: mapValueOfType<String>(json, r'time')!,
        at: mapDateTime(json, r'at', r'')!,
      );
    }
    return null;
  }

  static List<MedicinePrompt> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MedicinePrompt>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MedicinePrompt.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MedicinePrompt> mapFromJson(dynamic json) {
    final map = <String, MedicinePrompt>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MedicinePrompt.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MedicinePrompt-objects as value to a dart map
  static Map<String, List<MedicinePrompt>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MedicinePrompt>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MedicinePrompt.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'kind',
    'prescriptionId',
    'name',
    'date',
    'time',
    'at',
  };
}


enum MedicinePromptKindEnum {
  lastDayTomorrow._(r'last_day_tomorrow'),
  stillTaking._(r'still_taking'),
  ;

  /// Instantiate a new enum with the provided value.
  const MedicinePromptKindEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [MedicinePromptKindEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static MedicinePromptKindEnum? fromJson(dynamic value) => MedicinePromptKindEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [MedicinePromptKindEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<MedicinePromptKindEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MedicinePromptKindEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MedicinePromptKindEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [MedicinePromptKindEnum] to String,
/// and [decode] dynamic data back to [MedicinePromptKindEnum].
class MedicinePromptKindEnumTypeTransformer {
  factory MedicinePromptKindEnumTypeTransformer() => _instance ??= const MedicinePromptKindEnumTypeTransformer._();

  const MedicinePromptKindEnumTypeTransformer._();

  String encode(MedicinePromptKindEnum data) => data._value;

  /// Returns the instance of [MedicinePromptKindEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  MedicinePromptKindEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is MedicinePromptKindEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'last_day_tomorrow': return MedicinePromptKindEnum.lastDayTomorrow;
        case r'still_taking': return MedicinePromptKindEnum.stillTaking;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static MedicinePromptKindEnumTypeTransformer? _instance;
}


