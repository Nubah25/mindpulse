//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RespondReminderRequest {
  /// Returns a new [RespondReminderRequest] instance.
  RespondReminderRequest({
    required this.status,
    this.source_,
  });

  RespondReminderRequestStatusEnum status;

  RespondReminderRequestSource_Enum? source_;

  @override
  bool operator ==(Object other) => identical(this, other) || other is RespondReminderRequest &&
    other.status == status &&
    other.source_ == source_;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (status.hashCode) +
    (source_ == null ? 0 : source_!.hashCode);

  @override
  String toString() => 'RespondReminderRequest[status=$status, source_=$source_]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'status'] = this.status;
    if (this.source_ != null) {
      json[r'source'] = this.source_;
    } else {
      json[r'source'] = null;
    }
    return json;
  }

  /// Returns a new [RespondReminderRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RespondReminderRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'status'), 'Required key "RespondReminderRequest[status]" is missing from JSON.');
        assert(json[r'status'] != null, 'Required key "RespondReminderRequest[status]" has a null value in JSON.');
        return true;
      }());

      return RespondReminderRequest(
        status: RespondReminderRequestStatusEnum.fromJson(json[r'status'])!,
        source_: RespondReminderRequestSource_Enum.fromJson(json[r'source']),
      );
    }
    return null;
  }

  static List<RespondReminderRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RespondReminderRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RespondReminderRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RespondReminderRequest> mapFromJson(dynamic json) {
    final map = <String, RespondReminderRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RespondReminderRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RespondReminderRequest-objects as value to a dart map
  static Map<String, List<RespondReminderRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<RespondReminderRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RespondReminderRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'status',
  };
}


enum RespondReminderRequestStatusEnum {
  taken._(r'taken'),
  skipped._(r'skipped'),
  pending._(r'pending'),
  ;

  /// Instantiate a new enum with the provided value.
  const RespondReminderRequestStatusEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [RespondReminderRequestStatusEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static RespondReminderRequestStatusEnum? fromJson(dynamic value) => RespondReminderRequestStatusEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [RespondReminderRequestStatusEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<RespondReminderRequestStatusEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RespondReminderRequestStatusEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RespondReminderRequestStatusEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [RespondReminderRequestStatusEnum] to String,
/// and [decode] dynamic data back to [RespondReminderRequestStatusEnum].
class RespondReminderRequestStatusEnumTypeTransformer {
  factory RespondReminderRequestStatusEnumTypeTransformer() => _instance ??= const RespondReminderRequestStatusEnumTypeTransformer._();

  const RespondReminderRequestStatusEnumTypeTransformer._();

  String encode(RespondReminderRequestStatusEnum data) => data._value;

  /// Returns the instance of [RespondReminderRequestStatusEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  RespondReminderRequestStatusEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is RespondReminderRequestStatusEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'taken': return RespondReminderRequestStatusEnum.taken;
        case r'skipped': return RespondReminderRequestStatusEnum.skipped;
        case r'pending': return RespondReminderRequestStatusEnum.pending;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static RespondReminderRequestStatusEnumTypeTransformer? _instance;
}



enum RespondReminderRequestSource_Enum {
  mobile._(r'mobile'),
  web._(r'web'),
  ;

  /// Instantiate a new enum with the provided value.
  const RespondReminderRequestSource_Enum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [RespondReminderRequestSource_Enum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static RespondReminderRequestSource_Enum? fromJson(dynamic value) => RespondReminderRequestSource_EnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [RespondReminderRequestSource_Enum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<RespondReminderRequestSource_Enum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RespondReminderRequestSource_Enum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RespondReminderRequestSource_Enum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [RespondReminderRequestSource_Enum] to String,
/// and [decode] dynamic data back to [RespondReminderRequestSource_Enum].
class RespondReminderRequestSource_EnumTypeTransformer {
  factory RespondReminderRequestSource_EnumTypeTransformer() => _instance ??= const RespondReminderRequestSource_EnumTypeTransformer._();

  const RespondReminderRequestSource_EnumTypeTransformer._();

  String encode(RespondReminderRequestSource_Enum data) => data._value;

  /// Returns the instance of [RespondReminderRequestSource_Enum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  RespondReminderRequestSource_Enum? decode(dynamic data, {bool allowNull = true}) {
    if (data is RespondReminderRequestSource_Enum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'mobile': return RespondReminderRequestSource_Enum.mobile;
        case r'web': return RespondReminderRequestSource_Enum.web;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static RespondReminderRequestSource_EnumTypeTransformer? _instance;
}


