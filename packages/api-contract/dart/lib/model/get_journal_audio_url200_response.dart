//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GetJournalAudioUrl200Response {
  /// Returns a new [GetJournalAudioUrl200Response] instance.
  GetJournalAudioUrl200Response({
    required this.url,
    required this.mimeType,
    required this.expiresAt,
  });

  String url;

  String mimeType;

  DateTime expiresAt;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GetJournalAudioUrl200Response &&
    other.url == url &&
    other.mimeType == mimeType &&
    other.expiresAt == expiresAt;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (url.hashCode) +
    (mimeType.hashCode) +
    (expiresAt.hashCode);

  @override
  String toString() => 'GetJournalAudioUrl200Response[url=$url, mimeType=$mimeType, expiresAt=$expiresAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
      json[r'url'] = this.url;
      json[r'mimeType'] = this.mimeType;
      json[r'expiresAt'] = this.expiresAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [GetJournalAudioUrl200Response] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GetJournalAudioUrl200Response? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'url'), 'Required key "GetJournalAudioUrl200Response[url]" is missing from JSON.');
        assert(json[r'url'] != null, 'Required key "GetJournalAudioUrl200Response[url]" has a null value in JSON.');
        assert(json.containsKey(r'mimeType'), 'Required key "GetJournalAudioUrl200Response[mimeType]" is missing from JSON.');
        assert(json[r'mimeType'] != null, 'Required key "GetJournalAudioUrl200Response[mimeType]" has a null value in JSON.');
        assert(json.containsKey(r'expiresAt'), 'Required key "GetJournalAudioUrl200Response[expiresAt]" is missing from JSON.');
        assert(json[r'expiresAt'] != null, 'Required key "GetJournalAudioUrl200Response[expiresAt]" has a null value in JSON.');
        return true;
      }());

      return GetJournalAudioUrl200Response(
        url: mapValueOfType<String>(json, r'url')!,
        mimeType: mapValueOfType<String>(json, r'mimeType')!,
        expiresAt: mapDateTime(json, r'expiresAt', r'')!,
      );
    }
    return null;
  }

  static List<GetJournalAudioUrl200Response> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <GetJournalAudioUrl200Response>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GetJournalAudioUrl200Response.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GetJournalAudioUrl200Response> mapFromJson(dynamic json) {
    final map = <String, GetJournalAudioUrl200Response>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GetJournalAudioUrl200Response.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GetJournalAudioUrl200Response-objects as value to a dart map
  static Map<String, List<GetJournalAudioUrl200Response>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<GetJournalAudioUrl200Response>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GetJournalAudioUrl200Response.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'url',
    'mimeType',
    'expiresAt',
  };
}

