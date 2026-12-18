//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicCategoryConfig {
  /// Returns a new [MusicCategoryConfig] instance.
  MusicCategoryConfig({
    required this.enabled,
    required this.audius,
    required this.jamendo,
    this.pinned = const [],
    this.excludeMoods = const [],
    required this.noExplicit,
    required this.preferInstrumental,
    this.minDurationSec,
  });

  bool enabled;

  MusicCategoryConfigAudius audius;

  MusicCategoryConfigJamendo jamendo;

  /// Songs the team picked by hand (\"audius:D7KyD\"), shown first, in this order
  List<String> pinned;

  List<String> excludeMoods;

  bool noExplicit;

  bool preferInstrumental;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  int? minDurationSec;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicCategoryConfig &&
    other.enabled == enabled &&
    other.audius == audius &&
    other.jamendo == jamendo &&
    _deepEquality.equals(other.pinned, pinned) &&
    _deepEquality.equals(other.excludeMoods, excludeMoods) &&
    other.noExplicit == noExplicit &&
    other.preferInstrumental == preferInstrumental &&
    other.minDurationSec == minDurationSec;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (enabled.hashCode) +
    (audius.hashCode) +
    (jamendo.hashCode) +
    (pinned.hashCode) +
    (excludeMoods.hashCode) +
    (noExplicit.hashCode) +
    (preferInstrumental.hashCode) +
    (minDurationSec == null ? 0 : minDurationSec!.hashCode);

  @override
  String toString() => 'MusicCategoryConfig[enabled=$enabled, audius=$audius, jamendo=$jamendo, pinned=$pinned, excludeMoods=$excludeMoods, noExplicit=$noExplicit, preferInstrumental=$preferInstrumental, minDurationSec=$minDurationSec]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'enabled'] = this.enabled;
      json[r'audius'] = this.audius;
      json[r'jamendo'] = this.jamendo;
      json[r'pinned'] = this.pinned;
      json[r'excludeMoods'] = this.excludeMoods;
      json[r'noExplicit'] = this.noExplicit;
      json[r'preferInstrumental'] = this.preferInstrumental;
    if (this.minDurationSec != null) {
      json[r'minDurationSec'] = this.minDurationSec;
    } else {
      json[r'minDurationSec'] = null;
    }
    return json;
  }

  /// Returns a new [MusicCategoryConfig] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicCategoryConfig? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'enabled'), 'Required key "MusicCategoryConfig[enabled]" is missing from JSON.');
        assert(json[r'enabled'] != null, 'Required key "MusicCategoryConfig[enabled]" has a null value in JSON.');
        assert(json.containsKey(r'audius'), 'Required key "MusicCategoryConfig[audius]" is missing from JSON.');
        assert(json[r'audius'] != null, 'Required key "MusicCategoryConfig[audius]" has a null value in JSON.');
        assert(json.containsKey(r'jamendo'), 'Required key "MusicCategoryConfig[jamendo]" is missing from JSON.');
        assert(json[r'jamendo'] != null, 'Required key "MusicCategoryConfig[jamendo]" has a null value in JSON.');
        assert(json.containsKey(r'excludeMoods'), 'Required key "MusicCategoryConfig[excludeMoods]" is missing from JSON.');
        assert(json[r'excludeMoods'] != null, 'Required key "MusicCategoryConfig[excludeMoods]" has a null value in JSON.');
        assert(json.containsKey(r'noExplicit'), 'Required key "MusicCategoryConfig[noExplicit]" is missing from JSON.');
        assert(json[r'noExplicit'] != null, 'Required key "MusicCategoryConfig[noExplicit]" has a null value in JSON.');
        assert(json.containsKey(r'preferInstrumental'), 'Required key "MusicCategoryConfig[preferInstrumental]" is missing from JSON.');
        assert(json[r'preferInstrumental'] != null, 'Required key "MusicCategoryConfig[preferInstrumental]" has a null value in JSON.');
        return true;
      }());

      return MusicCategoryConfig(
        enabled: mapValueOfType<bool>(json, r'enabled')!,
        audius: MusicCategoryConfigAudius.fromJson(json[r'audius'])!,
        jamendo: MusicCategoryConfigJamendo.fromJson(json[r'jamendo'])!,
        pinned: json[r'pinned'] is Iterable
            ? (json[r'pinned'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        excludeMoods: json[r'excludeMoods'] is Iterable
            ? (json[r'excludeMoods'] as Iterable).cast<String>().toList(growable: false)
            : const [],
        noExplicit: mapValueOfType<bool>(json, r'noExplicit')!,
        preferInstrumental: mapValueOfType<bool>(json, r'preferInstrumental')!,
        minDurationSec: mapValueOfType<int>(json, r'minDurationSec'),
      );
    }
    return null;
  }

  static List<MusicCategoryConfig> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicCategoryConfig>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicCategoryConfig.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicCategoryConfig> mapFromJson(dynamic json) {
    final map = <String, MusicCategoryConfig>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicCategoryConfig.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicCategoryConfig-objects as value to a dart map
  static Map<String, List<MusicCategoryConfig>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicCategoryConfig>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicCategoryConfig.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'enabled',
    'audius',
    'jamendo',
    'excludeMoods',
    'noExplicit',
    'preferInstrumental',
  };
}

