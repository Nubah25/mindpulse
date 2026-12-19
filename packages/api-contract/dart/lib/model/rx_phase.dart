//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RxPhase {
  /// Returns a new [RxPhase] instance.
  RxPhase({
    this.slots,
    this.slotTimes,
    this.times = const [],
    this.meal,
    this.repeat,
    this.weekday,
    this.duration,
    this.asNeeded,
  });

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  RxSlots? slots;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  RxSlotTimes? slotTimes;

  List<String> times;

  RxPhaseMealEnum? meal;

  RxPhaseRepeatEnum? repeat;

  /// 0 = Sunday ... 6 = Saturday; weekly only.
  ///
  /// Minimum value: 0
  /// Maximum value: 6
  int? weekday;

  /// Null = continue (only the last phase).
  RxDuration? duration;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? asNeeded;

  @override
  bool operator ==(Object other) => identical(this, other) || other is RxPhase &&
    other.slots == slots &&
    other.slotTimes == slotTimes &&
    _deepEquality.equals(other.times, times) &&
    other.meal == meal &&
    other.repeat == repeat &&
    other.weekday == weekday &&
    other.duration == duration &&
    other.asNeeded == asNeeded;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (slots == null ? 0 : slots!.hashCode) +
    (slotTimes == null ? 0 : slotTimes!.hashCode) +
    (times.hashCode) +
    (meal == null ? 0 : meal!.hashCode) +
    (repeat == null ? 0 : repeat!.hashCode) +
    (weekday == null ? 0 : weekday!.hashCode) +
    (duration == null ? 0 : duration!.hashCode) +
    (asNeeded == null ? 0 : asNeeded!.hashCode);

  @override
  String toString() => 'RxPhase[slots=$slots, slotTimes=$slotTimes, times=$times, meal=$meal, repeat=$repeat, weekday=$weekday, duration=$duration, asNeeded=$asNeeded]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.slots != null) {
      json[r'slots'] = this.slots;
    } else {
      json[r'slots'] = null;
    }
    if (this.slotTimes != null) {
      json[r'slotTimes'] = this.slotTimes;
    } else {
      json[r'slotTimes'] = null;
    }
      json[r'times'] = this.times;
    if (this.meal != null) {
      json[r'meal'] = this.meal;
    } else {
      json[r'meal'] = null;
    }
    if (this.repeat != null) {
      json[r'repeat'] = this.repeat;
    } else {
      json[r'repeat'] = null;
    }
    if (this.weekday != null) {
      json[r'weekday'] = this.weekday;
    } else {
      json[r'weekday'] = null;
    }
    if (this.duration != null) {
      json[r'duration'] = this.duration;
    } else {
      json[r'duration'] = null;
    }
    if (this.asNeeded != null) {
      json[r'asNeeded'] = this.asNeeded;
    } else {
      json[r'asNeeded'] = null;
    }
    return json;
  }

  /// Returns a new [RxPhase] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RxPhase? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return RxPhase(
        slots: RxSlots.fromJson(json[r'slots']),
        slotTimes: RxSlotTimes.fromJson(json[r'slotTimes']),
        times: json[r'times'] is Iterable
            ? (json[r'times'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        meal: RxPhaseMealEnum.fromJson(json[r'meal']),
        repeat: RxPhaseRepeatEnum.fromJson(json[r'repeat']),
        weekday: mapValueOfType<int>(json, r'weekday'),
        duration: RxDuration.fromJson(json[r'duration']),
        asNeeded: mapValueOfType<bool>(json, r'asNeeded'),
      );
    }
    return null;
  }

  static List<RxPhase> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RxPhase>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RxPhase.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RxPhase> mapFromJson(dynamic json) {
    final map = <String, RxPhase>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RxPhase.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RxPhase-objects as value to a dart map
  static Map<String, List<RxPhase>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<RxPhase>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RxPhase.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}


enum RxPhaseMealEnum {
  before._(r'before'),
  after._(r'after'),
  with_._(r'with'),
  empty._(r'empty'),
  none._(r'none'),
  ;

  /// Instantiate a new enum with the provided value.
  const RxPhaseMealEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [RxPhaseMealEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static RxPhaseMealEnum? fromJson(dynamic value) => RxPhaseMealEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [RxPhaseMealEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<RxPhaseMealEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RxPhaseMealEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RxPhaseMealEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [RxPhaseMealEnum] to String,
/// and [decode] dynamic data back to [RxPhaseMealEnum].
class RxPhaseMealEnumTypeTransformer {
  factory RxPhaseMealEnumTypeTransformer() => _instance ??= const RxPhaseMealEnumTypeTransformer._();

  const RxPhaseMealEnumTypeTransformer._();

  String encode(RxPhaseMealEnum data) => data._value;

  /// Returns the instance of [RxPhaseMealEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  RxPhaseMealEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is RxPhaseMealEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'before': return RxPhaseMealEnum.before;
        case r'after': return RxPhaseMealEnum.after;
        case r'with': return RxPhaseMealEnum.with_;
        case r'empty': return RxPhaseMealEnum.empty;
        case r'none': return RxPhaseMealEnum.none;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static RxPhaseMealEnumTypeTransformer? _instance;
}



enum RxPhaseRepeatEnum {
  daily._(r'daily'),
  alternate._(r'alternate'),
  weekly._(r'weekly'),
  ;

  /// Instantiate a new enum with the provided value.
  const RxPhaseRepeatEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [RxPhaseRepeatEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static RxPhaseRepeatEnum? fromJson(dynamic value) => RxPhaseRepeatEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [RxPhaseRepeatEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<RxPhaseRepeatEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RxPhaseRepeatEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RxPhaseRepeatEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [RxPhaseRepeatEnum] to String,
/// and [decode] dynamic data back to [RxPhaseRepeatEnum].
class RxPhaseRepeatEnumTypeTransformer {
  factory RxPhaseRepeatEnumTypeTransformer() => _instance ??= const RxPhaseRepeatEnumTypeTransformer._();

  const RxPhaseRepeatEnumTypeTransformer._();

  String encode(RxPhaseRepeatEnum data) => data._value;

  /// Returns the instance of [RxPhaseRepeatEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  RxPhaseRepeatEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is RxPhaseRepeatEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'daily': return RxPhaseRepeatEnum.daily;
        case r'alternate': return RxPhaseRepeatEnum.alternate;
        case r'weekly': return RxPhaseRepeatEnum.weekly;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static RxPhaseRepeatEnumTypeTransformer? _instance;
}


