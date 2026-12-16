//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MoodCanvasArtwork {
  /// Returns a new [MoodCanvasArtwork] instance.
  MoodCanvasArtwork({
    required this.id,
    required this.mode,
    required this.title,
    this.designId,
    this.category,
    this.difficulty,
    required this.completed,
    required this.progress,
    this.thumb,
    required this.sizeBytes,
    required this.createdAt,
    required this.updatedAt,
    required this.png,
    this.state = const {},
  });

  String id;

  MoodCanvasArtworkModeEnum mode;

  String title;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? designId;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? category;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? difficulty;

  bool completed;

  num progress;

  /// A small PNG, base64.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? thumb;

  int sizeBytes;

  DateTime createdAt;

  DateTime updatedAt;

  /// The picture, PNG as base64.
  String png;

  /// The steps to keep editing it.
  Map<String, Object> state;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MoodCanvasArtwork &&
    other.id == id &&
    other.mode == mode &&
    other.title == title &&
    other.designId == designId &&
    other.category == category &&
    other.difficulty == difficulty &&
    other.completed == completed &&
    other.progress == progress &&
    other.thumb == thumb &&
    other.sizeBytes == sizeBytes &&
    other.createdAt == createdAt &&
    other.updatedAt == updatedAt &&
    other.png == png &&
    _deepEquality.equals(other.state, state);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (mode.hashCode) +
    (title.hashCode) +
    (designId == null ? 0 : designId!.hashCode) +
    (category == null ? 0 : category!.hashCode) +
    (difficulty == null ? 0 : difficulty!.hashCode) +
    (completed.hashCode) +
    (progress.hashCode) +
    (thumb == null ? 0 : thumb!.hashCode) +
    (sizeBytes.hashCode) +
    (createdAt.hashCode) +
    (updatedAt.hashCode) +
    (png.hashCode) +
    (state.hashCode);

  @override
  String toString() => 'MoodCanvasArtwork[id=$id, mode=$mode, title=$title, designId=$designId, category=$category, difficulty=$difficulty, completed=$completed, progress=$progress, thumb=$thumb, sizeBytes=$sizeBytes, createdAt=$createdAt, updatedAt=$updatedAt, png=$png, state=$state]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'mode'] = this.mode;
      json[r'title'] = this.title;
    if (this.designId != null) {
      json[r'designId'] = this.designId;
    } else {
      json[r'designId'] = null;
    }
    if (this.category != null) {
      json[r'category'] = this.category;
    } else {
      json[r'category'] = null;
    }
    if (this.difficulty != null) {
      json[r'difficulty'] = this.difficulty;
    } else {
      json[r'difficulty'] = null;
    }
      json[r'completed'] = this.completed;
      json[r'progress'] = this.progress;
    if (this.thumb != null) {
      json[r'thumb'] = this.thumb;
    } else {
      json[r'thumb'] = null;
    }
      json[r'sizeBytes'] = this.sizeBytes;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
      json[r'updatedAt'] = this.updatedAt.toUtc().toIso8601String();
      json[r'png'] = this.png;
      json[r'state'] = this.state;
    return json;
  }

  /// Returns a new [MoodCanvasArtwork] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MoodCanvasArtwork? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "MoodCanvasArtwork[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "MoodCanvasArtwork[id]" has a null value in JSON.');
        assert(json.containsKey(r'mode'), 'Required key "MoodCanvasArtwork[mode]" is missing from JSON.');
        assert(json[r'mode'] != null, 'Required key "MoodCanvasArtwork[mode]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "MoodCanvasArtwork[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "MoodCanvasArtwork[title]" has a null value in JSON.');
        assert(json.containsKey(r'completed'), 'Required key "MoodCanvasArtwork[completed]" is missing from JSON.');
        assert(json[r'completed'] != null, 'Required key "MoodCanvasArtwork[completed]" has a null value in JSON.');
        assert(json.containsKey(r'progress'), 'Required key "MoodCanvasArtwork[progress]" is missing from JSON.');
        assert(json[r'progress'] != null, 'Required key "MoodCanvasArtwork[progress]" has a null value in JSON.');
        assert(json.containsKey(r'sizeBytes'), 'Required key "MoodCanvasArtwork[sizeBytes]" is missing from JSON.');
        assert(json[r'sizeBytes'] != null, 'Required key "MoodCanvasArtwork[sizeBytes]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "MoodCanvasArtwork[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "MoodCanvasArtwork[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'updatedAt'), 'Required key "MoodCanvasArtwork[updatedAt]" is missing from JSON.');
        assert(json[r'updatedAt'] != null, 'Required key "MoodCanvasArtwork[updatedAt]" has a null value in JSON.');
        assert(json.containsKey(r'png'), 'Required key "MoodCanvasArtwork[png]" is missing from JSON.');
        assert(json[r'png'] != null, 'Required key "MoodCanvasArtwork[png]" has a null value in JSON.');
        assert(json.containsKey(r'state'), 'Required key "MoodCanvasArtwork[state]" is missing from JSON.');
        assert(json[r'state'] != null, 'Required key "MoodCanvasArtwork[state]" has a null value in JSON.');
        return true;
      }());

      return MoodCanvasArtwork(
        id: mapValueOfType<String>(json, r'id')!,
        mode: MoodCanvasArtworkModeEnum.fromJson(json[r'mode'])!,
        title: mapValueOfType<String>(json, r'title')!,
        designId: mapValueOfType<String>(json, r'designId'),
        category: mapValueOfType<String>(json, r'category'),
        difficulty: mapValueOfType<String>(json, r'difficulty'),
        completed: mapValueOfType<bool>(json, r'completed')!,
        progress: num.parse('${json[r'progress']}'),
        thumb: mapValueOfType<String>(json, r'thumb'),
        sizeBytes: mapValueOfType<int>(json, r'sizeBytes')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        updatedAt: mapDateTime(json, r'updatedAt', r'')!,
        png: mapValueOfType<String>(json, r'png')!,
        state: mapCastOfType<String, Object>(json, r'state')!,
      );
    }
    return null;
  }

  static List<MoodCanvasArtwork> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MoodCanvasArtwork>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MoodCanvasArtwork.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MoodCanvasArtwork> mapFromJson(dynamic json) {
    final map = <String, MoodCanvasArtwork>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MoodCanvasArtwork.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MoodCanvasArtwork-objects as value to a dart map
  static Map<String, List<MoodCanvasArtwork>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MoodCanvasArtwork>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MoodCanvasArtwork.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'mode',
    'title',
    'completed',
    'progress',
    'sizeBytes',
    'createdAt',
    'updatedAt',
    'png',
    'state',
  };
}


