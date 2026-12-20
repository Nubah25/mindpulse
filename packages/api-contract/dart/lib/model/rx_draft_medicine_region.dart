//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RxDraftMedicineRegion {
  /// Returns a new [RxDraftMedicineRegion] instance.
  RxDraftMedicineRegion({
    required this.page,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  int page;

  num x;

  num y;

  num w;

  num h;

  @override
  bool operator ==(Object other) => identical(this, other) || other is RxDraftMedicineRegion &&
    other.page == page &&
    other.x == x &&
    other.y == y &&
    other.w == w &&
    other.h == h;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (page.hashCode) +
    (x.hashCode) +
    (y.hashCode) +
    (w.hashCode) +
    (h.hashCode);

  @override
  String toString() => 'RxDraftMedicineRegion[page=$page, x=$x, y=$y, w=$w, h=$h]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'page'] = this.page;
      json[r'x'] = this.x;
      json[r'y'] = this.y;
      json[r'w'] = this.w;
      json[r'h'] = this.h;
    return json;
  }

  /// Returns a new [RxDraftMedicineRegion] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RxDraftMedicineRegion? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'page'), 'Required key "RxDraftMedicineRegion[page]" is missing from JSON.');
        assert(json[r'page'] != null, 'Required key "RxDraftMedicineRegion[page]" has a null value in JSON.');
        assert(json.containsKey(r'x'), 'Required key "RxDraftMedicineRegion[x]" is missing from JSON.');
        assert(json[r'x'] != null, 'Required key "RxDraftMedicineRegion[x]" has a null value in JSON.');
        assert(json.containsKey(r'y'), 'Required key "RxDraftMedicineRegion[y]" is missing from JSON.');
        assert(json[r'y'] != null, 'Required key "RxDraftMedicineRegion[y]" has a null value in JSON.');
        assert(json.containsKey(r'w'), 'Required key "RxDraftMedicineRegion[w]" is missing from JSON.');
        assert(json[r'w'] != null, 'Required key "RxDraftMedicineRegion[w]" has a null value in JSON.');
        assert(json.containsKey(r'h'), 'Required key "RxDraftMedicineRegion[h]" is missing from JSON.');
        assert(json[r'h'] != null, 'Required key "RxDraftMedicineRegion[h]" has a null value in JSON.');
        return true;
      }());

      return RxDraftMedicineRegion(
        page: mapValueOfType<int>(json, r'page')!,
        x: num.parse('${json[r'x']}'),
        y: num.parse('${json[r'y']}'),
        w: num.parse('${json[r'w']}'),
        h: num.parse('${json[r'h']}'),
      );
    }
    return null;
  }

  static List<RxDraftMedicineRegion> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <RxDraftMedicineRegion>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RxDraftMedicineRegion.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RxDraftMedicineRegion> mapFromJson(dynamic json) {
    final map = <String, RxDraftMedicineRegion>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RxDraftMedicineRegion.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RxDraftMedicineRegion-objects as value to a dart map
  static Map<String, List<RxDraftMedicineRegion>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<RxDraftMedicineRegion>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RxDraftMedicineRegion.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'page',
    'x',
    'y',
    'w',
    'h',
  };
}

