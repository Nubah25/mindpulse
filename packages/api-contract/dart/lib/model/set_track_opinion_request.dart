//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SetTrackOpinionRequest {
  /// Returns a new [SetTrackOpinionRequest] instance.
  SetTrackOpinionRequest({
    required this.opinion,
    this.mood,
  });

  SetTrackOpinionRequestOpinionEnum? opinion;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  MusicMood? mood;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SetTrackOpinionRequest &&
    other.opinion == opinion &&
    other.mood == mood;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (opinion == null ? 0 : opinion!.hashCode) +
    (mood == null ? 0 : mood!.hashCode);

  @override
  String toString() => 'SetTrackOpinionRequest[opinion=$opinion, mood=$mood]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.opinion != null) {
      json[r'opinion'] = this.opinion;
    } else {
      json[r'opinion'] = null;
    }
    if (this.mood != null) {
      json[r'mood'] = this.mood;
    } else {
      json[r'mood'] = null;
    }
    return json;
  }

  /// Returns a new [SetTrackOpinionRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SetTrackOpinionRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'opinion'), 'Required key "SetTrackOpinionRequest[opinion]" is missing from JSON.');
        return true;
      }());

      return SetTrackOpinionRequest(
        opinion: SetTrackOpinionRequestOpinionEnum.fromJson(json[r'opinion']),
        mood: MusicMood.fromJson(json[r'mood']),
      );
    }
    return null;
  }

  static List<SetTrackOpinionRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SetTrackOpinionRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SetTrackOpinionRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SetTrackOpinionRequest> mapFromJson(dynamic json) {
    final map = <String, SetTrackOpinionRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SetTrackOpinionRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SetTrackOpinionRequest-objects as value to a dart map
  static Map<String, List<SetTrackOpinionRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<SetTrackOpinionRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SetTrackOpinionRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'opinion',
  };
}


enum SetTrackOpinionRequestOpinionEnum {
  helped._(r'helped'),
  notForMe._(r'not_for_me'),
  ;

  /// Instantiate a new enum with the provided value.
  const SetTrackOpinionRequestOpinionEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [SetTrackOpinionRequestOpinionEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static SetTrackOpinionRequestOpinionEnum? fromJson(dynamic value) => SetTrackOpinionRequestOpinionEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [SetTrackOpinionRequestOpinionEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<SetTrackOpinionRequestOpinionEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SetTrackOpinionRequestOpinionEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SetTrackOpinionRequestOpinionEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [SetTrackOpinionRequestOpinionEnum] to String,
/// and [decode] dynamic data back to [SetTrackOpinionRequestOpinionEnum].
class SetTrackOpinionRequestOpinionEnumTypeTransformer {
  factory SetTrackOpinionRequestOpinionEnumTypeTransformer() => _instance ??= const SetTrackOpinionRequestOpinionEnumTypeTransformer._();

  const SetTrackOpinionRequestOpinionEnumTypeTransformer._();

  String encode(SetTrackOpinionRequestOpinionEnum data) => data._value;

  /// Returns the instance of [SetTrackOpinionRequestOpinionEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  SetTrackOpinionRequestOpinionEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is SetTrackOpinionRequestOpinionEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'helped': return SetTrackOpinionRequestOpinionEnum.helped;
        case r'not_for_me': return SetTrackOpinionRequestOpinionEnum.notForMe;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static SetTrackOpinionRequestOpinionEnumTypeTransformer? _instance;
}


