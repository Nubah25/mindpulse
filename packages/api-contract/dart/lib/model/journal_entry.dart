//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class JournalEntry {
  /// Returns a new [JournalEntry] instance.
  JournalEntry({
    required this.id,
    required this.type,
    required this.text,
    this.title,
    required this.mood,
    this.feeling,
    this.hasAudio,
    this.audioStatus,
    this.audioMime,
    this.durationMs,
    this.waveform = const [],
    this.recordedAt,
    this.clientEntryId,
    this.crisisFlag,
    required this.createdAt,
  });

  String id;

  JournalEntryTypeEnum type;

  /// The words of a text entry. Empty for voice notes, except older ones whose audio wasn't kept.
  String text;

  String? title;

  JournalEntryMoodEnum mood;

  /// The mood face picked for a voice note (1 lowest – 5).
  int? feeling;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? hasAudio;

  JournalEntryAudioStatusEnum? audioStatus;

  String? audioMime;

  int? durationMs;

  List<num>? waveform;

  DateTime? recordedAt;

  String? clientEntryId;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? crisisFlag;

  DateTime createdAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is JournalEntry &&
    other.id == id &&
    other.type == type &&
    other.text == text &&
    other.title == title &&
    other.mood == mood &&
    other.feeling == feeling &&
    other.hasAudio == hasAudio &&
    other.audioStatus == audioStatus &&
    other.audioMime == audioMime &&
    other.durationMs == durationMs &&
    _deepEquality.equals(other.waveform, waveform) &&
    other.recordedAt == recordedAt &&
    other.clientEntryId == clientEntryId &&
    other.crisisFlag == crisisFlag &&
    other.createdAt == createdAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (type.hashCode) +
    (text.hashCode) +
    (title == null ? 0 : title!.hashCode) +
    (mood.hashCode) +
    (feeling == null ? 0 : feeling!.hashCode) +
    (hasAudio == null ? 0 : hasAudio!.hashCode) +
    (audioStatus == null ? 0 : audioStatus!.hashCode) +
    (audioMime == null ? 0 : audioMime!.hashCode) +
    (durationMs == null ? 0 : durationMs!.hashCode) +
    (waveform == null ? 0 : waveform!.hashCode) +
    (recordedAt == null ? 0 : recordedAt!.hashCode) +
    (clientEntryId == null ? 0 : clientEntryId!.hashCode) +
    (crisisFlag == null ? 0 : crisisFlag!.hashCode) +
    (createdAt.hashCode);

  @override
  String toString() => 'JournalEntry[id=$id, type=$type, text=$text, title=$title, mood=$mood, feeling=$feeling, hasAudio=$hasAudio, audioStatus=$audioStatus, audioMime=$audioMime, durationMs=$durationMs, waveform=$waveform, recordedAt=$recordedAt, clientEntryId=$clientEntryId, crisisFlag=$crisisFlag, createdAt=$createdAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'type'] = this.type;
      json[r'text'] = this.text;
    if (this.title != null) {
      json[r'title'] = this.title;
    } else {
      json[r'title'] = null;
    }
      json[r'mood'] = this.mood;
    if (this.feeling != null) {
      json[r'feeling'] = this.feeling;
    } else {
      json[r'feeling'] = null;
    }
    if (this.hasAudio != null) {
      json[r'hasAudio'] = this.hasAudio;
    } else {
      json[r'hasAudio'] = null;
    }
    if (this.audioStatus != null) {
      json[r'audioStatus'] = this.audioStatus;
    } else {
      json[r'audioStatus'] = null;
    }
    if (this.audioMime != null) {
      json[r'audioMime'] = this.audioMime;
    } else {
      json[r'audioMime'] = null;
    }
    if (this.durationMs != null) {
      json[r'durationMs'] = this.durationMs;
    } else {
      json[r'durationMs'] = null;
    }
    if (this.waveform != null) {
      json[r'waveform'] = this.waveform;
    } else {
      json[r'waveform'] = null;
    }
    if (this.recordedAt != null) {
      json[r'recordedAt'] = this.recordedAt!.toUtc().toIso8601String();
    } else {
      json[r'recordedAt'] = null;
    }
    if (this.clientEntryId != null) {
      json[r'clientEntryId'] = this.clientEntryId;
    } else {
      json[r'clientEntryId'] = null;
    }
    if (this.crisisFlag != null) {
      json[r'crisisFlag'] = this.crisisFlag;
    } else {
      json[r'crisisFlag'] = null;
    }
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [JournalEntry] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static JournalEntry? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "JournalEntry[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "JournalEntry[id]" has a null value in JSON.');
        assert(json.containsKey(r'type'), 'Required key "JournalEntry[type]" is missing from JSON.');
        assert(json[r'type'] != null, 'Required key "JournalEntry[type]" has a null value in JSON.');
        assert(json.containsKey(r'text'), 'Required key "JournalEntry[text]" is missing from JSON.');
        assert(json[r'text'] != null, 'Required key "JournalEntry[text]" has a null value in JSON.');
        assert(json.containsKey(r'mood'), 'Required key "JournalEntry[mood]" is missing from JSON.');
        assert(json[r'mood'] != null, 'Required key "JournalEntry[mood]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "JournalEntry[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "JournalEntry[createdAt]" has a null value in JSON.');
        return true;
      }());

      return JournalEntry(
        id: mapValueOfType<String>(json, r'id')!,
        type: JournalEntryTypeEnum.fromJson(json[r'type'])!,
        text: mapValueOfType<String>(json, r'text')!,
        title: mapValueOfType<String>(json, r'title'),
        mood: JournalEntryMoodEnum.fromJson(json[r'mood'])!,
        feeling: mapValueOfType<int>(json, r'feeling'),
        hasAudio: mapValueOfType<bool>(json, r'hasAudio'),
        audioStatus: JournalEntryAudioStatusEnum.fromJson(json[r'audioStatus']),
        audioMime: mapValueOfType<String>(json, r'audioMime'),
        durationMs: mapValueOfType<int>(json, r'durationMs'),
        waveform: json[r'waveform'] is Iterable
            ? (json[r'waveform'] as Iterable).cast<num>().toList(growable: false)
            : const [],
        recordedAt: mapDateTime(json, r'recordedAt', r''),
        clientEntryId: mapValueOfType<String>(json, r'clientEntryId'),
        crisisFlag: mapValueOfType<bool>(json, r'crisisFlag'),
        createdAt: mapDateTime(json, r'createdAt', r'')!,
      );
    }
    return null;
  }

  static List<JournalEntry> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <JournalEntry>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = JournalEntry.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, JournalEntry> mapFromJson(dynamic json) {
    final map = <String, JournalEntry>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = JournalEntry.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of JournalEntry-objects as value to a dart map
  static Map<String, List<JournalEntry>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<JournalEntry>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = JournalEntry.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'type',
    'text',
    'mood',
    'createdAt',
  };
}


