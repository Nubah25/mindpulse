//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CheckinNext {
  /// Returns a new [CheckinNext] instance.
  CheckinNext({
    required this.kind,
    required this.due,
    this.lastSubmittedAt,
    required this.set_,
  });

  CheckinNextKindEnum kind;

  bool due;

  DateTime? lastSubmittedAt;

  QuestionSet set_;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CheckinNext &&
    other.kind == kind &&
    other.due == due &&
    other.lastSubmittedAt == lastSubmittedAt &&
    other.set_ == set_;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (kind.hashCode) +
    (due.hashCode) +
    (lastSubmittedAt == null ? 0 : lastSubmittedAt!.hashCode) +
    (set_.hashCode);

  @override
  String toString() => 'CheckinNext[kind=$kind, due=$due, lastSubmittedAt=$lastSubmittedAt, set_=$set_]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'kind'] = this.kind;
      json[r'due'] = this.due;
    if (this.lastSubmittedAt != null) {
      json[r'lastSubmittedAt'] = this.lastSubmittedAt!.toUtc().toIso8601String();
    } else {
      json[r'lastSubmittedAt'] = null;
    }
      json[r'set'] = this.set_;
    return json;
  }

  /// Returns a new [CheckinNext] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CheckinNext? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'), 'Required key "CheckinNext[kind]" is missing from JSON.');
        assert(json[r'kind'] != null, 'Required key "CheckinNext[kind]" has a null value in JSON.');
        assert(json.containsKey(r'due'), 'Required key "CheckinNext[due]" is missing from JSON.');
        assert(json[r'due'] != null, 'Required key "CheckinNext[due]" has a null value in JSON.');
        assert(json.containsKey(r'set'), 'Required key "CheckinNext[set]" is missing from JSON.');
        assert(json[r'set'] != null, 'Required key "CheckinNext[set]" has a null value in JSON.');
        return true;
      }());

      return CheckinNext(
        kind: CheckinNextKindEnum.fromJson(json[r'kind'])!,
        due: mapValueOfType<bool>(json, r'due')!,
        lastSubmittedAt: mapDateTime(json, r'lastSubmittedAt', r''),
        set_: QuestionSet.fromJson(json[r'set'])!,
      );
    }
    return null;
  }

  static List<CheckinNext> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CheckinNext>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CheckinNext.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CheckinNext> mapFromJson(dynamic json) {
    final map = <String, CheckinNext>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CheckinNext.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CheckinNext-objects as value to a dart map
  static Map<String, List<CheckinNext>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CheckinNext>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CheckinNext.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'kind',
    'due',
    'set',
  };
}


enum CheckinNextKindEnum {
  daily._(r'daily'),
  weekly._(r'weekly'),
  ;

  /// Instantiate a new enum with the provided value.
  const CheckinNextKindEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [CheckinNextKindEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static CheckinNextKindEnum? fromJson(dynamic value) => CheckinNextKindEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [CheckinNextKindEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<CheckinNextKindEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CheckinNextKindEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CheckinNextKindEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CheckinNextKindEnum] to String,
/// and [decode] dynamic data back to [CheckinNextKindEnum].
class CheckinNextKindEnumTypeTransformer {
  factory CheckinNextKindEnumTypeTransformer() => _instance ??= const CheckinNextKindEnumTypeTransformer._();

  const CheckinNextKindEnumTypeTransformer._();

  String encode(CheckinNextKindEnum data) => data._value;

  /// Returns the instance of [CheckinNextKindEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CheckinNextKindEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is CheckinNextKindEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'daily': return CheckinNextKindEnum.daily;
        case r'weekly': return CheckinNextKindEnum.weekly;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static CheckinNextKindEnumTypeTransformer? _instance;
}


