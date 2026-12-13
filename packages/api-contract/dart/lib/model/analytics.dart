//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Analytics {
  /// Returns a new [Analytics] instance.
  Analytics({
    required this.period,
    required this.minGroupSize,
    required this.patients,
    required this.activeUsers,
    required this.weeklyCompletion,
    this.weeklyBands,
    required this.riskBands,
    this.games = const [],
    required this.chatbot,
    this.music,
    this.weeks = const [],
  });

  AnalyticsPeriod period;

  int minGroupSize;

  /// Null when fewer than 10 people are behind the number.
  int? patients;

  /// Null when fewer than 10 people are behind the number.
  int? activeUsers;

  /// Share (0–1) of due Weekly Progress weeks that were answered
  num? weeklyCompletion;

  /// Each person's latest Weekly Progress band in the period (patterns, not a diagnosis)
  RiskBandCounts? weeklyBands;

  RiskBandCounts? riskBands;

  List<GameUsage> games;

  ChatbotVolume? chatbot;

  MusicUsage? music;

  List<AnalyticsWeek> weeks;

  @override
  bool operator ==(Object other) => identical(this, other) || other is Analytics &&
    other.period == period &&
    other.minGroupSize == minGroupSize &&
    other.patients == patients &&
    other.activeUsers == activeUsers &&
    other.weeklyCompletion == weeklyCompletion &&
    other.weeklyBands == weeklyBands &&
    other.riskBands == riskBands &&
    _deepEquality.equals(other.games, games) &&
    other.chatbot == chatbot &&
    other.music == music &&
    _deepEquality.equals(other.weeks, weeks);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (period.hashCode) +
    (minGroupSize.hashCode) +
    (patients == null ? 0 : patients!.hashCode) +
    (activeUsers == null ? 0 : activeUsers!.hashCode) +
    (weeklyCompletion == null ? 0 : weeklyCompletion!.hashCode) +
    (weeklyBands == null ? 0 : weeklyBands!.hashCode) +
    (riskBands == null ? 0 : riskBands!.hashCode) +
    (games.hashCode) +
    (chatbot == null ? 0 : chatbot!.hashCode) +
    (music == null ? 0 : music!.hashCode) +
    (weeks.hashCode);

  @override
  String toString() => 'Analytics[period=$period, minGroupSize=$minGroupSize, patients=$patients, activeUsers=$activeUsers, weeklyCompletion=$weeklyCompletion, weeklyBands=$weeklyBands, riskBands=$riskBands, games=$games, chatbot=$chatbot, music=$music, weeks=$weeks]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'period'] = this.period;
      json[r'minGroupSize'] = this.minGroupSize;
    if (this.patients != null) {
      json[r'patients'] = this.patients;
    } else {
      json[r'patients'] = null;
    }
    if (this.activeUsers != null) {
      json[r'activeUsers'] = this.activeUsers;
    } else {
      json[r'activeUsers'] = null;
    }
    if (this.weeklyCompletion != null) {
      json[r'weeklyCompletion'] = this.weeklyCompletion;
    } else {
      json[r'weeklyCompletion'] = null;
    }
    if (this.weeklyBands != null) {
      json[r'weeklyBands'] = this.weeklyBands;
    } else {
      json[r'weeklyBands'] = null;
    }
    if (this.riskBands != null) {
      json[r'riskBands'] = this.riskBands;
    } else {
      json[r'riskBands'] = null;
    }
      json[r'games'] = this.games;
    if (this.chatbot != null) {
      json[r'chatbot'] = this.chatbot;
    } else {
      json[r'chatbot'] = null;
    }
    if (this.music != null) {
      json[r'music'] = this.music;
    } else {
      json[r'music'] = null;
    }
      json[r'weeks'] = this.weeks;
    return json;
  }

  /// Returns a new [Analytics] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Analytics? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'period'), 'Required key "Analytics[period]" is missing from JSON.');
        assert(json[r'period'] != null, 'Required key "Analytics[period]" has a null value in JSON.');
        assert(json.containsKey(r'minGroupSize'), 'Required key "Analytics[minGroupSize]" is missing from JSON.');
        assert(json[r'minGroupSize'] != null, 'Required key "Analytics[minGroupSize]" has a null value in JSON.');
        assert(json.containsKey(r'patients'), 'Required key "Analytics[patients]" is missing from JSON.');
        assert(json.containsKey(r'activeUsers'), 'Required key "Analytics[activeUsers]" is missing from JSON.');
        assert(json.containsKey(r'weeklyCompletion'), 'Required key "Analytics[weeklyCompletion]" is missing from JSON.');
        assert(json.containsKey(r'riskBands'), 'Required key "Analytics[riskBands]" is missing from JSON.');
        assert(json.containsKey(r'games'), 'Required key "Analytics[games]" is missing from JSON.');
        assert(json[r'games'] != null, 'Required key "Analytics[games]" has a null value in JSON.');
        assert(json.containsKey(r'chatbot'), 'Required key "Analytics[chatbot]" is missing from JSON.');
        assert(json.containsKey(r'weeks'), 'Required key "Analytics[weeks]" is missing from JSON.');
        assert(json[r'weeks'] != null, 'Required key "Analytics[weeks]" has a null value in JSON.');
        return true;
      }());

      return Analytics(
        period: AnalyticsPeriod.fromJson(json[r'period'])!,
        minGroupSize: mapValueOfType<int>(json, r'minGroupSize')!,
        patients: mapValueOfType<int>(json, r'patients'),
        activeUsers: mapValueOfType<int>(json, r'activeUsers'),
        weeklyCompletion: json[r'weeklyCompletion'] == null
            ? null
            : num.parse('${json[r'weeklyCompletion']}'),
        weeklyBands: RiskBandCounts.fromJson(json[r'weeklyBands']),
        riskBands: RiskBandCounts.fromJson(json[r'riskBands']),
        games: GameUsage.listFromJson(json[r'games']),
        chatbot: ChatbotVolume.fromJson(json[r'chatbot']),
        music: MusicUsage.fromJson(json[r'music']),
        weeks: AnalyticsWeek.listFromJson(json[r'weeks']),
      );
    }
    return null;
  }

  static List<Analytics> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <Analytics>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Analytics.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Analytics> mapFromJson(dynamic json) {
    final map = <String, Analytics>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Analytics.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Analytics-objects as value to a dart map
  static Map<String, List<Analytics>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<Analytics>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Analytics.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'period',
    'minGroupSize',
    'patients',
    'activeUsers',
    'weeklyCompletion',
    'riskBands',
    'games',
    'chatbot',
    'weeks',
  };
}

