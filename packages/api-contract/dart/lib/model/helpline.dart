//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Helpline {
  /// Returns a new [Helpline] instance.
  Helpline({
    required this.id,
    required this.country,
    required this.name,
    required this.phone,
    required this.hours,
    required this.isActive,
    required this.verified,
  });

  String id;

  String country;

  String name;

  String phone;

  String hours;

  bool isActive;

  bool verified;

  @override
  bool operator ==(Object other) => identical(this, other) || other is Helpline &&
    other.id == id &&
    other.country == country &&
    other.name == name &&
    other.phone == phone &&
    other.hours == hours &&
    other.isActive == isActive &&
    other.verified == verified;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (country.hashCode) +
    (name.hashCode) +
    (phone.hashCode) +
    (hours.hashCode) +
    (isActive.hashCode) +
    (verified.hashCode);

  @override
  String toString() => 'Helpline[id=$id, country=$country, name=$name, phone=$phone, hours=$hours, isActive=$isActive, verified=$verified]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'country'] = this.country;
      json[r'name'] = this.name;
      json[r'phone'] = this.phone;
      json[r'hours'] = this.hours;
      json[r'isActive'] = this.isActive;
      json[r'verified'] = this.verified;
    return json;
  }

  /// Returns a new [Helpline] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Helpline? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "Helpline[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "Helpline[id]" has a null value in JSON.');
        assert(json.containsKey(r'country'), 'Required key "Helpline[country]" is missing from JSON.');
        assert(json[r'country'] != null, 'Required key "Helpline[country]" has a null value in JSON.');
        assert(json.containsKey(r'name'), 'Required key "Helpline[name]" is missing from JSON.');
        assert(json[r'name'] != null, 'Required key "Helpline[name]" has a null value in JSON.');
        assert(json.containsKey(r'phone'), 'Required key "Helpline[phone]" is missing from JSON.');
        assert(json[r'phone'] != null, 'Required key "Helpline[phone]" has a null value in JSON.');
        assert(json.containsKey(r'hours'), 'Required key "Helpline[hours]" is missing from JSON.');
        assert(json[r'hours'] != null, 'Required key "Helpline[hours]" has a null value in JSON.');
        assert(json.containsKey(r'isActive'), 'Required key "Helpline[isActive]" is missing from JSON.');
        assert(json[r'isActive'] != null, 'Required key "Helpline[isActive]" has a null value in JSON.');
        assert(json.containsKey(r'verified'), 'Required key "Helpline[verified]" is missing from JSON.');
        assert(json[r'verified'] != null, 'Required key "Helpline[verified]" has a null value in JSON.');
        return true;
      }());

      return Helpline(
        id: mapValueOfType<String>(json, r'id')!,
        country: mapValueOfType<String>(json, r'country')!,
        name: mapValueOfType<String>(json, r'name')!,
        phone: mapValueOfType<String>(json, r'phone')!,
        hours: mapValueOfType<String>(json, r'hours')!,
        isActive: mapValueOfType<bool>(json, r'isActive')!,
        verified: mapValueOfType<bool>(json, r'verified')!,
      );
    }
    return null;
  }

  static List<Helpline> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <Helpline>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Helpline.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Helpline> mapFromJson(dynamic json) {
    final map = <String, Helpline>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Helpline.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Helpline-objects as value to a dart map
  static Map<String, List<Helpline>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<Helpline>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Helpline.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'country',
    'name',
    'phone',
    'hours',
    'isActive',
    'verified',
  };
}

