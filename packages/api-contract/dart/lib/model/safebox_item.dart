//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SafeboxItem {
  /// Returns a new [SafeboxItem] instance.
  SafeboxItem({
    required this.id,
    required this.localItemId,
    required this.kind,
    required this.title,
    required this.createdAt,
  });

  String id;

  String localItemId;

  SafeboxItemKindEnum kind;

  String title;

  DateTime createdAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SafeboxItem &&
    other.id == id &&
    other.localItemId == localItemId &&
    other.kind == kind &&
    other.title == title &&
    other.createdAt == createdAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (localItemId.hashCode) +
    (kind.hashCode) +
    (title.hashCode) +
    (createdAt.hashCode);

  @override
  String toString() => 'SafeboxItem[id=$id, localItemId=$localItemId, kind=$kind, title=$title, createdAt=$createdAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'localItemId'] = this.localItemId;
      json[r'kind'] = this.kind;
      json[r'title'] = this.title;
      json[r'createdAt'] = this.createdAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [SafeboxItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SafeboxItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "SafeboxItem[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "SafeboxItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'localItemId'), 'Required key "SafeboxItem[localItemId]" is missing from JSON.');
        assert(json[r'localItemId'] != null, 'Required key "SafeboxItem[localItemId]" has a null value in JSON.');
        assert(json.containsKey(r'kind'), 'Required key "SafeboxItem[kind]" is missing from JSON.');
        assert(json[r'kind'] != null, 'Required key "SafeboxItem[kind]" has a null value in JSON.');
        assert(json.containsKey(r'title'), 'Required key "SafeboxItem[title]" is missing from JSON.');
        assert(json[r'title'] != null, 'Required key "SafeboxItem[title]" has a null value in JSON.');
        assert(json.containsKey(r'createdAt'), 'Required key "SafeboxItem[createdAt]" is missing from JSON.');
        assert(json[r'createdAt'] != null, 'Required key "SafeboxItem[createdAt]" has a null value in JSON.');
        return true;
      }());

      return SafeboxItem(
        id: mapValueOfType<String>(json, r'id')!,
        localItemId: mapValueOfType<String>(json, r'localItemId')!,
        kind: SafeboxItemKindEnum.fromJson(json[r'kind'])!,
        title: mapValueOfType<String>(json, r'title')!,
        createdAt: mapDateTime(json, r'createdAt', r'')!,
      );
    }
    return null;
  }

  static List<SafeboxItem> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SafeboxItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SafeboxItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SafeboxItem> mapFromJson(dynamic json) {
    final map = <String, SafeboxItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SafeboxItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SafeboxItem-objects as value to a dart map
  static Map<String, List<SafeboxItem>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<SafeboxItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SafeboxItem.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'localItemId',
    'kind',
    'title',
    'createdAt',
  };
}


enum SafeboxItemKindEnum {
  photo._(r'photo'),
  voice._(r'voice'),
  playlist._(r'playlist'),
  note._(r'note'),
  ;

  /// Instantiate a new enum with the provided value.
  const SafeboxItemKindEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [SafeboxItemKindEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static SafeboxItemKindEnum? fromJson(dynamic value) => SafeboxItemKindEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [SafeboxItemKindEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<SafeboxItemKindEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SafeboxItemKindEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SafeboxItemKindEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [SafeboxItemKindEnum] to String,
/// and [decode] dynamic data back to [SafeboxItemKindEnum].
class SafeboxItemKindEnumTypeTransformer {
  factory SafeboxItemKindEnumTypeTransformer() => _instance ??= const SafeboxItemKindEnumTypeTransformer._();

  const SafeboxItemKindEnumTypeTransformer._();

  String encode(SafeboxItemKindEnum data) => data._value;

  /// Returns the instance of [SafeboxItemKindEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  SafeboxItemKindEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is SafeboxItemKindEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'photo': return SafeboxItemKindEnum.photo;
        case r'voice': return SafeboxItemKindEnum.voice;
        case r'playlist': return SafeboxItemKindEnum.playlist;
        case r'note': return SafeboxItemKindEnum.note;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static SafeboxItemKindEnumTypeTransformer? _instance;
}


