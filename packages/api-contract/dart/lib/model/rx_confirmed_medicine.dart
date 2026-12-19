//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RxConfirmedMedicine {
  /// Returns a new [RxConfirmedMedicine] instance.
  RxConfirmedMedicine({
    this.draftId,
    required this.name,
    this.form,
    this.strengthText,
    this.doseText,
    this.instructionsText,
    this.phases = const [],
    required this.confirmed,
    this.checked = const [],
  });

  /// The review card it came from; absent for a medicine the patient added.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? draftId;

  String name;

  RxForm? form;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? strengthText;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? doseText;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? instructionsText;

  List<RxPhase> phases;

  /// The patient pressed \"Looks right\".
  RxConfirmedMedicineConfirmedEnum confirmed;

  List<RxField> checked;

  @override
  bool operator ==(Object other) => identical(this, other) || other is RxConfirmedMedicine &&
    other.draftId == draftId &&
    other.name == name &&
    other.form == form &&
    other.strengthText == strengthText &&
    other.doseText == doseText &&
    other.instructionsText == instructionsText &&
    _deepEquality.equals(other.phases, phases) &&
    other.confirmed == confirmed &&
    _deepEquality.equals(other.checked, checked);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (draftId == null ? 0 : draftId!.hashCode) +
    (name.hashCode) +
    (form == null ? 0 : form!.hashCode) +
    (strengthText == null ? 0 : strengthText!.hashCode) +
    (doseText == null ? 0 : doseText!.hashCode) +
    (instructionsText == null ? 0 : instructionsText!.hashCode) +
    (phases.hashCode) +
    (confirmed.hashCode) +
    (checked.hashCode);

  @override
  String toString() => 'RxConfirmedMedicine[draftId=$draftId, name=$name, form=$form, strengthText=$strengthText, doseText=$doseText, instructionsText=$instructionsText, phases=$phases, confirmed=$confirmed, checked=$checked]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.draftId != null) {
      json[r'draftId'] = this.draftId;
    } else {
      json[r'draftId'] = null;
    }
      json[r'name'] = this.name;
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
    if (this.doseText != null) {
      json[r'doseText'] = this.doseText;
    } else {
      json[r'doseText'] = null;
    }
    if (this.instructionsText != null) {
      json[r'instructionsText'] = this.instructionsText;
    } else {
      json[r'instructionsText'] = null;
    }
      json[r'phases'] = this.phases;
      json[r'confirmed'] = this.confirmed;
      json[r'checked'] = this.checked;
    return json;
  }

  /// Returns a new [RxConfirmedMedicine] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RxConfirmedMedicine? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'name'), 'Required key "RxConfirmedMedicine[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "RxConfirmedMedicine[name]" has a null value in JSON.');
        assert(json.containsKey(r'phases'), 'Required key "RxConfirmedMedicine[phases]" is missing from JSON.');
        assert(json[r'phases'] != null, 'Required key "RxConfirmedMedicine[phases]" has a null value in JSON.');
        assert(json.containsKey(r'confirmed'), 'Required key "RxConfirmedMedicine[confirmed]" is missing from JSON.');
        assert(json[r'confirmed'] != null, 'Required key "RxConfirmedMedicine[confirmed]" has a null value in JSON.');
        return true;
      }());

      return RxConfirmedMedicine(
        draftId: mapValueOfType<String>(json, r'draftId'),
        name: mapValueOfType<String>(json, r'name')!,
        form: RxForm.fromJson(json[r'form']),
        strengthText: mapValueOfType<String>(json, r'strengthText'),
        doseText: mapValueOfType<String>(json, r'doseText'),
        instructionsText: mapValueOfType<String>(json, r'instructionsText'),
        phases: RxPhase.listFromJson(json[r'phases']),
        confirmed: RxConfirmedMedicineConfirmedEnum.fromJson(json[r'confirmed'])!,
        checked: RxField.listFromJson(json[r'checked']),
      );
    }
    return null;
  }

  static List<RxConfirmedMedicine> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RxConfirmedMedicine>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RxConfirmedMedicine.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RxConfirmedMedicine> mapFromJson(dynamic json) {
    final map = <String, RxConfirmedMedicine>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RxConfirmedMedicine.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RxConfirmedMedicine-objects as value to a dart map
  static Map<String, List<RxConfirmedMedicine>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<RxConfirmedMedicine>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RxConfirmedMedicine.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
    'phases',
    'confirmed',
  };
}

/// The patient pressed \"Looks right\".
enum RxConfirmedMedicineConfirmedEnum {
  true_._('true'),
  ;

  /// Instantiate a new enum with the provided value.
  const RxConfirmedMedicineConfirmedEnum._(this._value);

  /// The underlying value of this enum member.
  final bool _value;

  @override
  String toString() => _value.toString();

  /// Encodes this enum as a value suitable for JSON.
  bool toJson() => _value;

  /// Returns the instance of [RxConfirmedMedicineConfirmedEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static RxConfirmedMedicineConfirmedEnum? fromJson(dynamic value) => RxConfirmedMedicineConfirmedEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [RxConfirmedMedicineConfirmedEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<RxConfirmedMedicineConfirmedEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RxConfirmedMedicineConfirmedEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RxConfirmedMedicineConfirmedEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [RxConfirmedMedicineConfirmedEnum] to bool,
/// and [decode] dynamic data back to [RxConfirmedMedicineConfirmedEnum].
class RxConfirmedMedicineConfirmedEnumTypeTransformer {
  factory RxConfirmedMedicineConfirmedEnumTypeTransformer() => _instance ??= const RxConfirmedMedicineConfirmedEnumTypeTransformer._();

  const RxConfirmedMedicineConfirmedEnumTypeTransformer._();

  bool encode(RxConfirmedMedicineConfirmedEnum data) => data._value;

  /// Returns the instance of [RxConfirmedMedicineConfirmedEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  RxConfirmedMedicineConfirmedEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is RxConfirmedMedicineConfirmedEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case 'true': return RxConfirmedMedicineConfirmedEnum.true_;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static RxConfirmedMedicineConfirmedEnumTypeTransformer? _instance;
}


