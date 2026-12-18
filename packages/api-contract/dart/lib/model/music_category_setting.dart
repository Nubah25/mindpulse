//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicCategorySetting {
  /// Returns a new [MusicCategorySetting] instance.
  MusicCategorySetting({
    required this.id,
    required this.config,
    required this.changed,
    required this.default_,
    this.pinnedTracks = const [],
  });

  MusicCategoryId id;

  MusicCategoryConfig config;

  bool changed;

  MusicCategoryConfig default_;

  /// The handpicked songs with their names (available false = gone, or its source can't be reached now)
  List<MusicCategorySettingPinnedTracksInner> pinnedTracks;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicCategorySetting &&
    other.id == id &&
    other.config == config &&
    other.changed == changed &&
    other.default_ == default_ &&
    _deepEquality.equals(other.pinnedTracks, pinnedTracks);

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (config.hashCode) +
    (changed.hashCode) +
    (default_.hashCode) +
    (pinnedTracks.hashCode);

  @override
  String toString() => 'MusicCategorySetting[id=$id, config=$config, changed=$changed, default_=$default_, pinnedTracks=$pinnedTracks]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'config'] = this.config;
      json[r'changed'] = this.changed;
      json[r'default'] = this.default_;
      json[r'pinnedTracks'] = this.pinnedTracks;
    return json;
  }

  /// Returns a new [MusicCategorySetting] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicCategorySetting? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "MusicCategorySetting[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "MusicCategorySetting[id]" has a null value in JSON.');
        assert(json.containsKey(r'config'), 'Required key "MusicCategorySetting[config]" is missing from JSON.');
        assert(json[r'config'] != null, 'Required key "MusicCategorySetting[config]" has a null value in JSON.');
        assert(json.containsKey(r'changed'), 'Required key "MusicCategorySetting[changed]" is missing from JSON.');
        assert(json[r'changed'] != null, 'Required key "MusicCategorySetting[changed]" has a null value in JSON.');
        assert(json.containsKey(r'default'), 'Required key "MusicCategorySetting[default]" is missing from JSON.');
        assert(json[r'default'] != null, 'Required key "MusicCategorySetting[default]" has a null value in JSON.');
        return true;
      }());

      return MusicCategorySetting(
        id: MusicCategoryId.fromJson(json[r'id'])!,
        config: MusicCategoryConfig.fromJson(json[r'config'])!,
        changed: mapValueOfType<bool>(json, r'changed')!,
        default_: MusicCategoryConfig.fromJson(json[r'default'])!,
        pinnedTracks: MusicCategorySettingPinnedTracksInner.listFromJson(json[r'pinnedTracks']),
      );
    }
    return null;
  }

  static List<MusicCategorySetting> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicCategorySetting>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicCategorySetting.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicCategorySetting> mapFromJson(dynamic json) {
    final map = <String, MusicCategorySetting>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicCategorySetting.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicCategorySetting-objects as value to a dart map
  static Map<String, List<MusicCategorySetting>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicCategorySetting>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicCategorySetting.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'config',
    'changed',
    'default',
  };
}

