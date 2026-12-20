//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Dose {
  /// Returns a new [Dose] instance.
  Dose({
    required this.id,
    required this.prescriptionId,
    required this.name,
    required this.doseText,
    this.note,
    required this.time,
    required this.scheduledFor,
    required this.status,
    this.respondedAt,
    this.meal,
    this.form,
    this.strengthText,
    this.instructionsText,
  });

  String id;

  String prescriptionId;

  String name;

  String doseText;

  String? note;

  /// Local HH:mm
  String time;

  DateTime scheduledFor;

  DoseStatusEnum status;

  DateTime? respondedAt;

  RxMeal? meal;

  String? form;

  String? strengthText;

  String? instructionsText;

  @override
  bool operator ==(Object other) => identical(this, other) || other is Dose &&
    other.id == id &&
    other.prescriptionId == prescriptionId &&
    other.name == name &&
    other.doseText == doseText &&
    other.note == note &&
    other.time == time &&
    other.scheduledFor == scheduledFor &&
    other.status == status &&
    other.respondedAt == respondedAt &&
    other.meal == meal &&
    other.form == form &&
    other.strengthText == strengthText &&
    other.instructionsText == instructionsText;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (prescriptionId.hashCode) +
    (name.hashCode) +
    (doseText.hashCode) +
    (note == null ? 0 : note!.hashCode) +
    (time.hashCode) +
    (scheduledFor.hashCode) +
    (status.hashCode) +
    (respondedAt == null ? 0 : respondedAt!.hashCode) +
    (meal == null ? 0 : meal!.hashCode) +
    (form == null ? 0 : form!.hashCode) +
    (strengthText == null ? 0 : strengthText!.hashCode) +
    (instructionsText == null ? 0 : instructionsText!.hashCode);

  @override
  String toString() => 'Dose[id=$id, prescriptionId=$prescriptionId, name=$name, doseText=$doseText, note=$note, time=$time, scheduledFor=$scheduledFor, status=$status, respondedAt=$respondedAt, meal=$meal, form=$form, strengthText=$strengthText, instructionsText=$instructionsText]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'prescriptionId'] = this.prescriptionId;
      json[r'name'] = this.name;
      json[r'doseText'] = this.doseText;
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
      json[r'time'] = this.time;
      json[r'scheduledFor'] = this.scheduledFor.toUtc().toIso8601String();
      json[r'status'] = this.status;
    if (this.respondedAt != null) {
      json[r'respondedAt'] = this.respondedAt!.toUtc().toIso8601String();
    } else {
      json[r'respondedAt'] = null;
    }
    if (this.meal != null) {
      json[r'meal'] = this.meal;
    } else {
      json[r'meal'] = null;
    }
    if (this.form != null) {
      json[r'form'] = this.form;
    } else {
      json[r'form'] = null;
    }
    if (this.strengthText != null) {
      json[r'strengthText'] = this.strengthText;
    } else {
      json[r'strengthText'] = null;
    }
    if (this.instructionsText != null) {
      json[r'instructionsText'] = this.instructionsText;
    } else {
      json[r'instructionsText'] = null;
    }
    return json;
  }

  /// Returns a new [Dose] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Dose? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "Dose[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "Dose[id]" has a null value in JSON.');
        assert(json.containsKey(r'prescriptionId'), 'Required key "Dose[prescriptionId]" is missing from JSON.');
        assert(json[r'prescriptionId'] != null, 'Required key "Dose[prescriptionId]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "Dose[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "Dose[name]" has a null value in JSON.');
        assert(json.containsKey(r'doseText'), 'Required key "Dose[doseText]" is missing from JSON.');
        assert(json[r'doseText'] != null, 'Required key "Dose[doseText]" has a null value in JSON.');
        assert(json.containsKey(r'time'), 'Required key "Dose[time]" is missing from JSON.');
        assert(json[r'time'] != null, 'Required key "Dose[time]" has a null value in JSON.');
        assert(json.containsKey(r'scheduledFor'), 'Required key "Dose[scheduledFor]" is missing from JSON.');
        assert(json[r'scheduledFor'] != null, 'Required key "Dose[scheduledFor]" has a null value in JSON.');
        assert(json.containsKey(r'status'), 'Required key "Dose[status]" is missing from JSON.');
        assert(json[r'status'] != null, 'Required key "Dose[status]" has a null value in JSON.');
        return true;
      }());

      return Dose(
        id: mapValueOfType<String>(json, r'id')!,
        prescriptionId: mapValueOfType<String>(json, r'prescriptionId')!,
        name: mapValueOfType<String>(json, r'name')!,
        doseText: mapValueOfType<String>(json, r'doseText')!,
        note: mapValueOfType<String>(json, r'note'),
        time: mapValueOfType<String>(json, r'time')!,
        scheduledFor: mapDateTime(json, r'scheduledFor', r'')!,
        status: DoseStatusEnum.fromJson(json[r'status'])!,
        respondedAt: mapDateTime(json, r'respondedAt', r''),
        meal: RxMeal.fromJson(json[r'meal']),
        form: mapValueOfType<String>(json, r'form'),
        strengthText: mapValueOfType<String>(json, r'strengthText'),
        instructionsText: mapValueOfType<String>(json, r'instructionsText'),
      );
    }
    return null;
  }

  static List<Dose> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <Dose>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Dose.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Dose> mapFromJson(dynamic json) {
    final map = <String, Dose>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Dose.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Dose-objects as value to a dart map
  static Map<String, List<Dose>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<Dose>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Dose.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'prescriptionId',
    'name',
    'doseText',
    'time',
    'scheduledFor',
    'status',
  };
}


enum DoseStatusEnum {
  pending._(r'pending'),
  taken._(r'taken'),
  skipped._(r'skipped'),
  missed._(r'missed'),
  ;

  /// Instantiate a new enum with the provided value.
  const DoseStatusEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [DoseStatusEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static DoseStatusEnum? fromJson(dynamic value) => DoseStatusEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [DoseStatusEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<DoseStatusEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <DoseStatusEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DoseStatusEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [DoseStatusEnum] to String,
/// and [decode] dynamic data back to [DoseStatusEnum].
class DoseStatusEnumTypeTransformer {
  factory DoseStatusEnumTypeTransformer() => _instance ??= const DoseStatusEnumTypeTransformer._();

  const DoseStatusEnumTypeTransformer._();

  String encode(DoseStatusEnum data) => data._value;

  /// Returns the instance of [DoseStatusEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  DoseStatusEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is DoseStatusEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'pending': return DoseStatusEnum.pending;
        case r'taken': return DoseStatusEnum.taken;
        case r'skipped': return DoseStatusEnum.skipped;
        case r'missed': return DoseStatusEnum.missed;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static DoseStatusEnumTypeTransformer? _instance;
}


