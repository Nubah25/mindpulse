//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicLicence {
  /// Returns a new [MusicLicence] instance.
  MusicLicence({
    required this.label,
    required this.url,
  });

  String label;

  String? url;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicLicence &&
    other.label == label &&
    other.url == url;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (label.hashCode) +
    (url == null ? 0 : url!.hashCode);

  @override
  String toString() => 'MusicLicence[label=$label, url=$url]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'label'] = this.label;
    if (this.url != null) {
      json[r'url'] = this.url;
    } else {
      json[r'url'] = null;
    }
    return json;
  }

  /// Returns a new [MusicLicence] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicLicence? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'label'), 'Required key "MusicLicence[label]" is missing from JSON.');
        assert(json[r'label'] != null, 'Required key "MusicLicence[label]" has a null value in JSON.');
        assert(json.containsKey(r'url'), 'Required key "MusicLicence[url]" is missing from JSON.');
        return true;
      }());

      return MusicLicence(
        label: mapValueOfType<String>(json, r'label')!,
        url: mapValueOfType<String>(json, r'url'),
      );
    }
    return null;
  }

  static List<MusicLicence> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicLicence>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicLicence.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicLicence> mapFromJson(dynamic json) {
    final map = <String, MusicLicence>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicLicence.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicLicence-objects as value to a dart map
  static Map<String, List<MusicLicence>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicLicence>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicLicence.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'label',
    'url',
  };
}

