//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MusicMoods {
  /// Returns a new [MusicMoods] instance.
  MusicMoods({
    this.moods = const [],
    required this.suggested,
    this.suggestedFrom,
    required this.catalogue,
  });

  List<MusicMoodsMoodsInner> moods;

  MusicMood? suggested;

  /// Where the suggestion came from — the last mood picked in Music (within 14 days).
  MusicMoodsSuggestedFromEnum? suggestedFrom;

  MusicMoodsCatalogueEnum catalogue;

  @override
  bool operator ==(Object other) => identical(this, other) || other is MusicMoods &&
    _deepEquality.equals(other.moods, moods) &&
    other.suggested == suggested &&
    other.suggestedFrom == suggestedFrom &&
    other.catalogue == catalogue;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (moods.hashCode) +
    (suggested == null ? 0 : suggested!.hashCode) +
    (suggestedFrom == null ? 0 : suggestedFrom!.hashCode) +
    (catalogue.hashCode);

  @override
  String toString() => 'MusicMoods[moods=$moods, suggested=$suggested, suggestedFrom=$suggestedFrom, catalogue=$catalogue]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'moods'] = this.moods;
    if (this.suggested != null) {
      json[r'suggested'] = this.suggested;
    } else {
      json[r'suggested'] = null;
    }
    if (this.suggestedFrom != null) {
      json[r'suggestedFrom'] = this.suggestedFrom;
    } else {
      json[r'suggestedFrom'] = null;
    }
      json[r'catalogue'] = this.catalogue;
    return json;
  }

  /// Returns a new [MusicMoods] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MusicMoods? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'moods'), 'Required key "MusicMoods[moods]" is missing from JSON.');
        assert(json[r'moods'] != null, 'Required key "MusicMoods[moods]" has a null value in JSON.');
        assert(json.containsKey(r'suggested'), 'Required key "MusicMoods[suggested]" is missing from JSON.');
        assert(json.containsKey(r'catalogue'), 'Required key "MusicMoods[catalogue]" is missing from JSON.');
        assert(json[r'catalogue'] != null, 'Required key "MusicMoods[catalogue]" has a null value in JSON.');
        return true;
      }());

      return MusicMoods(
        moods: MusicMoodsMoodsInner.listFromJson(json[r'moods']),
        suggested: MusicMood.fromJson(json[r'suggested']),
        suggestedFrom: MusicMoodsSuggestedFromEnum.fromJson(json[r'suggestedFrom']),
        catalogue: MusicMoodsCatalogueEnum.fromJson(json[r'catalogue'])!,
      );
    }
    return null;
  }

  static List<MusicMoods> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicMoods>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicMoods.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MusicMoods> mapFromJson(dynamic json) {
    final map = <String, MusicMoods>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MusicMoods.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MusicMoods-objects as value to a dart map
  static Map<String, List<MusicMoods>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<MusicMoods>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MusicMoods.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'moods',
    'suggested',
    'catalogue',
  };
}

/// Where the suggestion came from — the last mood picked in Music (within 14 days).
enum MusicMoodsSuggestedFromEnum {
  lastPick._(r'last_pick'),
  ;

  /// Instantiate a new enum with the provided value.
  const MusicMoodsSuggestedFromEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [MusicMoodsSuggestedFromEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static MusicMoodsSuggestedFromEnum? fromJson(dynamic value) => MusicMoodsSuggestedFromEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [MusicMoodsSuggestedFromEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<MusicMoodsSuggestedFromEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicMoodsSuggestedFromEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicMoodsSuggestedFromEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [MusicMoodsSuggestedFromEnum] to String,
/// and [decode] dynamic data back to [MusicMoodsSuggestedFromEnum].
class MusicMoodsSuggestedFromEnumTypeTransformer {
  factory MusicMoodsSuggestedFromEnumTypeTransformer() => _instance ??= const MusicMoodsSuggestedFromEnumTypeTransformer._();

  const MusicMoodsSuggestedFromEnumTypeTransformer._();

  String encode(MusicMoodsSuggestedFromEnum data) => data._value;

  /// Returns the instance of [MusicMoodsSuggestedFromEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  MusicMoodsSuggestedFromEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is MusicMoodsSuggestedFromEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'last_pick': return MusicMoodsSuggestedFromEnum.lastPick;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static MusicMoodsSuggestedFromEnumTypeTransformer? _instance;
}



enum MusicMoodsCatalogueEnum {
  jamendo._(r'jamendo'),
  bundled._(r'bundled'),
  ;

  /// Instantiate a new enum with the provided value.
  const MusicMoodsCatalogueEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [MusicMoodsCatalogueEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static MusicMoodsCatalogueEnum? fromJson(dynamic value) => MusicMoodsCatalogueEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [MusicMoodsCatalogueEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<MusicMoodsCatalogueEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <MusicMoodsCatalogueEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MusicMoodsCatalogueEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [MusicMoodsCatalogueEnum] to String,
/// and [decode] dynamic data back to [MusicMoodsCatalogueEnum].
class MusicMoodsCatalogueEnumTypeTransformer {
  factory MusicMoodsCatalogueEnumTypeTransformer() => _instance ??= const MusicMoodsCatalogueEnumTypeTransformer._();

  const MusicMoodsCatalogueEnumTypeTransformer._();

  String encode(MusicMoodsCatalogueEnum data) => data._value;

  /// Returns the instance of [MusicMoodsCatalogueEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  MusicMoodsCatalogueEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is MusicMoodsCatalogueEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'jamendo': return MusicMoodsCatalogueEnum.jamendo;
        case r'bundled': return MusicMoodsCatalogueEnum.bundled;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static MusicMoodsCatalogueEnumTypeTransformer? _instance;
}