enum MoodCanvasArtworkModeEnum {
  free._(r'free'),
  coloring._(r'coloring'),
  ;

  /// Instantiate a new enum with the provided value.
  const MoodCanvasArtworkModeEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [MoodCanvasArtworkModeEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static MoodCanvasArtworkModeEnum? fromJson(dynamic value) => MoodCanvasArtworkModeEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [MoodCanvasArtworkModeEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<MoodCanvasArtworkModeEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MoodCanvasArtworkModeEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MoodCanvasArtworkModeEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [MoodCanvasArtworkModeEnum] to String,
/// and [decode] dynamic data back to [MoodCanvasArtworkModeEnum].
class MoodCanvasArtworkModeEnumTypeTransformer {
  factory MoodCanvasArtworkModeEnumTypeTransformer() => _instance ??= const MoodCanvasArtworkModeEnumTypeTransformer._();

  const MoodCanvasArtworkModeEnumTypeTransformer._();

  String encode(MoodCanvasArtworkModeEnum data) => data._value;

  /// Returns the instance of [MoodCanvasArtworkModeEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  MoodCanvasArtworkModeEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is MoodCanvasArtworkModeEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'free': return MoodCanvasArtworkModeEnum.free;
        case r'coloring': return MoodCanvasArtworkModeEnum.coloring;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static MoodCanvasArtworkModeEnumTypeTransformer? _instance;
}


