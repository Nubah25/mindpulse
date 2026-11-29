//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateConversationRequest {
  /// Returns a new [CreateConversationRequest] instance.
  CreateConversationRequest({
    this.source_,
  });

  CreateConversationRequestSource_Enum? source_;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CreateConversationRequest &&
    other.source_ == source_;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (source_ == null ? 0 : source_!.hashCode);

  @override
  String toString() => 'CreateConversationRequest[source_=$source_]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.source_ != null) {
      json[r'source'] = this.source_;
    } else {
      json[r'source'] = null;
    }
    return json;
  }

  /// Returns a new [CreateConversationRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateConversationRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return CreateConversationRequest(
        source_: CreateConversationRequestSource_Enum.fromJson(json[r'source']),
      );
    }
    return null;
  }

  static List<CreateConversationRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CreateConversationRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateConversationRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateConversationRequest> mapFromJson(dynamic json) {
    final map = <String, CreateConversationRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateConversationRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateConversationRequest-objects as value to a dart map
  static Map<String, List<CreateConversationRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CreateConversationRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateConversationRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}


enum CreateConversationRequestSource_Enum {
  mobile._(r'mobile'),
  web._(r'web'),
  ;

  /// Instantiate a new enum with the provided value.
  const CreateConversationRequestSource_Enum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [CreateConversationRequestSource_Enum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static CreateConversationRequestSource_Enum? fromJson(dynamic value) => CreateConversationRequestSource_EnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [CreateConversationRequestSource_Enum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<CreateConversationRequestSource_Enum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CreateConversationRequestSource_Enum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateConversationRequestSource_Enum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CreateConversationRequestSource_Enum] to String,
/// and [decode] dynamic data back to [CreateConversationRequestSource_Enum].
class CreateConversationRequestSource_EnumTypeTransformer {
  factory CreateConversationRequestSource_EnumTypeTransformer() => _instance ??= const CreateConversationRequestSource_EnumTypeTransformer._();

  const CreateConversationRequestSource_EnumTypeTransformer._();

  String encode(CreateConversationRequestSource_Enum data) => data._value;

  /// Returns the instance of [CreateConversationRequestSource_Enum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CreateConversationRequestSource_Enum? decode(dynamic data, {bool allowNull = true}) {
    if (data is CreateConversationRequestSource_Enum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'mobile': return CreateConversationRequestSource_Enum.mobile;
        case r'web': return CreateConversationRequestSource_Enum.web;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static CreateConversationRequestSource_EnumTypeTransformer? _instance;
}


