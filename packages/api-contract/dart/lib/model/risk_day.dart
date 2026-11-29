//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RiskDay {
  /// Returns a new [RiskDay] instance.
  RiskDay({
    required this.date,
    required this.score,
    required this.band,
    required this.label,
  });

  DateTime date;

  /// For drawing the trend only — never shown as a number.
  num score;

  RiskDayBandEnum band;

  String label;

  @override
  bool operator ==(Object other) => identical(this, other) || other is RiskDay &&
    other.date == date &&
    other.score == score &&
    other.band == band &&
    other.label == label;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (date.hashCode) +
    (score.hashCode) +
    (band.hashCode) +
    (label.hashCode);

  @override
  String toString() => 'RiskDay[date=$date, score=$score, band=$band, label=$label]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'date'] = _dateFormatter.format(this.date);
      json[r'score'] = this.score;
      json[r'band'] = this.band;
      json[r'label'] = this.label;
    return json;
  }

  /// Returns a new [RiskDay] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RiskDay? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'date'), 'Required key "RiskDay[date]" is missing from JSON.');
        assert(json[r'date'] != null, 'Required key "RiskDay[date]" has a null value in JSON.');
        assert(json.containsKey(r'score'), 'Required key "RiskDay[score]" is missing from JSON.');
        assert(json[r'score'] != null, 'Required key "RiskDay[score]" has a null value in JSON.');
        assert(json.containsKey(r'band'), 'Required key "RiskDay[band]" is missing from JSON.');
        assert(json[r'band'] != null, 'Required key "RiskDay[band]" has a null value in JSON.');
        assert(json.containsKey(r'label'), 'Required key "RiskDay[label]" is missing from JSON.');
        assert(json[r'label'] != null, 'Required key "RiskDay[label]" has a null value in JSON.');
        return true;
      }());

      return RiskDay(
        date: mapDateTime(json, r'date', r'')!,
        score: num.parse('${json[r'score']}'),
        band: RiskDayBandEnum.fromJson(json[r'band'])!,
        label: mapValueOfType<String>(json, r'label')!,
      );
    }
    return null;
  }

  static List<RiskDay> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RiskDay>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RiskDay.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RiskDay> mapFromJson(dynamic json) {
    final map = <String, RiskDay>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RiskDay.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RiskDay-objects as value to a dart map
  static Map<String, List<RiskDay>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<RiskDay>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RiskDay.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
    'score',
    'band',
    'label',
  };
}


enum RiskDayBandEnum {
  low._(r'low'),
  moderate._(r'moderate'),
  high._(r'high'),
  ;

  /// Instantiate a new enum with the provided value.
  const RiskDayBandEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [RiskDayBandEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static RiskDayBandEnum? fromJson(dynamic value) => RiskDayBandEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [RiskDayBandEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<RiskDayBandEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RiskDayBandEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RiskDayBandEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [RiskDayBandEnum] to String,
/// and [decode] dynamic data back to [RiskDayBandEnum].
class RiskDayBandEnumTypeTransformer {
  factory RiskDayBandEnumTypeTransformer() => _instance ??= const RiskDayBandEnumTypeTransformer._();

  const RiskDayBandEnumTypeTransformer._();

  String encode(RiskDayBandEnum data) => data._value;

  /// Returns the instance of [RiskDayBandEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  RiskDayBandEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is RiskDayBandEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'low': return RiskDayBandEnum.low;
        case r'moderate': return RiskDayBandEnum.moderate;
        case r'high': return RiskDayBandEnum.high;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static RiskDayBandEnumTypeTransformer? _instance;
}


