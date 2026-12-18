//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SafeboxContent {
  /// Returns a new [SafeboxContent] instance.
  SafeboxContent({
    required this.id,
    required this.kind,
    required this.title,
    this.text,
    this.caption,
    this.durationSec,
    required this.hasFile,
    this.fileMime,
    this.fileSize,
    required this.createdAt,
    required this.updatedAt,
    required this.deleted,
  });

  String id;

  SafeboxContentKindEnum kind;

  String title;

  /// The note, or the playlist link.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? text;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? caption;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  int? durationSec;

  bool hasFile;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? fileMime;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  int? fileSize;

  DateTime createdAt;

  DateTime updatedAt;

  bool deleted;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SafeboxContent &&
    other.id == id &&
    other.kind == kind &&
    other.title == title &&
    other.text == text &&
    other.caption == caption &&
    other.durationSec == durationSec &&
    other.hasFile == hasFile &&
    other.fileMime == fileMime &&
    other.fileSize == fileSize &&
    other.createdAt == createdAt &&
    other.updatedAt == updatedAt &&
    other.deleted == deleted;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (kind.hashCode) +
    (title.hashCode) +
    (text == null ? 0 : text!.hashCode) +
    (caption == null ? 0 : caption!.hashCode) +
    (durationSec == null ? 0 : durationSec!.hashCode) +
    (hasFile.hashCode) +
    (fileMime == null ? 0 : fileMime!.hashCode) +
    (fileSize == null ? 0 : fileSize!.hashCode) +
    (createdAt.hashCode) +
    (updatedAt.hashCode) +
    (deleted.hashCode);

  @override
  String toString() => 'SafeboxContent[id=$id, kind=$kind, title=$title, text=$text, caption=$caption, durationSec=$durationSec, hasFile=$hasFile, fileMime=$fileMime, fileSize=$fileSize, createdAt=$createdAt, updatedAt=$updatedAt, deleted=$deleted]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'kind'] = this.kind;
      json[r'title'] = this.title;
    if (this.text != null) {
      json[r'text'] = this.text;
    } else {
      json[r'text'] = null;
    }
    if (this.caption != null) {
      json[r'caption'] = this.caption;
    } else {
      json[r'caption'] = null;
    }
    if (this.durationSec != null) {
      json[r'durationSec'] = this.durationSec;
    } else {
      json[r'durationSec'] = null;
    }
      json[r'hasFile'] = this.hasFile;
    if (this.fileMime != null) {
      json[r'fileMime'] = this.fileMime;
    } else {
      json[r'fileMime'] = null;
    }
    if (this.fileSize != null) {
      json[r'fileSize'] = this.fileSize;
    } else {
      json[r'fileSize'] = null;
    }
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
      json[r'updatedAt'] = this.updatedAt.toUtc().toIso8601String();
      json[r'deleted'] = this.deleted;
    return json;
  }

  /// Returns a new [SafeboxContent] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SafeboxContent? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "SafeboxContent[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "SafeboxContent[id]" has a null value in JSON.');
        assert(json.containsKey(r'kind'), 'Required key "SafeboxContent[kind]" is missing from JSON.');
        assert(json[r'kind'] != null, 'Required key "SafeboxContent[kind]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "SafeboxContent[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "SafeboxContent[title]" has a null value in JSON.');
        assert(json.containsKey(r'hasFile'), 'Required key "SafeboxContent[hasFile]" is missing from JSON.');
        assert(json[r'hasFile'] != null, 'Required key "SafeboxContent[hasFile]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "SafeboxContent[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "SafeboxContent[createdAt]" has a null value in JSON.');
        assert(json.containsKey(r'updatedAt'), 'Required key "SafeboxContent[updatedAt]" is missing from JSON.');
        assert(json[r'updatedAt'] != null, 'Required key "SafeboxContent[updatedAt]" has a null value in JSON.');
        assert(json.containsKey(r'deleted'), 'Required key "SafeboxContent[deleted]" is missing from JSON.');
        assert(json[r'deleted'] != null, 'Required key "SafeboxContent[deleted]" has a null value in JSON.');
        return true;
      }());

      return SafeboxContent(
        id: mapValueOfType<String>(json, r'id')!,
        kind: SafeboxContentKindEnum.fromJson(json[r'kind'])!,
        title: mapValueOfType<String>(json, r'title')!,
        text: mapValueOfType<String>(json, r'text'),
        caption: mapValueOfType<String>(json, r'caption'),
        durationSec: mapValueOfType<int>(json, r'durationSec'),
        hasFile: mapValueOfType<bool>(json, r'hasFile')!,
        fileMime: mapValueOfType<String>(json, r'fileMime'),
        fileSize: mapValueOfType<int>(json, r'fileSize'),
        createdAt: mapDateTime(json, r'createdAt', r'')!,
        updatedAt: mapDateTime(json, r'updatedAt', r'')!,
        deleted: mapValueOfType<bool>(json, r'deleted')!,
      );
    }
    return null;
  }

  static List<SafeboxContent> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SafeboxContent>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SafeboxContent.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SafeboxContent> mapFromJson(dynamic json) {
    final map = <String, SafeboxContent>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SafeboxContent.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SafeboxContent-objects as value to a dart map
  static Map<String, List<SafeboxContent>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<SafeboxContent>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SafeboxContent.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'kind',
    'title',
    'hasFile',
    'createdAt',
    'updatedAt',
    'deleted',
  };
}


enum SafeboxContentKindEnum {
  photo._(r'photo'),
  voice._(r'voice'),
  playlist._(r'playlist'),
  note._(r'note'),
  ;

  /// Instantiate a new enum with the provided value.
  const SafeboxContentKindEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [SafeboxContentKindEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static SafeboxContentKindEnum? fromJson(dynamic value) => SafeboxContentKindEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [SafeboxContentKindEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<SafeboxContentKindEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SafeboxContentKindEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SafeboxContentKindEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [SafeboxContentKindEnum] to String,
/// and [decode] dynamic data back to [SafeboxContentKindEnum].
class SafeboxContentKindEnumTypeTransformer {
  factory SafeboxContentKindEnumTypeTransformer() => _instance ??= const SafeboxContentKindEnumTypeTransformer._();

  const SafeboxContentKindEnumTypeTransformer._();

  String encode(SafeboxContentKindEnum data) => data._value;

  /// Returns the instance of [SafeboxContentKindEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  SafeboxContentKindEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is SafeboxContentKindEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'photo': return SafeboxContentKindEnum.photo;
        case r'voice': return SafeboxContentKindEnum.voice;
        case r'playlist': return SafeboxContentKindEnum.playlist;
        case r'note': return SafeboxContentKindEnum.note;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static SafeboxContentKindEnumTypeTransformer? _instance;
}


