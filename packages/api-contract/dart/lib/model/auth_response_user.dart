//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AuthResponseUser {
  /// Returns a new [AuthResponseUser] instance.
  AuthResponseUser({
    required this.id,
    required this.email,
    required this.role,
    required this.onboarded,
  });

  String id;

  String email;

  AuthResponseUserRoleEnum role;

  bool onboarded;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AuthResponseUser &&
    other.id == id &&
    other.email == email &&
    other.role == role &&
    other.onboarded == onboarded;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (id.hashCode) +
    (email.hashCode) +
    (role.hashCode) +
    (onboarded.hashCode);

  @override
  String toString() => 'AuthResponseUser[id=$id, email=$email, role=$role, onboarded=$onboarded]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'id'] = this.id;
      json[r'email'] = this.email;
      json[r'role'] = this.role;
      json[r'onboarded'] = this.onboarded;
    return json;
  }

  /// Returns a new [AuthResponseUser] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AuthResponseUser? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'), 'Required key "AuthResponseUser[id]" is missing from JSON.');
        assert(json[r'id'] != null, 'Required key "AuthResponseUser[id]" has a null value in JSON.');
        assert(json.containsKey(r'email'), 'Required key "AuthResponseUser[email]" is missing from JSON.');
        assert(json[r'email'] != null, 'Required key "AuthResponseUser[email]" has a null value in JSON.');
        assert(json.containsKey(r'role'), 'Required key "AuthResponseUser[role]" is missing from JSON.');
        assert(json[r'role'] != null, 'Required key "AuthResponseUser[role]" has a null value in JSON.');
        assert(json.containsKey(r'onboarded'), 'Required key "AuthResponseUser[onboarded]" is missing from JSON.');
        assert(json[r'onboarded'] != null, 'Required key "AuthResponseUser[onboarded]" has a null value in JSON.');
        return true;
      }());

      return AuthResponseUser(
        id: mapValueOfType<String>(json, r'id')!,
        email: mapValueOfType<String>(json, r'email')!,
        role: AuthResponseUserRoleEnum.fromJson(json[r'role'])!,
        onboarded: mapValueOfType<bool>(json, r'onboarded')!,
      );
    }
    return null;
  }

  static List<AuthResponseUser> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AuthResponseUser>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AuthResponseUser.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AuthResponseUser> mapFromJson(dynamic json) {
    final map = <String, AuthResponseUser>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AuthResponseUser.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AuthResponseUser-objects as value to a dart map
  static Map<String, List<AuthResponseUser>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AuthResponseUser>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AuthResponseUser.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'email',
    'role',
    'onboarded',
  };
}


enum AuthResponseUserRoleEnum {
  patient._(r'patient'),
  admin._(r'admin'),
  pharmacistReviewer._(r'pharmacist_reviewer'),
  ;

  /// Instantiate a new enum with the provided value.
  const AuthResponseUserRoleEnum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [AuthResponseUserRoleEnum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static AuthResponseUserRoleEnum? fromJson(dynamic value) => AuthResponseUserRoleEnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [AuthResponseUserRoleEnum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<AuthResponseUserRoleEnum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AuthResponseUserRoleEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AuthResponseUserRoleEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [AuthResponseUserRoleEnum] to String,
/// and [decode] dynamic data back to [AuthResponseUserRoleEnum].
class AuthResponseUserRoleEnumTypeTransformer {
  factory AuthResponseUserRoleEnumTypeTransformer() => _instance ??= const AuthResponseUserRoleEnumTypeTransformer._();

  const AuthResponseUserRoleEnumTypeTransformer._();

  String encode(AuthResponseUserRoleEnum data) => data._value;

  /// Returns the instance of [AuthResponseUserRoleEnum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  AuthResponseUserRoleEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data is AuthResponseUserRoleEnum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'patient': return AuthResponseUserRoleEnum.patient;
        case r'admin': return AuthResponseUserRoleEnum.admin;
        case r'pharmacist_reviewer': return AuthResponseUserRoleEnum.pharmacistReviewer;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static AuthResponseUserRoleEnumTypeTransformer? _instance;
}


