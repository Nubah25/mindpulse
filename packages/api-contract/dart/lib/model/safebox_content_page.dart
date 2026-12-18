//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SafeboxContentPage {
  /// Returns a new [SafeboxContentPage] instance.
  SafeboxContentPage({
    this.items = const [],
    required this.serverTime,
  });

  List<SafeboxContent> items;

  DateTime serverTime;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SafeboxContentPage &&
    _deepEquality.equals(other.items, items) &&
    other.serverTime == serverTime;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (items.hashCode) +
    (serverTime.hashCode);

  @override
  String toString() => 'SafeboxContentPage[items=$items, serverTime=$serverTime]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'items'] = this.items;
      json[r'serverTime'] = this.serverTime.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [SafeboxContentPage] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SafeboxContentPage? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'items'), 'Required key "SafeboxContentPage[items]" is missing from JSON.');
        assert(json[r'items'] != null, 'Required key "SafeboxContentPage[items]" has a null value in JSON.');
        assert(json.containsKey(r'serverTime'), 'Required key "SafeboxContentPage[serverTime]" is missing from JSON.');
        assert(json[r'serverTime'] != null, 'Required key "SafeboxContentPage[serverTime]" has a null value in JSON.');
        return true;
      }());

      return SafeboxContentPage(
        items: SafeboxContent.listFromJson(json[r'items']),
        serverTime: mapDateTime(json, r'serverTime', r'')!,
      );
    }
    return null;
  }

  static List<SafeboxContentPage> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <SafeboxContentPage>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SafeboxContentPage.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SafeboxContentPage> mapFromJson(dynamic json) {
    final map = <String, SafeboxContentPage>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SafeboxContentPage.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SafeboxContentPage-objects as value to a dart map
  static Map<String, List<SafeboxContentPage>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<SafeboxContentPage>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SafeboxContentPage.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'items',
    'serverTime',
  };
}

