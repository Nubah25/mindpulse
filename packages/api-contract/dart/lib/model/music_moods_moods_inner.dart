//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicMoodsMoodsInner {
  /// Returns a new [MusicMoodsMoodsInner] instance.
  MusicMoodsMoodsInner({
    required this.key,
    required this.emoji,
    required this.instrumental,
  });

  MusicMood key;

  String emoji;

  bool instrumental;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicMoodsMoodsInner &&
    other.key == key &&
    other.emoji == emoji &&
    other.instrumental == instrumental;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (key.hashCode) +
    (emoji.hashCode) +
    (instrumental.hashCode);

  @override
  String toString() => 'MusicMoodsMoodsInner[key=$key, emoji=$emoji, instrumental=$instrumental]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'key'] = this.key;
      json[r'emoji'] = this.emoji;
      json[r'instrumental'] = this.instrumental;
    return json;
  }

  /// Returns a new [MusicMoodsMoodsInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicMoodsMoodsInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'key'), 'Required key "MusicMoodsMoodsInner[key]" is missing from JSON.');
        assert(json[r'key'] != null, 'Required key "MusicMoodsMoodsInner[key]" has a null value in JSON.');
        assert(json.containsKey(r'emoji'), 'Required key "MusicMoodsMoodsInner[emoji]" is missing from JSON.');
        assert(json[r'emoji'] != null, 'Required key "MusicMoodsMoodsInner[emoji]" has a null value in JSON.');
        assert(json.containsKey(r'instrumental'), 'Required key "MusicMoodsMoodsInner[instrumental]" is missing from JSON.');
        assert(json[r'instrumental'] != null, 'Required key "MusicMoodsMoodsInner[instrumental]" has a null value in JSON.');
        return true;
      }());

      return MusicMoodsMoodsInner(
        key: MusicMood.fromJson(json[r'key'])!,
        emoji: mapValueOfType<String>(json, r'emoji')!,
        instrumental: mapValueOfType<bool>(json, r'instrumental')!,
      );
    }
    return null;
  }

  static List<MusicMoodsMoodsInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicMoodsMoodsInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicMoodsMoodsInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicMoodsMoodsInner> mapFromJson(dynamic json) {
    final map = <String, MusicMoodsMoodsInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicMoodsMoodsInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicMoodsMoodsInner-objects as value to a dart map
  static Map<String, List<MusicMoodsMoodsInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicMoodsMoodsInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicMoodsMoodsInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'key',
    'emoji',
    'instrumental',
  };
}

