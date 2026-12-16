//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MoodCanvasArtworkInput {
  /// Returns a new [MoodCanvasArtworkInput] instance.
  MoodCanvasArtworkInput({
    required this.mode,
    required this.title,
    this.designId,
    this.category,
    this.difficulty,
    this.completed,
    this.progress,
    required this.createdAt,
    required this.updatedAt,
    required this.png,
    this.thumb,
    this.state = const {},
  });

  MoodCanvasArtworkInputModeEnum mode;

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
  MoodCanvasCategory? category;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  MoodCanvasDifficulty? difficulty;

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
  num? progress;

  DateTime createdAt;

  DateTime updatedAt;

  /// PNG as base64, at most 5 MB.
  String png;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? thumb;

  Map<String, Object> state;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MoodCanvasArtworkInput &&
    other.mode == mode &&
    other.title == title &&
    other.designId == designId &&
    other.category == category &&
    other.difficulty == difficulty &&
    other.completed == completed &&
    other.progress == progress &&
    other.createdAt == createdAt &&
    other.updatedAt == updatedAt &&
    other.png == png &&
    other.thumb == thumb &&
    _deepEquality.equals(other.state, state);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (mode.hashCode) +
    (title.hashCode) +
    (designId == null ? 0 : designId!.hashCode) +
    (category == null ? 0 : category!.hashCode) +
    (difficulty == null ? 0 : difficulty!.hashCode) +
    (completed == null ? 0 : completed!.hashCode) +
    (progress == null ? 0 : progress!.hashCode) +
    (createdAt.hashCode) +
    (updatedAt.hashCode) +
    (png.hashCode) +
    (thumb == null ? 0 : thumb!.hashCode) +
    (state.hashCode);

  @override
  String toString() => 'MoodCanvasArtworkInput[mode=$mode, title=$title, designId=$designId, category=$category, difficulty=$difficulty, completed=$completed, progress=$progress, createdAt=$createdAt, updatedAt=$updatedAt, png=$png, thumb=$thumb, state=$state]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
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
    if (this.completed != null) {
      json[r'completed'] = this.completed;
    } else {
      json[r'completed'] = null;
    }
    if (this.progress != null) {
      json[r'progress'] = this.progress;
    } else {
      json[r'progress'] = null;
    }
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
      json[r'updatedAt'] = this.updatedAt.toUtc().toIso8601String();
      json[r'png'] = this.png;
    if (this.thumb != null) {
      json[r'thumb'] = this.thumb;
    } else {
      json[r'thumb'] = null;
    }
      json[r'state'] = this.state;
    return json;
  }

  /// Returns a new [MoodCanvasArtworkInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MoodCanvasArtworkInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'mode'), 'Required key "MoodCanvasArtworkInput[mode]" is missing from JSON.');
        assert(json[r'mode'] != null, 'Required key "MoodCanvasArtworkInput[mode]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "MoodCanvasArtworkInput[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "MoodCanvasArtworkInput[title]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "MoodCanvasArtworkInput[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "MoodCanvasArtworkInput[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'updatedAt'), 'Required key "MoodCanvasArtworkInput[updatedAt]" is missing from JSON.');
        assert(json[r'updatedAt'] != null, 'Required key "MoodCanvasArtworkInput[updatedAt]" has a null value in JSON.');
        assert(json.containsKey(r'png'), 'Required key "MoodCanvasArtworkInput[png]" is missing from JSON.');
        assert(json[r'png'] != null, 'Required key "MoodCanvasArtworkInput[png]" has a null value in JSON.');
        assert(json.containsKey(r'state'), 'Required key "MoodCanvasArtworkInput[state]" is missing from JSON.');
        assert(json[r'state'] != null, 'Required key "MoodCanvasArtworkInput[state]" has a null value in JSON.');
        return true;
      }());

      return MoodCanvasArtworkInput(
        mode: MoodCanvasArtworkInputModeEnum.fromJson(json[r'mode'])!,
        title: mapValueOfType<String>(json, r'title')!,
        designId: mapValueOfType<String>(json, r'designId'),
        category: MoodCanvasCategory.fromJson(json[r'category']),
        difficulty: MoodCanvasDifficulty.fromJson(json[r'difficulty']),
        completed: mapValueOfType<bool>(json, r'completed'),
        progress: json[r'progress'] == null
            ? null
            : num.parse('${json[r'progress']}'),
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        updatedAt: mapDateTime(json, r'updatedAt', r'')!,
        png: mapValueOfType<String>(json, r'png')!,
        thumb: mapValueOfType<String>(json, r'thumb'),
        state: mapCastOfType<String, Object>(json, r'state')!,
      );
    }
    return null;
  }

  static List<MoodCanvasArtworkInput> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MoodCanvasArtworkInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MoodCanvasArtworkInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MoodCanvasArtworkInput> mapFromJson(dynamic json) {
    final map = <String, MoodCanvasArtworkInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MoodCanvasArtworkInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MoodCanvasArtworkInput-objects as value to a dart map
  static Map<String, List<MoodCanvasArtworkInput>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MoodCanvasArtworkInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MoodCanvasArtworkInput.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'mode',
    'title',
    'createdAt',
    'updatedAt',
    'png',
    'state',
  };
}


enum MoodCanvasArtworkInputModeEnum {
  free._(r'free'),
  coloring._(r'coloring'),
  ;

  /// Instantiate a new enum with the provided value.
  const MoodCanvasArtworkInputModeEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [MoodCanvasArtworkInputModeEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static MoodCanvasArtworkInputModeEnum? fromJson(dynamic value) => MoodCanvasArtworkInputModeEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [MoodCanvasArtworkInputModeEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<MoodCanvasArtworkInputModeEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MoodCanvasArtworkInputModeEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MoodCanvasArtworkInputModeEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [MoodCanvasArtworkInputModeEnum] to String,
/// and [decode] dynamic data back to [MoodCanvasArtworkInputModeEnum].
class MoodCanvasArtworkInputModeEnumTypeTransformer {
  factory MoodCanvasArtworkInputModeEnumTypeTransformer() => _instance ??= const MoodCanvasArtworkInputModeEnumTypeTransformer._();

  const MoodCanvasArtworkInputModeEnumTypeTransformer._();

  String encode(MoodCanvasArtworkInputModeEnum data) => data._value;

  /// Returns the instance of [MoodCanvasArtworkInputModeEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  MoodCanvasArtworkInputModeEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is MoodCanvasArtworkInputModeEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'free': return MoodCanvasArtworkInputModeEnum.free;
        case r'coloring': return MoodCanvasArtworkInputModeEnum.coloring;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static MoodCanvasArtworkInputModeEnumTypeTransformer? _instance;
}


