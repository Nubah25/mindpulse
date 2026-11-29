//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateVoiceJournalRequest {
  /// Returns a new [CreateVoiceJournalRequest] instance.
  CreateVoiceJournalRequest({
    required this.transcript,
    this.durationSec,
    this.source_,
  });

  String transcript;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  num? durationSec;

  CreateVoiceJournalRequestSource_Enum? source_;

  @override
  bool operator ==(Object other) => identical(this, other) || other is CreateVoiceJournalRequest &&
    other.transcript == transcript &&
    other.durationSec == durationSec &&
    other.source_ == source_;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (transcript.hashCode) +
    (durationSec == null ? 0 : durationSec!.hashCode) +
    (source_ == null ? 0 : source_!.hashCode);

  @override
  String toString() => 'CreateVoiceJournalRequest[transcript=$transcript, durationSec=$durationSec, source_=$source_]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'transcript'] = this.transcript;
    if (this.durationSec != null) {
      json[r'durationSec'] = this.durationSec;
    } else {
      json[r'durationSec'] = null;
    }
    if (this.source_ != null) {
      json[r'source'] = this.source_;
    } else {
      json[r'source'] = null;
    }
    return json;
  }

  /// Returns a new [CreateVoiceJournalRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateVoiceJournalRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'transcript'), 'Required key "CreateVoiceJournalRequest[transcript]" is missing from JSON.');
        assert(json[r'transcript'] != null, 'Required key "CreateVoiceJournalRequest[transcript]" has a null value in JSON.');
        return true;
      }());

      return CreateVoiceJournalRequest(
        transcript: mapValueOfType<String>(json, r'transcript')!,
        durationSec: json[r'durationSec'] == null
            ? null
            : num.parse('${json[r'durationSec']}'),
        source_: CreateVoiceJournalRequestSource_Enum.fromJson(json[r'source']),
      );
    }
    return null;
  }

  static List<CreateVoiceJournalRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CreateVoiceJournalRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateVoiceJournalRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateVoiceJournalRequest> mapFromJson(dynamic json) {
    final map = <String, CreateVoiceJournalRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateVoiceJournalRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateVoiceJournalRequest-objects as value to a dart map
  static Map<String, List<CreateVoiceJournalRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<CreateVoiceJournalRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateVoiceJournalRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'transcript',
  };
}


enum CreateVoiceJournalRequestSource_Enum {
  mobile._(r'mobile'),
  web._(r'web'),
  ;

  /// Instantiate a new enum with the provided value.
  const CreateVoiceJournalRequestSource_Enum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [CreateVoiceJournalRequestSource_Enum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static CreateVoiceJournalRequestSource_Enum? fromJson(dynamic value) => CreateVoiceJournalRequestSource_EnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [CreateVoiceJournalRequestSource_Enum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<CreateVoiceJournalRequestSource_Enum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <CreateVoiceJournalRequestSource_Enum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateVoiceJournalRequestSource_Enum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CreateVoiceJournalRequestSource_Enum] to String,
/// and [decode] dynamic data back to [CreateVoiceJournalRequestSource_Enum].
class CreateVoiceJournalRequestSource_EnumTypeTransformer {
  factory CreateVoiceJournalRequestSource_EnumTypeTransformer() => _instance ??= const CreateVoiceJournalRequestSource_EnumTypeTransformer._();

  const CreateVoiceJournalRequestSource_EnumTypeTransformer._();

  String encode(CreateVoiceJournalRequestSource_Enum data) => data._value;

  /// Returns the instance of [CreateVoiceJournalRequestSource_Enum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CreateVoiceJournalRequestSource_Enum? decode(dynamic data, {bool allowNull = true}) {
    if (data is CreateVoiceJournalRequestSource_Enum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'mobile': return CreateVoiceJournalRequestSource_Enum.mobile;
        case r'web': return CreateVoiceJournalRequestSource_Enum.web;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static CreateVoiceJournalRequestSource_EnumTypeTransformer? _instance;
}


