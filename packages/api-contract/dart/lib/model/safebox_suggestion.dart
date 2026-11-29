//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SafeboxSuggestion {
  /// Returns a new [SafeboxSuggestion] instance.
  SafeboxSuggestion({
    this.kind,
  });

  /// photo | voice | playlist | note, or null if the Safe Box is empty
  String? kind;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SafeboxSuggestion &&
    other.kind == kind;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (kind == null ? 0 : kind!.hashCode);

  @override
  String toString() => 'SafeboxSuggestion[kind=$kind]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.kind != null) {
      json[r'kind'] = this.kind;
    } else {
      json[r'kind'] = null;
    }
    return json;
  }

  /// Returns a new [SafeboxSuggestion] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SafeboxSuggestion? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        return true;
      }());

      return SafeboxSuggestion(
        kind: mapValueOfType<String>(json, r'kind'),
      );
    }
    return null;
  }

  static List<SafeboxSuggestion> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SafeboxSuggestion>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SafeboxSuggestion.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SafeboxSuggestion> mapFromJson(dynamic json) {
    final map = <String, SafeboxSuggestion>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SafeboxSuggestion.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SafeboxSuggestion-objects as value to a dart map
  static Map<String, List<SafeboxSuggestion>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<SafeboxSuggestion>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SafeboxSuggestion.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
  };
}

