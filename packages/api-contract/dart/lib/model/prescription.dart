//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Prescription {
  /// Returns a new [Prescription] instance.
  Prescription({
    required this.id,
    required this.name,
    required this.doseText,
    this.times = const [],
    this.note,
    this.prescribedByNote,
    required this.active,
    required this.createdAt,
    this.source_,
    this.scanId,
    this.form,
    this.strengthText,
    this.instructionsText,
    this.phases = const [],
    this.startDate,
    this.endDate,
    this.status,
  });

  String id;

  String name;

  String doseText;

  List<String> times;

  String? note;

  String? prescribedByNote;

  bool active;

  DateTime createdAt;

  PrescriptionSource_Enum? source_;

  String? scanId;

  RxForm? form;

  String? strengthText;

  String? instructionsText;

  List<RxPhase> phases;

  DateTime? startDate;

  DateTime? endDate;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  RxStatus? status;

  @override
  bool operator ==(Object other) => identical(this, other) || other is Prescription &&
    other.id == id &&
    other.name == name &&
    other.doseText == doseText &&
    _deepEquality.equals(other.times, times) &&
    other.note == note &&
    other.prescribedByNote == prescribedByNote &&
    other.active == active &&
    other.createdAt == createdAt &&
    other.source_ == source_ &&
    other.scanId == scanId &&
    other.form == form &&
    other.strengthText == strengthText &&
    other.instructionsText == instructionsText &&
    _deepEquality.equals(other.phases, phases) &&
    other.startDate == startDate &&
    other.endDate == endDate &&
    other.status == status;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (name.hashCode) +
    (doseText.hashCode) +
    (times.hashCode) +
    (note == null ? 0 : note!.hashCode) +
    (prescribedByNote == null ? 0 : prescribedByNote!.hashCode) +
    (active.hashCode) +
    (createdAt.hashCode) +
    (source_ == null ? 0 : source_!.hashCode) +
    (scanId == null ? 0 : scanId!.hashCode) +
    (form == null ? 0 : form!.hashCode) +
    (strengthText == null ? 0 : strengthText!.hashCode) +
    (instructionsText == null ? 0 : instructionsText!.hashCode) +
    (phases.hashCode) +
    (startDate == null ? 0 : startDate!.hashCode) +
    (endDate == null ? 0 : endDate!.hashCode) +
    (status == null ? 0 : status!.hashCode);

  @override
  String toString() => 'Prescription[id=$id, name=$name, doseText=$doseText, times=$times, note=$note, prescribedByNote=$prescribedByNote, active=$active, createdAt=$createdAt, source_=$source_, scanId=$scanId, form=$form, strengthText=$strengthText, instructionsText=$instructionsText, phases=$phases, startDate=$startDate, endDate=$endDate, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'name'] = this.name;
      json[r'doseText'] = this.doseText;
      json[r'times'] = this.times;
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    if (this.prescribedByNote != null) {
      json[r'prescribedByNote'] = this.prescribedByNote;
    } else {
      json[r'prescribedByNote'] = null;
    }
      json[r'active'] = this.active;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
    if (this.source_ != null) {
      json[r'source'] = this.source_;
    } else {
      json[r'source'] = null;
    }
    if (this.scanId != null) {
      json[r'scanId'] = this.scanId;
    } else {
      json[r'scanId'] = null;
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
      json[r'phases'] = this.phases;
    if (this.startDate != null) {
      json[r'startDate'] = _dateFormatter.format(this.startDate!);
    } else {
      json[r'startDate'] = null;
    }
    if (this.endDate != null) {
      json[r'endDate'] = _dateFormatter.format(this.endDate!);
    } else {
      json[r'endDate'] = null;
    }
    if (this.status != null) {
      json[r'status'] = this.status;
    } else {
      json[r'status'] = null;
    }
    return json;
  }

  /// Returns a new [Prescription] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Prescription? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "Prescription[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "Prescription[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "Prescription[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "Prescription[name]" has a null value in JSON.');
        assert(json.containsKey(r'doseText'), 'Required key "Prescription[doseText]" is missing from JSON.');
        assert(json[r'doseText'] != null, 'Required key "Prescription[doseText]" has a null value in JSON.');
        assert(json.containsKey(r'times'), 'Required key "Prescription[times]" is missing from JSON.');
        assert(json[r'times'] != null, 'Required key "Prescription[times]" has a null value in JSON.');
        assert(json.containsKey(r'active'), 'Required key "Prescription[active]" is missing from JSON.');
        assert(json[r'active'] != null, 'Required key "Prescription[active]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "Prescription[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "Prescription[createdAt]" has a null value in JSON.');
        return true;
      }());

      return Prescription(
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        doseText: mapValueOfType<String>(json, r'doseText')!,
        times: json[r'times'] is Iterable
            ? (json[r'times'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        note: mapValueOfType<String>(json, r'note'),
        prescribedByNote: mapValueOfType<String>(json, r'prescribedByNote'),
        active: mapValueOfType<bool>(json, r'active')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        source_: PrescriptionSource_Enum.fromJson(json[r'source']),
        scanId: mapValueOfType<String>(json, r'scanId'),
        form: RxForm.fromJson(json[r'form']),
        strengthText: mapValueOfType<String>(json, r'strengthText'),
        instructionsText: mapValueOfType<String>(json, r'instructionsText'),
        phases: RxPhase.listFromJson(json[r'phases']),
        startDate: mapDateTime(json, r'startDate', r''),
        endDate: mapDateTime(json, r'endDate', r''),
        status: RxStatus.fromJson(json[r'status']),
      );
    }
    return null;
  }

  static List<Prescription> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <Prescription>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Prescription.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Prescription> mapFromJson(dynamic json) {
    final map = <String, Prescription>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Prescription.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Prescription-objects as value to a dart map
  static Map<String, List<Prescription>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<Prescription>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Prescription.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'name',
    'doseText',
    'times',
    'active',
    'createdAt',
  };
}


enum PrescriptionSource_Enum {
  manual._(r'manual'),
  scan._(r'scan'),
  ;

  /// Instantiate a new enum with the provided value.
  const PrescriptionSource_Enum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [PrescriptionSource_Enum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static PrescriptionSource_Enum? fromJson(dynamic value) => PrescriptionSource_EnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [PrescriptionSource_Enum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<PrescriptionSource_Enum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PrescriptionSource_Enum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrescriptionSource_Enum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [PrescriptionSource_Enum] to String,
/// and [decode] dynamic data back to [PrescriptionSource_Enum].
class PrescriptionSource_EnumTypeTransformer {
  factory PrescriptionSource_EnumTypeTransformer() => _instance ??= const PrescriptionSource_EnumTypeTransformer._();

  const PrescriptionSource_EnumTypeTransformer._();

  String encode(PrescriptionSource_Enum data) => data._value;

  /// Returns the instance of [PrescriptionSource_Enum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  PrescriptionSource_Enum? decode(dynamic data, {bool allowNull = true}) {
    if (data is PrescriptionSource_Enum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'manual': return PrescriptionSource_Enum.manual;
        case r'scan': return PrescriptionSource_Enum.scan;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static PrescriptionSource_EnumTypeTransformer? _instance;
}


