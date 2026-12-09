//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicMixSupport {
  /// Returns a new [MusicMixSupport] instance.
  MusicMixSupport({
    required this.supportEventId,
  });

  String supportEventId;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicMixSupport &&
    other.supportEventId == supportEventId;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (supportEventId.hashCode);

  @override
  String toString() => 'MusicMixSupport[supportEventId=$supportEventId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'supportEventId'] = this.supportEventId;
    return json;
  }

  /// Returns a new [MusicMixSupport] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicMixSupport? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'supportEventId'), 'Required key "MusicMixSupport[supportEventId]" is missing from JSON.');
        assert(json[r'supportEventId'] != null, 'Required key "MusicMixSupport[supportEventId]" has a null value in JSON.');
        return true;
      }());

      return MusicMixSupport(
        supportEventId: mapValueOfType<String>(json, r'supportEventId')!,
      );
    }
    return null;
  }

  static List<MusicMixSupport> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicMixSupport>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicMixSupport.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicMixSupport> mapFromJson(dynamic json) {
    final map = <String, MusicMixSupport>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicMixSupport.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicMixSupport-objects as value to a dart map
  static Map<String, List<MusicMixSupport>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicMixSupport>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicMixSupport.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'supportEventId',
  };
}

