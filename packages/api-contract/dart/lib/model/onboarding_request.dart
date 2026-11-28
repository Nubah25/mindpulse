//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OnboardingRequest {
  /// Returns a new [OnboardingRequest] instance.
  OnboardingRequest({
    required this.source_,
    required this.about,
    required this.baseline,
    required this.personalize,
    required this.consent,
  });

  OnboardingRequestSource_Enum source_;

  OnboardingRequestAbout about;

  OnboardingRequestBaseline baseline;

  OnboardingRequestPersonalize personalize;

  OnboardingRequestConsent consent;

  @override
  bool operator ==(Object other) => identical(this, other) || other is OnboardingRequest &&
    other.source_ == source_ &&
    other.about == about &&
    other.baseline == baseline &&
    other.personalize == personalize &&
    other.consent == consent;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (source_.hashCode) +
    (about.hashCode) +
    (baseline.hashCode) +
    (personalize.hashCode) +
    (consent.hashCode);

  @override
  String toString() => 'OnboardingRequest[source_=$source_, about=$about, baseline=$baseline, personalize=$personalize, consent=$consent]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'source'] = this.source_;
      json[r'about'] = this.about;
      json[r'baseline'] = this.baseline;
      json[r'personalize'] = this.personalize;
      json[r'consent'] = this.consent;
    return json;
  }

  /// Returns a new [OnboardingRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OnboardingRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'source'), 'Required key "OnboardingRequest[source]" is missing from JSON.');
        assert(json[r'source'] != null, 'Required key "OnboardingRequest[source]" has a null value in JSON.');
        assert(json.containsKey(r'about'), 'Required key "OnboardingRequest[about]" is missing from JSON.');
        assert(json[r'about'] != null, 'Required key "OnboardingRequest[about]" has a null value in JSON.');
        assert(json.containsKey(r'baseline'), 'Required key "OnboardingRequest[baseline]" is missing from JSON.');
        assert(json[r'baseline'] != null, 'Required key "OnboardingRequest[baseline]" has a null value in JSON.');
        assert(json.containsKey(r'personalize'), 'Required key "OnboardingRequest[personalize]" is missing from JSON.');
        assert(json[r'personalize'] != null, 'Required key "OnboardingRequest[personalize]" has a null value in JSON.');
        assert(json.containsKey(r'consent'), 'Required key "OnboardingRequest[consent]" is missing from JSON.');
        assert(json[r'consent'] != null, 'Required key "OnboardingRequest[consent]" has a null value in JSON.');
        return true;
      }());

      return OnboardingRequest(
        source_: OnboardingRequestSource_Enum.fromJson(json[r'source'])!,
        about: OnboardingRequestAbout.fromJson(json[r'about'])!,
        baseline: OnboardingRequestBaseline.fromJson(json[r'baseline'])!,
        personalize: OnboardingRequestPersonalize.fromJson(json[r'personalize'])!,
        consent: OnboardingRequestConsent.fromJson(json[r'consent'])!,
      );
    }
    return null;
  }

  static List<OnboardingRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <OnboardingRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OnboardingRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OnboardingRequest> mapFromJson(dynamic json) {
    final map = <String, OnboardingRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OnboardingRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OnboardingRequest-objects as value to a dart map
  static Map<String, List<OnboardingRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<OnboardingRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OnboardingRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'source',
    'about',
    'baseline',
    'personalize',
    'consent',
  };
}


enum OnboardingRequestSource_Enum {
  mobile._(r'mobile'),
  web._(r'web'),
  ;

  /// Instantiate a new enum with the provided value.
  const OnboardingRequestSource_Enum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [OnboardingRequestSource_Enum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static OnboardingRequestSource_Enum? fromJson(dynamic value) => OnboardingRequestSource_EnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [OnboardingRequestSource_Enum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<OnboardingRequestSource_Enum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <OnboardingRequestSource_Enum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OnboardingRequestSource_Enum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [OnboardingRequestSource_Enum] to String,
/// and [decode] dynamic data back to [OnboardingRequestSource_Enum].
class OnboardingRequestSource_EnumTypeTransformer {
  factory OnboardingRequestSource_EnumTypeTransformer() => _instance ??= const OnboardingRequestSource_EnumTypeTransformer._();

  const OnboardingRequestSource_EnumTypeTransformer._();

  String encode(OnboardingRequestSource_Enum data) => data._value;

  /// Returns the instance of [OnboardingRequestSource_Enum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  OnboardingRequestSource_Enum? decode(dynamic data, {bool allowNull = true}) {
    if (data is OnboardingRequestSource_Enum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'mobile': return OnboardingRequestSource_Enum.mobile;
        case r'web': return OnboardingRequestSource_Enum.web;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static OnboardingRequestSource_EnumTypeTransformer? _instance;
}


