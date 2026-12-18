//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SafeboxContentInput {
  /// Returns a new [SafeboxContentInput] instance.
  SafeboxContentInput({
    required this.kind,
    required this.title,
    this.text,
    this.caption,
    this.durationSec,
    this.createdAt,
  });

  SafeboxContentInputKindEnum kind;

  String title;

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

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  DateTime? createdAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SafeboxContentInput &&
    other.kind == kind &&
    other.title == title &&
    other.text == text &&
    other.caption == caption &&
    other.durationSec == durationSec &&
    other.createdAt == createdAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (kind.hashCode) +
    (title.hashCode) +
    (text == null ? 0 : text!.hashCode) +
    (caption == null ? 0 : caption!.hashCode) +
    (durationSec == null ? 0 : durationSec!.hashCode) +
    (createdAt == null ? 0 : createdAt!.hashCode);

  @override
  String toString() => 'SafeboxContentInput[kind=$kind, title=$title, text=$text, caption=$caption, durationSec=$durationSec, createdAt=$createdAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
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
    if (this.createdAt != null) {
      json[r'createdAt'] = this.createdAt!.toUtc().toIso8601String();
    } else {
      json[r'createdAt'] = null;
    }
    return json;
  }

  /// Returns a new [SafeboxContentInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SafeboxContentInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'), 'Required key "SafeboxContentInput[kind]" is missing from JSON.');
        assert(json[r'kind'] != null, 'Required key "SafeboxContentInput[kind]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "SafeboxContentInput[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "SafeboxContentInput[title]" has a null value in JSON.');
        return true;
      }());

      return SafeboxContentInput(
        kind: SafeboxContentInputKindEnum.fromJson(json[r'kind'])!,
        title: mapValueOfType<String>(json, r'title')!,
        text: mapValueOfType<String>(json, r'text'),
        caption: mapValueOfType<String>(json, r'caption'),
        durationSec: mapValueOfType<int>(json, r'durationSec'),
        createdAt: mapDateTime(json, r'createdAt', r''),
      );
    }
    return null;
  }

  static List<SafeboxContentInput> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SafeboxContentInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SafeboxContentInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SafeboxContentInput> mapFromJson(dynamic json) {
    final map = <String, SafeboxContentInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SafeboxContentInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SafeboxContentInput-objects as value to a dart map
  static Map<String, List<SafeboxContentInput>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<SafeboxContentInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SafeboxContentInput.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'kind',
    'title',
  };
}


enum SafeboxContentInputKindEnum {
  photo._(r'photo'),
  voice._(r'voice'),
  playlist._(r'playlist'),
  note._(r'note'),
  ;

  /// Instantiate a new enum with the provided value.
  const SafeboxContentInputKindEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [SafeboxContentInputKindEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static SafeboxContentInputKindEnum? fromJson(dynamic value) => SafeboxContentInputKindEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [SafeboxContentInputKindEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<SafeboxContentInputKindEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SafeboxContentInputKindEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SafeboxContentInputKindEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [SafeboxContentInputKindEnum] to String,
/// and [decode] dynamic data back to [SafeboxContentInputKindEnum].
class SafeboxContentInputKindEnumTypeTransformer {
  factory SafeboxContentInputKindEnumTypeTransformer() => _instance ??= const SafeboxContentInputKindEnumTypeTransformer._();

  const SafeboxContentInputKindEnumTypeTransformer._();

  String encode(SafeboxContentInputKindEnum data) => data._value;

  /// Returns the instance of [SafeboxContentInputKindEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  SafeboxContentInputKindEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is SafeboxContentInputKindEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'photo': return SafeboxContentInputKindEnum.photo;
        case r'voice': return SafeboxContentInputKindEnum.voice;
        case r'playlist': return SafeboxContentInputKindEnum.playlist;
        case r'note': return SafeboxContentInputKindEnum.note;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static SafeboxContentInputKindEnumTypeTransformer? _instance;
}


