//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SubmitOnboarding201Response {
  /// Returns a new [SubmitOnboarding201Response] instance.
  SubmitOnboarding201Response({
    required this.me,
    required this.assessment,
    required this.supportEvent,
  });

  Me me;

  SubmitOnboarding201ResponseAssessment assessment;

  SupportEvent? supportEvent;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SubmitOnboarding201Response &&
    other.me == me &&
    other.assessment == assessment &&
    other.supportEvent == supportEvent;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (me.hashCode) +
    (assessment.hashCode) +
    (supportEvent == null ? 0 : supportEvent!.hashCode);

  @override
  String toString() => 'SubmitOnboarding201Response[me=$me, assessment=$assessment, supportEvent=$supportEvent]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'me'] = this.me;
      json[r'assessment'] = this.assessment;
    if (this.supportEvent != null) {
      json[r'supportEvent'] = this.supportEvent;
    } else {
      json[r'supportEvent'] = null;
    }
    return json;
  }

  /// Returns a new [SubmitOnboarding201Response] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SubmitOnboarding201Response? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'me'), 'Required key "SubmitOnboarding201Response[me]" is missing from JSON.');
        assert(json[r'me'] != null, 'Required key "SubmitOnboarding201Response[me]" has a null value in JSON.');
        assert(json.containsKey(r'assessment'), 'Required key "SubmitOnboarding201Response[assessment]" is missing from JSON.');
        assert(json[r'assessment'] != null, 'Required key "SubmitOnboarding201Response[assessment]" has a null value in JSON.');
        assert(json.containsKey(r'supportEvent'), 'Required key "SubmitOnboarding201Response[supportEvent]" is missing from JSON.');
        return true;
      }());

      return SubmitOnboarding201Response(
        me: Me.fromJson(json[r'me'])!,
        assessment: SubmitOnboarding201ResponseAssessment.fromJson(json[r'assessment'])!,
        supportEvent: SupportEvent.fromJson(json[r'supportEvent']),
      );
    }
    return null;
  }

  static List<SubmitOnboarding201Response> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SubmitOnboarding201Response>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SubmitOnboarding201Response.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SubmitOnboarding201Response> mapFromJson(dynamic json) {
    final map = <String, SubmitOnboarding201Response>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SubmitOnboarding201Response.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SubmitOnboarding201Response-objects as value to a dart map
  static Map<String, List<SubmitOnboarding201Response>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<SubmitOnboarding201Response>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SubmitOnboarding201Response.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'me',
    'assessment',
    'supportEvent',
  };
}

