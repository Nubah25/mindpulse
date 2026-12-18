//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GameHistoryItem {
  /// Returns a new [GameHistoryItem] instance.
  GameHistoryItem({
    this.id,
    this.startedAt,
    this.endedAt,
    this.completed,
    this.localHour,
    this.metrics = const {},
    this.freeText,
    this.source_,
    this.mode,
    this.modeLabel,
    this.feelingAfter,
    required this.gameId,
    required this.title,
    this.titleBn,
    required this.retired,
  });

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? id;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  DateTime? startedAt;

  String? endedAt;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? completed;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  int? localHour;

  Map<String, Object> metrics;

  String? freeText;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? source_;

  String? mode;

  /// The mode's readable name, including modes that are no longer offered (e.g. \"Daily Word (no longer offered)\").
  String? modeLabel;

  int? feelingAfter;

  String gameId;

  String title;

  String? titleBn;

  /// The game has been retired; the session stays in the person's history.
  bool retired;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GameHistoryItem &&
    other.id == id &&
    other.startedAt == startedAt &&
    other.endedAt == endedAt &&
    other.completed == completed &&
    other.localHour == localHour &&
    _deepEquality.equals(other.metrics, metrics) &&
    other.freeText == freeText &&
    other.source_ == source_ &&
    other.mode == mode &&
    other.modeLabel == modeLabel &&
    other.feelingAfter == feelingAfter &&
    other.gameId == gameId &&
    other.title == title &&
    other.titleBn == titleBn &&
    other.retired == retired;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id == null ? 0 : id!.hashCode) +
    (startedAt == null ? 0 : startedAt!.hashCode) +
    (endedAt == null ? 0 : endedAt!.hashCode) +
    (completed == null ? 0 : completed!.hashCode) +
    (localHour == null ? 0 : localHour!.hashCode) +
    (metrics.hashCode) +
    (freeText == null ? 0 : freeText!.hashCode) +
    (source_ == null ? 0 : source_!.hashCode) +
    (mode == null ? 0 : mode!.hashCode) +
    (modeLabel == null ? 0 : modeLabel!.hashCode) +
    (feelingAfter == null ? 0 : feelingAfter!.hashCode) +
    (gameId.hashCode) +
    (title.hashCode) +
    (titleBn == null ? 0 : titleBn!.hashCode) +
    (retired.hashCode);

  @override
  String toString() => 'GameHistoryItem[id=$id, startedAt=$startedAt, endedAt=$endedAt, completed=$completed, localHour=$localHour, metrics=$metrics, freeText=$freeText, source_=$source_, mode=$mode, modeLabel=$modeLabel, feelingAfter=$feelingAfter, gameId=$gameId, title=$title, titleBn=$titleBn, retired=$retired]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.id != null) {
      json[r'id'] = this.id;
    } else {
      json[r'id'] = null;
    }
    if (this.startedAt != null) {
      json[r'startedAt'] = this.startedAt!.toUtc().toIso8601String();
    } else {
      json[r'startedAt'] = null;
    }
    if (this.endedAt != null) {
      json[r'endedAt'] = this.endedAt;
    } else {
      json[r'endedAt'] = null;
    }
    if (this.completed != null) {
      json[r'completed'] = this.completed;
    } else {
      json[r'completed'] = null;
    }
    if (this.localHour != null) {
      json[r'localHour'] = this.localHour;
    } else {
      json[r'localHour'] = null;
    }
      json[r'metrics'] = this.metrics;
    if (this.freeText != null) {
      json[r'freeText'] = this.freeText;
    } else {
      json[r'freeText'] = null;
    }
    if (this.source_ != null) {
      json[r'source'] = this.source_;
    } else {
      json[r'source'] = null;
    }
    if (this.mode != null) {
      json[r'mode'] = this.mode;
    } else {
      json[r'mode'] = null;
    }
    if (this.modeLabel != null) {
      json[r'modeLabel'] = this.modeLabel;
    } else {
      json[r'modeLabel'] = null;
    }
    if (this.feelingAfter != null) {
      json[r'feelingAfter'] = this.feelingAfter;
    } else {
      json[r'feelingAfter'] = null;
    }
      json[r'gameId'] = this.gameId;
      json[r'title'] = this.title;
    if (this.titleBn != null) {
      json[r'titleBn'] = this.titleBn;
    } else {
      json[r'titleBn'] = null;
    }
      json[r'retired'] = this.retired;
    return json;
  }

  /// Returns a new [GameHistoryItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GameHistoryItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'gameId'), 'Required key "GameHistoryItem[gameId]" is missing from JSON.');
        assert(json[r'gameId'] != null, 'Required key "GameHistoryItem[gameId]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "GameHistoryItem[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "GameHistoryItem[title]" has a null value in JSON.');
        assert(json.containsKey(r'retired'), 'Required key "GameHistoryItem[retired]" is missing from JSON.');
        assert(json[r'retired'] != null, 'Required key "GameHistoryItem[retired]" has a null value in JSON.');
        return true;
      }());

      return GameHistoryItem(
        id: mapValueOfType<String>(json, r'id'),
        startedAt: mapDateTime(json, r'startedAt', r''),
        endedAt: mapValueOfType<String>(json, r'endedAt'),
        completed: mapValueOfType<bool>(json, r'completed'),
        localHour: mapValueOfType<int>(json, r'localHour'),
        metrics: mapCastOfType<String, Object>(json, r'metrics') ?? const {},
        freeText: mapValueOfType<String>(json, r'freeText'),
        source_: mapValueOfType<String>(json, r'source'),
        mode: mapValueOfType<String>(json, r'mode'),
        modeLabel: mapValueOfType<String>(json, r'modeLabel'),
        feelingAfter: mapValueOfType<int>(json, r'feelingAfter'),
        gameId: mapValueOfType<String>(json, r'gameId')!,
        title: mapValueOfType<String>(json, r'title')!,
        titleBn: mapValueOfType<String>(json, r'titleBn'),
        retired: mapValueOfType<bool>(json, r'retired')!,
      );
    }
    return null;
  }

  static List<GameHistoryItem> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GameHistoryItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GameHistoryItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GameHistoryItem> mapFromJson(dynamic json) {
    final map = <String, GameHistoryItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GameHistoryItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GameHistoryItem-objects as value to a dart map
  static Map<String, List<GameHistoryItem>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<GameHistoryItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GameHistoryItem.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'gameId',
    'title',
    'retired',
  };
}

