//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicUsageMoodsInner {
  /// Returns a new [MusicUsageMoodsInner] instance.
  MusicUsageMoodsInner({
    required this.mood,
    required this.sessions,
  });

  MusicMood mood;

  /// Null when fewer than 10 people are behind the number.
  int? sessions;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicUsageMoodsInner &&
    other.mood == mood &&
    other.sessions == sessions;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (mood.hashCode) +
    (sessions == null ? 0 : sessions!.hashCode);

  @override
  String toString() => 'MusicUsageMoodsInner[mood=$mood, sessions=$sessions]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'mood'] = this.mood;
    if (this.sessions != null) {
      json[r'sessions'] = this.sessions;
    } else {
      json[r'sessions'] = null;
    }
    return json;
  }

  /// Returns a new [MusicUsageMoodsInner] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicUsageMoodsInner? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'mood'), 'Required key "MusicUsageMoodsInner[mood]" is missing from JSON.');
        assert(json[r'mood'] != null, 'Required key "MusicUsageMoodsInner[mood]" has a null value in JSON.');
        assert(json.containsKey(r'sessions'), 'Required key "MusicUsageMoodsInner[sessions]" is missing from JSON.');
        return true;
      }());

      return MusicUsageMoodsInner(
        mood: MusicMood.fromJson(json[r'mood'])!,
        sessions: mapValueOfType<int>(json, r'sessions'),
      );
    }
    return null;
  }

  static List<MusicUsageMoodsInner> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicUsageMoodsInner>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicUsageMoodsInner.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicUsageMoodsInner> mapFromJson(dynamic json) {
    final map = <String, MusicUsageMoodsInner>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicUsageMoodsInner.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicUsageMoodsInner-objects as value to a dart map
  static Map<String, List<MusicUsageMoodsInner>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicUsageMoodsInner>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicUsageMoodsInner.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'mood',
    'sessions',
  };
}

