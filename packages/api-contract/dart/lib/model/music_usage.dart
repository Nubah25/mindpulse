//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicUsage {
  /// Returns a new [MusicUsage] instance.
  MusicUsage({
    required this.sessions,
    this.moods = const [],
    required this.improvedRate,
    required this.fallbackRate,
  });

  int sessions;

  List<MusicUsageMoodsInner> moods;

  /// Share of answered sessions where the mood after was better
  num? improvedRate;

  num fallbackRate;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicUsage &&
    other.sessions == sessions &&
    _deepEquality.equals(other.moods, moods) &&
    other.improvedRate == improvedRate &&
    other.fallbackRate == fallbackRate;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (sessions.hashCode) +
    (moods.hashCode) +
    (improvedRate == null ? 0 : improvedRate!.hashCode) +
    (fallbackRate.hashCode);

  @override
  String toString() => 'MusicUsage[sessions=$sessions, moods=$moods, improvedRate=$improvedRate, fallbackRate=$fallbackRate]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'sessions'] = this.sessions;
      json[r'moods'] = this.moods;
    if (this.improvedRate != null) {
      json[r'improvedRate'] = this.improvedRate;
    } else {
      json[r'improvedRate'] = null;
    }
      json[r'fallbackRate'] = this.fallbackRate;
    return json;
  }

  /// Returns a new [MusicUsage] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicUsage? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'sessions'), 'Required key "MusicUsage[sessions]" is missing from JSON.');
        assert(json[r'sessions'] != null, 'Required key "MusicUsage[sessions]" has a null value in JSON.');
        assert(json.containsKey(r'moods'), 'Required key "MusicUsage[moods]" is missing from JSON.');
        assert(json[r'moods'] != null, 'Required key "MusicUsage[moods]" has a null value in JSON.');
        assert(json.containsKey(r'improvedRate'), 'Required key "MusicUsage[improvedRate]" is missing from JSON.');
        assert(json.containsKey(r'fallbackRate'), 'Required key "MusicUsage[fallbackRate]" is missing from JSON.');
        assert(json[r'fallbackRate'] != null, 'Required key "MusicUsage[fallbackRate]" has a null value in JSON.');
        return true;
      }());

      return MusicUsage(
        sessions: mapValueOfType<int>(json, r'sessions')!,
        moods: MusicUsageMoodsInner.listFromJson(json[r'moods']),
        improvedRate: json[r'improvedRate'] == null
            ? null
            : num.parse('${json[r'improvedRate']}'),
        fallbackRate: num.parse('${json[r'fallbackRate']}'),
      );
    }
    return null;
  }

  static List<MusicUsage> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicUsage>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicUsage.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicUsage> mapFromJson(dynamic json) {
    final map = <String, MusicUsage>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicUsage.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicUsage-objects as value to a dart map
  static Map<String, List<MusicUsage>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicUsage>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicUsage.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'sessions',
    'moods',
    'improvedRate',
    'fallbackRate',
  };
}