enum JournalEntryTypeEnum {
  text._(r'text'),
  voice._(r'voice'),
  ;

  /// Instantiate a new enum with the provided value.
  const JournalEntryTypeEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [JournalEntryTypeEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static JournalEntryTypeEnum? fromJson(dynamic value) => JournalEntryTypeEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [JournalEntryTypeEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<JournalEntryTypeEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <JournalEntryTypeEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = JournalEntryTypeEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [JournalEntryTypeEnum] to String,
/// and [decode] dynamic data back to [JournalEntryTypeEnum].
class JournalEntryTypeEnumTypeTransformer {
  factory JournalEntryTypeEnumTypeTransformer() => _instance ??= const JournalEntryTypeEnumTypeTransformer._();

  const JournalEntryTypeEnumTypeTransformer._();

  String encode(JournalEntryTypeEnum data) => data._value;

  /// Returns the instance of [JournalEntryTypeEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  JournalEntryTypeEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is JournalEntryTypeEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'text': return JournalEntryTypeEnum.text;
        case r'voice': return JournalEntryTypeEnum.voice;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static JournalEntryTypeEnumTypeTransformer? _instance;
}



enum JournalEntryMoodEnum {
  low._(r'low'),
  okay._(r'okay'),
  calm._(r'calm'),
  ;

  /// Instantiate a new enum with the provided value.
  const JournalEntryMoodEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [JournalEntryMoodEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static JournalEntryMoodEnum? fromJson(dynamic value) => JournalEntryMoodEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [JournalEntryMoodEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<JournalEntryMoodEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <JournalEntryMoodEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = JournalEntryMoodEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [JournalEntryMoodEnum] to String,
/// and [decode] dynamic data back to [JournalEntryMoodEnum].
class JournalEntryMoodEnumTypeTransformer {
  factory JournalEntryMoodEnumTypeTransformer() => _instance ??= const JournalEntryMoodEnumTypeTransformer._();

  const JournalEntryMoodEnumTypeTransformer._();

  String encode(JournalEntryMoodEnum data) => data._value;

  /// Returns the instance of [JournalEntryMoodEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  JournalEntryMoodEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is JournalEntryMoodEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'low': return JournalEntryMoodEnum.low;
        case r'okay': return JournalEntryMoodEnum.okay;
        case r'calm': return JournalEntryMoodEnum.calm;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static JournalEntryMoodEnumTypeTransformer? _instance;
}



enum JournalEntryAudioStatusEnum {
  ready._(r'ready'),
  missing._(r'missing'),
  deleted._(r'deleted'),
  ;

  /// Instantiate a new enum with the provided value.
  const JournalEntryAudioStatusEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [JournalEntryAudioStatusEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static JournalEntryAudioStatusEnum? fromJson(dynamic value) => JournalEntryAudioStatusEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [JournalEntryAudioStatusEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<JournalEntryAudioStatusEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <JournalEntryAudioStatusEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = JournalEntryAudioStatusEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [JournalEntryAudioStatusEnum] to String,
/// and [decode] dynamic data back to [JournalEntryAudioStatusEnum].
class JournalEntryAudioStatusEnumTypeTransformer {
  factory JournalEntryAudioStatusEnumTypeTransformer() => _instance ??= const JournalEntryAudioStatusEnumTypeTransformer._();

  const JournalEntryAudioStatusEnumTypeTransformer._();

  String encode(JournalEntryAudioStatusEnum data) => data._value;

  /// Returns the instance of [JournalEntryAudioStatusEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  JournalEntryAudioStatusEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is JournalEntryAudioStatusEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'ready': return JournalEntryAudioStatusEnum.ready;
        case r'missing': return JournalEntryAudioStatusEnum.missing;
        case r'deleted': return JournalEntryAudioStatusEnum.deleted;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static JournalEntryAudioStatusEnumTypeTransformer? _instance;
}


