//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class JournalResult {
  /// Returns a new [JournalResult] instance.
  JournalResult({
    required this.entry,
    required this.riskLevel,
    required this.supportEvent,
    this.support,
  });

  JournalEntry entry;

  JournalResultRiskLevelEnum riskLevel;

  SupportEvent? supportEvent;

  EmergencySupport? support;

  @override
  bool operator ==(Object other) => identical(this, other) || other is JournalResult &&
    other.entry == entry &&
    other.riskLevel == riskLevel &&
    other.supportEvent == supportEvent &&
    other.support == support;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (entry.hashCode) +
    (riskLevel.hashCode) +
    (supportEvent == null ? 0 : supportEvent!.hashCode) +
    (support == null ? 0 : support!.hashCode);

  @override
  String toString() => 'JournalResult[entry=$entry, riskLevel=$riskLevel, supportEvent=$supportEvent, support=$support]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'entry'] = this.entry;
      json[r'riskLevel'] = this.riskLevel;
    if (this.supportEvent != null) {
      json[r'supportEvent'] = this.supportEvent;
    } else {
      json[r'supportEvent'] = null;
    }
    if (this.support != null) {
      json[r'support'] = this.support;
    } else {
      json[r'support'] = null;
    }
    return json;
  }

  /// Returns a new [JournalResult] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static JournalResult? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'entry'), 'Required key "JournalResult[entry]" is missing from JSON.');
        assert(json[r'entry'] != null, 'Required key "JournalResult[entry]" has a null value in JSON.');
        assert(json.containsKey(r'riskLevel'), 'Required key "JournalResult[riskLevel]" is missing from JSON.');
        assert(json[r'riskLevel'] != null, 'Required key "JournalResult[riskLevel]" has a null value in JSON.');
        assert(json.containsKey(r'supportEvent'), 'Required key "JournalResult[supportEvent]" is missing from JSON.');
        return true;
      }());

      return JournalResult(
        entry: JournalEntry.fromJson(json[r'entry'])!,
        riskLevel: JournalResultRiskLevelEnum.fromJson(json[r'riskLevel'])!,
        supportEvent: SupportEvent.fromJson(json[r'supportEvent']),
        support: EmergencySupport.fromJson(json[r'support']),
      );
    }
    return null;
  }

  static List<JournalResult> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <JournalResult>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = JournalResult.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, JournalResult> mapFromJson(dynamic json) {
    final map = <String, JournalResult>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = JournalResult.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of JournalResult-objects as value to a dart map
  static Map<String, List<JournalResult>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<JournalResult>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = JournalResult.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'entry',
    'riskLevel',
    'supportEvent',
  };
}


enum JournalResultRiskLevelEnum {
  none._(r'none'),
  concern._(r'concern'),
  crisis._(r'crisis'),
  ;

  /// Instantiate a new enum with the provided value.
  const JournalResultRiskLevelEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [JournalResultRiskLevelEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static JournalResultRiskLevelEnum? fromJson(dynamic value) => JournalResultRiskLevelEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [JournalResultRiskLevelEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<JournalResultRiskLevelEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <JournalResultRiskLevelEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = JournalResultRiskLevelEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [JournalResultRiskLevelEnum] to String,
/// and [decode] dynamic data back to [JournalResultRiskLevelEnum].
class JournalResultRiskLevelEnumTypeTransformer {
  factory JournalResultRiskLevelEnumTypeTransformer() => _instance ??= const JournalResultRiskLevelEnumTypeTransformer._();

  const JournalResultRiskLevelEnumTypeTransformer._();

  String encode(JournalResultRiskLevelEnum data) => data._value;

  /// Returns the instance of [JournalResultRiskLevelEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  JournalResultRiskLevelEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is JournalResultRiskLevelEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'none': return JournalResultRiskLevelEnum.none;
        case r'concern': return JournalResultRiskLevelEnum.concern;
        case r'crisis': return JournalResultRiskLevelEnum.crisis;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static JournalResultRiskLevelEnumTypeTransformer? _instance;
}


