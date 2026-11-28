//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OnboardingRequestConsent {
  /// Returns a new [OnboardingRequestConsent] instance.
  OnboardingRequestConsent({
    required this.acceptedDisclaimer,
    this.storeVoiceAudio,
    this.shareWithCounselor,
    this.analyticsOptIn,
  });

  /// Must be true; the server rejects anything else.
  bool acceptedDisclaimer;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? storeVoiceAudio;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? shareWithCounselor;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? analyticsOptIn;

  @override
  bool operator ==(Object other) => identical(this, other) || other is OnboardingRequestConsent &&
    other.acceptedDisclaimer == acceptedDisclaimer &&
    other.storeVoiceAudio == storeVoiceAudio &&
    other.shareWithCounselor == shareWithCounselor &&
    other.analyticsOptIn == analyticsOptIn;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (acceptedDisclaimer.hashCode) +
    (storeVoiceAudio == null ? 0 : storeVoiceAudio!.hashCode) +
    (shareWithCounselor == null ? 0 : shareWithCounselor!.hashCode) +
    (analyticsOptIn == null ? 0 : analyticsOptIn!.hashCode);

  @override
  String toString() => 'OnboardingRequestConsent[acceptedDisclaimer=$acceptedDisclaimer, storeVoiceAudio=$storeVoiceAudio, shareWithCounselor=$shareWithCounselor, analyticsOptIn=$analyticsOptIn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'acceptedDisclaimer'] = this.acceptedDisclaimer;
    if (this.storeVoiceAudio != null) {
      json[r'storeVoiceAudio'] = this.storeVoiceAudio;
    } else {
      json[r'storeVoiceAudio'] = null;
    }
    if (this.shareWithCounselor != null) {
      json[r'shareWithCounselor'] = this.shareWithCounselor;
    } else {
      json[r'shareWithCounselor'] = null;
    }
    if (this.analyticsOptIn != null) {
      json[r'analyticsOptIn'] = this.analyticsOptIn;
    } else {
      json[r'analyticsOptIn'] = null;
    }
    return json;
  }

  /// Returns a new [OnboardingRequestConsent] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OnboardingRequestConsent? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'acceptedDisclaimer'), 'Required key "OnboardingRequestConsent[acceptedDisclaimer]" is missing from JSON.');
        assert(json[r'acceptedDisclaimer'] != null, 'Required key "OnboardingRequestConsent[acceptedDisclaimer]" has a null value in JSON.');
        return true;
      }());

      return OnboardingRequestConsent(
        acceptedDisclaimer: mapValueOfType<bool>(json, r'acceptedDisclaimer')!,
        storeVoiceAudio: mapValueOfType<bool>(json, r'storeVoiceAudio'),
        shareWithCounselor: mapValueOfType<bool>(json, r'shareWithCounselor'),
        analyticsOptIn: mapValueOfType<bool>(json, r'analyticsOptIn'),
      );
    }
    return null;
  }

  static List<OnboardingRequestConsent> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <OnboardingRequestConsent>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OnboardingRequestConsent.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OnboardingRequestConsent> mapFromJson(dynamic json) {
    final map = <String, OnboardingRequestConsent>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OnboardingRequestConsent.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OnboardingRequestConsent-objects as value to a dart map
  static Map<String, List<OnboardingRequestConsent>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<OnboardingRequestConsent>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OnboardingRequestConsent.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'acceptedDisclaimer',
  };
}

