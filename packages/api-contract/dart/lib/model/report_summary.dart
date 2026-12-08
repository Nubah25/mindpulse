//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReportSummary {
  /// Returns a new [ReportSummary] instance.
  ReportSummary({
    required this.period,
    required this.from,
    required this.to,
    required this.name,
    required this.checkins,
    required this.routine,
    this.mood,
    this.sleepHours,
    required this.dayLabels,
    required this.journal,
    required this.games,
    this.medicine,
    required this.monthlyCheck,
  });

  ReportSummaryPeriodEnum period;

  DateTime from;

  DateTime to;

  String name;

  ReportSummaryCheckins checkins;

  ReportSummaryRoutine routine;

  String? mood;

  num? sleepHours;

  ReportSummaryDayLabels dayLabels;

  ReportSummaryJournal journal;

  ReportSummaryGames games;

  ReportSummaryMedicine? medicine;

  ReportSummaryMonthlyCheck monthlyCheck;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ReportSummary &&
    other.period == period &&
    other.from == from &&
    other.to == to &&
    other.name == name &&
    other.checkins == checkins &&
    other.routine == routine &&
    other.mood == mood &&
    other.sleepHours == sleepHours &&
    other.dayLabels == dayLabels &&
    other.journal == journal &&
    other.games == games &&
    other.medicine == medicine &&
    other.monthlyCheck == monthlyCheck;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (period.hashCode) +
    (from.hashCode) +
    (to.hashCode) +
    (name.hashCode) +
    (checkins.hashCode) +
    (routine.hashCode) +
    (mood == null ? 0 : mood!.hashCode) +
    (sleepHours == null ? 0 : sleepHours!.hashCode) +
    (dayLabels.hashCode) +
    (journal.hashCode) +
    (games.hashCode) +
    (medicine == null ? 0 : medicine!.hashCode) +
    (monthlyCheck.hashCode);

  @override
  String toString() => 'ReportSummary[period=$period, from=$from, to=$to, name=$name, checkins=$checkins, routine=$routine, mood=$mood, sleepHours=$sleepHours, dayLabels=$dayLabels, journal=$journal, games=$games, medicine=$medicine, monthlyCheck=$monthlyCheck]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'period'] = this.period;
      json[r'from'] = _dateFormatter.format(this.from);
      json[r'to'] = _dateFormatter.format(this.to);
      json[r'name'] = this.name;
      json[r'checkins'] = this.checkins;
      json[r'routine'] = this.routine;
    if (this.mood != null) {
      json[r'mood'] = this.mood;
    } else {
      json[r'mood'] = null;
    }
    if (this.sleepHours != null) {
      json[r'sleepHours'] = this.sleepHours;
    } else {
      json[r'sleepHours'] = null;
    }
      json[r'dayLabels'] = this.dayLabels;
      json[r'journal'] = this.journal;
      json[r'games'] = this.games;
    if (this.medicine != null) {
      json[r'medicine'] = this.medicine;
    } else {
      json[r'medicine'] = null;
    }
      json[r'monthlyCheck'] = this.monthlyCheck;
    return json;
  }

  /// Returns a new [ReportSummary] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReportSummary? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'period'), 'Required key "ReportSummary[period]" is missing from JSON.');
        assert(json[r'period'] != null, 'Required key "ReportSummary[period]" has a null value in JSON.');
        assert(json.containsKey(r'from'), 'Required key "ReportSummary[from]" is missing from JSON.');
        assert(json[r'from'] != null, 'Required key "ReportSummary[from]" has a null value in JSON.');
        assert(json.containsKey(r'to'), 'Required key "ReportSummary[to]" is missing from JSON.');
        assert(json[r'to'] != null, 'Required key "ReportSummary[to]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "ReportSummary[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "ReportSummary[name]" has a null value in JSON.');
        assert(json.containsKey(r'checkins'), 'Required key "ReportSummary[checkins]" is missing from JSON.');
        assert(json[r'checkins'] != null, 'Required key "ReportSummary[checkins]" has a null value in JSON.');
        assert(json.containsKey(r'routine'), 'Required key "ReportSummary[routine]" is missing from JSON.');
        assert(json[r'routine'] != null, 'Required key "ReportSummary[routine]" has a null value in JSON.');
        assert(json.containsKey(r'dayLabels'), 'Required key "ReportSummary[dayLabels]" is missing from JSON.');
        assert(json[r'dayLabels'] != null, 'Required key "ReportSummary[dayLabels]" has a null value in JSON.');
        assert(json.containsKey(r'journal'), 'Required key "ReportSummary[journal]" is missing from JSON.');
        assert(json[r'journal'] != null, 'Required key "ReportSummary[journal]" has a null value in JSON.');
        assert(json.containsKey(r'games'), 'Required key "ReportSummary[games]" is missing from JSON.');
        assert(json[r'games'] != null, 'Required key "ReportSummary[games]" has a null value in JSON.');
        assert(json.containsKey(r'monthlyCheck'), 'Required key "ReportSummary[monthlyCheck]" is missing from JSON.');
        assert(json[r'monthlyCheck'] != null, 'Required key "ReportSummary[monthlyCheck]" has a null value in JSON.');
        return true;
      }());

      return ReportSummary(
        period: ReportSummaryPeriodEnum.fromJson(json[r'period'])!,
        from: mapDateTime(json, r'from', r'')!,
        to: mapDateTime(json, r'to', r'')!,
        name: mapValueOfType<String>(json, r'name')!,
        checkins: ReportSummaryCheckins.fromJson(json[r'checkins'])!,
        routine: ReportSummaryRoutine.fromJson(json[r'routine'])!,
        mood: mapValueOfType<String>(json, r'mood'),
        sleepHours: json[r'sleepHours'] == null
            ? null
            : num.parse('${json[r'sleepHours']}'),
        dayLabels: ReportSummaryDayLabels.fromJson(json[r'dayLabels'])!,
        journal: ReportSummaryJournal.fromJson(json[r'journal'])!,
        games: ReportSummaryGames.fromJson(json[r'games'])!,
        medicine: ReportSummaryMedicine.fromJson(json[r'medicine']),
        monthlyCheck: ReportSummaryMonthlyCheck.fromJson(json[r'monthlyCheck'])!,
      );
    }
    return null;
  }

  static List<ReportSummary> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReportSummary>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReportSummary.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReportSummary> mapFromJson(dynamic json) {
    final map = <String, ReportSummary>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReportSummary.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReportSummary-objects as value to a dart map
  static Map<String, List<ReportSummary>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<ReportSummary>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReportSummary.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'period',
    'from',
    'to',
    'name',
    'checkins',
    'routine',
    'dayLabels',
    'journal',
    'games',
    'monthlyCheck',
  };
}


enum ReportSummaryPeriodEnum {
  week._(r'week'),
  month._(r'month'),
  ;

  /// Instantiate a new enum with the provided value.
  const ReportSummaryPeriodEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [ReportSummaryPeriodEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static ReportSummaryPeriodEnum? fromJson(dynamic value) => ReportSummaryPeriodEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [ReportSummaryPeriodEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<ReportSummaryPeriodEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <ReportSummaryPeriodEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReportSummaryPeriodEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [ReportSummaryPeriodEnum] to String,
/// and [decode] dynamic data back to [ReportSummaryPeriodEnum].
class ReportSummaryPeriodEnumTypeTransformer {
  factory ReportSummaryPeriodEnumTypeTransformer() => _instance ??= const ReportSummaryPeriodEnumTypeTransformer._();

  const ReportSummaryPeriodEnumTypeTransformer._();

  String encode(ReportSummaryPeriodEnum data) => data._value;

  /// Returns the instance of [ReportSummaryPeriodEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  ReportSummaryPeriodEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is ReportSummaryPeriodEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'week': return ReportSummaryPeriodEnum.week;
        case r'month': return ReportSummaryPeriodEnum.month;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static ReportSummaryPeriodEnumTypeTransformer? _instance;
}


