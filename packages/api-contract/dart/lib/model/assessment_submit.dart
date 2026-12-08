//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AssessmentSubmit {
  /// Returns a new [AssessmentSubmit] instance.
  AssessmentSubmit({
    this.source_,
    required this.phq9,
    required this.gad7,
  });

  AssessmentSubmitSource_Enum? source_;

  AssessmentPart phq9;

  AssessmentPart gad7;

  @override
  bool operator ==(Object other) => identical(this, other) || other is AssessmentSubmit &&
    other.source_ == source_ &&
    other.phq9 == phq9 &&
    other.gad7 == gad7;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (source_ == null ? 0 : source_!.hashCode) +
    (phq9.hashCode) +
    (gad7.hashCode);

  @override
  String toString() => 'AssessmentSubmit[source_=$source_, phq9=$phq9, gad7=$gad7]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.source_ != null) {
      json[r'source'] = this.source_;
    } else {
      json[r'source'] = null;
    }
      json[r'phq9'] = this.phq9;
      json[r'gad7'] = this.gad7;
    return json;
  }

  /// Returns a new [AssessmentSubmit] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AssessmentSubmit? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'phq9'), 'Required key "AssessmentSubmit[phq9]" is missing from JSON.');
        assert(json[r'phq9'] != null, 'Required key "AssessmentSubmit[phq9]" has a null value in JSON.');
        assert(json.containsKey(r'gad7'), 'Required key "AssessmentSubmit[gad7]" is missing from JSON.');
        assert(json[r'gad7'] != null, 'Required key "AssessmentSubmit[gad7]" has a null value in JSON.');
        return true;
      }());

      return AssessmentSubmit(
        source_: AssessmentSubmitSource_Enum.fromJson(json[r'source']),
        phq9: AssessmentPart.fromJson(json[r'phq9'])!,
        gad7: AssessmentPart.fromJson(json[r'gad7'])!,
      );
    }
    return null;
  }

  static List<AssessmentSubmit> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AssessmentSubmit>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AssessmentSubmit.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AssessmentSubmit> mapFromJson(dynamic json) {
    final map = <String, AssessmentSubmit>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AssessmentSubmit.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AssessmentSubmit-objects as value to a dart map
  static Map<String, List<AssessmentSubmit>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<AssessmentSubmit>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AssessmentSubmit.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'phq9',
    'gad7',
  };
}


enum AssessmentSubmitSource_Enum {
  mobile._(r'mobile'),
  web._(r'web'),
  ;

  /// Instantiate a new enum with the provided value.
  const AssessmentSubmitSource_Enum._(this._value);

  /// The underlying value of this enum member.
  final String _value;

  @override
  String toString() => _value;

  /// Encodes this enum as a value suitable for JSON.
  String toJson() => _value;

  /// Returns the instance of [AssessmentSubmitSource_Enum] that was successfully decoded
  /// from the passed [value] on success, null otherwise.
  static AssessmentSubmitSource_Enum? fromJson(dynamic value) => AssessmentSubmitSource_EnumTypeTransformer().decode(value);

  /// Returns a [List] containing instances of [AssessmentSubmitSource_Enum]
  /// that were successfully decoded from the passed [JSON][json].
  static List<AssessmentSubmitSource_Enum> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <AssessmentSubmitSource_Enum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AssessmentSubmitSource_Enum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [AssessmentSubmitSource_Enum] to String,
/// and [decode] dynamic data back to [AssessmentSubmitSource_Enum].
class AssessmentSubmitSource_EnumTypeTransformer {
  factory AssessmentSubmitSource_EnumTypeTransformer() => _instance ??= const AssessmentSubmitSource_EnumTypeTransformer._();

  const AssessmentSubmitSource_EnumTypeTransformer._();

  String encode(AssessmentSubmitSource_Enum data) => data._value;

  /// Returns the instance of [AssessmentSubmitSource_Enum] that was successfully decoded
  /// from the passed [data] value on success, null otherwise.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  AssessmentSubmitSource_Enum? decode(dynamic data, {bool allowNull = true}) {
    if (data is AssessmentSubmitSource_Enum) {
      return data;
    }
    if (data != null) {
      switch (data) {
        case r'mobile': return AssessmentSubmitSource_Enum.mobile;
        case r'web': return AssessmentSubmitSource_Enum.web;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// The singleton instance of this transformer.
  static AssessmentSubmitSource_EnumTypeTransformer? _instance;
}


