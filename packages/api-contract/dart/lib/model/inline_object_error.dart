//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InlineObjectError {
  /// Returns a new [InlineObjectError] instance.
  InlineObjectError({
    required this.code,
    required this.message,
    this.issues = const [],
  });

  String code;

  String message;

  List<Object> issues;

  @override
  bool operator ==(Object other) => identical(this, other) || other is InlineObjectError &&
    other.code == code &&
    other.message == message &&
    _deepEquality.equals(other.issues, issues);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (code.hashCode) +
    (message.hashCode) +
    (issues.hashCode);

  @override
  String toString() => 'InlineObjectError[code=$code, message=$message, issues=$issues]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'code'] = this.code;
      json[r'message'] = this.message;
      json[r'issues'] = this.issues;
    return json;
  }

  /// Returns a new [InlineObjectError] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InlineObjectError? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'code'), 'Required key "InlineObjectError[code]" is missing from JSON.');
        assert(json[r'code'] != null, 'Required key "InlineObjectError[code]" has a null value in JSON.');
        assert(json.containsKey(r'message'), 'Required key "InlineObjectError[message]" is missing from JSON.');
        assert(json[r'message'] != null, 'Required key "InlineObjectError[message]" has a null value in JSON.');
        return true;
      }());

      return InlineObjectError(
        code: mapValueOfType<String>(json, r'code')!,
        message: mapValueOfType<String>(json, r'message')!,
        issues: json[r'issues'] is Iterable
            ? (json[r'issues'] as Iterable).cast<Object>().toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<InlineObjectError> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <InlineObjectError>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InlineObjectError.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InlineObjectError> mapFromJson(dynamic json) {
    final map = <String, InlineObjectError>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InlineObjectError.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InlineObjectError-objects as value to a dart map
  static Map<String, List<InlineObjectError>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<InlineObjectError>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InlineObjectError.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'code',
    'message',
  };
}

