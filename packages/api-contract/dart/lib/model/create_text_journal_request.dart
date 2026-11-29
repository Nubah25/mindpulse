//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateTextJournalRequest {
  /// Returns a new [CreateTextJournalRequest] instance.
  CreateTextJournalRequest({
    required this.text,
    this.source_,
  });

  String text;

  CreateTextJournalRequestSource_Enum? source_;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CreateTextJournalRequest &&
    other.text == text &&
    other.source_ == source_;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (text.hashCode) +
    (source_ == null ? 0 : source_!.hashCode);

  @override
  String toString() => 'CreateTextJournalRequest[text=$text, source_=$source_]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'text'] = this.text;
    if (this.source_ != null) {
      json[r'source'] = this.source_;
    } else {
      json[r'source'] = null;
    }
    return json;
  }

  /// Returns a new [CreateTextJournalRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateTextJournalRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'text'), 'Required key "CreateTextJournalRequest[text]" is missing from JSON.');
        assert(json[r'text'] != null, 'Required key "CreateTextJournalRequest[text]" has a null value in JSON.');
        return true;
      }());

      return CreateTextJournalRequest(
        text: mapValueOfType<String>(json, r'text')!,
        source_: CreateTextJournalRequestSource_Enum.fromJson(json[r'source']),
      );
    }
    return null;
  }

  static List<CreateTextJournalRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CreateTextJournalRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateTextJournalRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateTextJournalRequest> mapFromJson(dynamic json) {
    final map = <String, CreateTextJournalRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateTextJournalRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateTextJournalRequest-objects as value to a dart map
  static Map<String, List<CreateTextJournalRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CreateTextJournalRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateTextJournalRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'text',
  };
}


enum CreateTextJournalRequestSource_Enum {
  mobile._(r'mobile'),
  web._(r'web'),
  ;

  /// Instantiate a new enum with the provided value.
  const CreateTextJournalRequestSource_Enum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [CreateTextJournalRequestSource_Enum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static CreateTextJournalRequestSource_Enum? fromJson(dynamic value) => CreateTextJournalRequestSource_EnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [CreateTextJournalRequestSource_Enum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<CreateTextJournalRequestSource_Enum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CreateTextJournalRequestSource_Enum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateTextJournalRequestSource_Enum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CreateTextJournalRequestSource_Enum] to String,
/// and [decode] dynamic data back to [CreateTextJournalRequestSource_Enum].
class CreateTextJournalRequestSource_EnumTypeTransformer {
  factory CreateTextJournalRequestSource_EnumTypeTransformer() => _instance ??= const CreateTextJournalRequestSource_EnumTypeTransformer._();

  const CreateTextJournalRequestSource_EnumTypeTransformer._();

  String encode(CreateTextJournalRequestSource_Enum data) => data._value;

  /// Returns the instance of [CreateTextJournalRequestSource_Enum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CreateTextJournalRequestSource_Enum? decode(dynamic data, {bool allowNull = true}) {
    if (data is CreateTextJournalRequestSource_Enum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'mobile': return CreateTextJournalRequestSource_Enum.mobile;
        case r'web': return CreateTextJournalRequestSource_Enum.web;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static CreateTextJournalRequestSource_EnumTypeTransformer? _instance;
}


