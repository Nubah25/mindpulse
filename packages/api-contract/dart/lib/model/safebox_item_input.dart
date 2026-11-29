//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SafeboxItemInput {
  /// Returns a new [SafeboxItemInput] instance.
  SafeboxItemInput({
    required this.localItemId,
    required this.kind,
    required this.title,
  });

  String localItemId;

  SafeboxItemInputKindEnum kind;

  String title;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SafeboxItemInput &&
    other.localItemId == localItemId &&
    other.kind == kind &&
    other.title == title;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (localItemId.hashCode) +
    (kind.hashCode) +
    (title.hashCode);

  @override
  String toString() => 'SafeboxItemInput[localItemId=$localItemId, kind=$kind, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'localItemId'] = this.localItemId;
      json[r'kind'] = this.kind;
      json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [SafeboxItemInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SafeboxItemInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'localItemId'), 'Required key "SafeboxItemInput[localItemId]" is missing from JSON.');
        assert(json[r'localItemId'] != null, 'Required key "SafeboxItemInput[localItemId]" has a null value in JSON.');
        assert(json.containsKey(r'kind'), 'Required key "SafeboxItemInput[kind]" is missing from JSON.');
        assert(json[r'kind'] != null, 'Required key "SafeboxItemInput[kind]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "SafeboxItemInput[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "SafeboxItemInput[title]" has a null value in JSON.');
        return true;
      }());

      return SafeboxItemInput(
        localItemId: mapValueOfType<String>(json, r'localItemId')!,
        kind: SafeboxItemInputKindEnum.fromJson(json[r'kind'])!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<SafeboxItemInput> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SafeboxItemInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SafeboxItemInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SafeboxItemInput> mapFromJson(dynamic json) {
    final map = <String, SafeboxItemInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SafeboxItemInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SafeboxItemInput-objects as value to a dart map
  static Map<String, List<SafeboxItemInput>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<SafeboxItemInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SafeboxItemInput.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'localItemId',
    'kind',
    'title',
  };
}


enum SafeboxItemInputKindEnum {
  photo._(r'photo'),
  voice._(r'voice'),
  playlist._(r'playlist'),
  note._(r'note'),
  ;

  /// Instantiate a new enum with the provided value.
  const SafeboxItemInputKindEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [SafeboxItemInputKindEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static SafeboxItemInputKindEnum? fromJson(dynamic value) => SafeboxItemInputKindEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [SafeboxItemInputKindEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<SafeboxItemInputKindEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SafeboxItemInputKindEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SafeboxItemInputKindEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [SafeboxItemInputKindEnum] to String,
/// and [decode] dynamic data back to [SafeboxItemInputKindEnum].
class SafeboxItemInputKindEnumTypeTransformer {
  factory SafeboxItemInputKindEnumTypeTransformer() => _instance ??= const SafeboxItemInputKindEnumTypeTransformer._();

  const SafeboxItemInputKindEnumTypeTransformer._();

  String encode(SafeboxItemInputKindEnum data) => data._value;

  /// Returns the instance of [SafeboxItemInputKindEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  SafeboxItemInputKindEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is SafeboxItemInputKindEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'photo': return SafeboxItemInputKindEnum.photo;
        case r'voice': return SafeboxItemInputKindEnum.voice;
        case r'playlist': return SafeboxItemInputKindEnum.playlist;
        case r'note': return SafeboxItemInputKindEnum.note;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static SafeboxItemInputKindEnumTypeTransformer? _instance;
}


