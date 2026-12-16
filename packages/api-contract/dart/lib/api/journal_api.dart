//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


class JournalApi {
  JournalApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /journal/text' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [CreateTextJournalRequest] createTextJournalRequest (required):
  Future<Response> createTextJournalWithHttpInfo(CreateTextJournalRequest createTextJournalRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/journal/text';

    // ignore: prefer_final_locals
    Object? postBody = createTextJournalRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [CreateTextJournalRequest] createTextJournalRequest (required):
  Future<JournalResult?> createTextJournal(CreateTextJournalRequest createTextJournalRequest, { Future<void>? abortTrigger, }) async {
    final response = await createTextJournalWithHttpInfo(createTextJournalRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'JournalResult',) as JournalResult;
    
    }
    return null;
  }

  /// Saves a voice note: the recording itself, kept byte for byte (never transcribed or analysed). Retrying with the same clientEntryId returns the saved entry (200) instead of making a second one. A JSON body (the old transcript upload) is refused with 410 update_app.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [MultipartFile] audio (required):
  ///   M4A/AAC (phones, Safari), WebM/Opus or Ogg/Opus (other browsers).
  ///
  /// * [String] clientEntryId (required):
  ///
  /// * [int] durationMs (required):
  ///
  /// * [DateTime] recordedAt (required):
  ///
  /// * [String] sha256 (required):
  ///   Hex SHA-256 of the audio file, checked on arrival.
  ///
  /// * [String] title:
  ///
  /// * [int] mood:
  ///
  /// * [String] waveform:
  ///   JSON array of up to 200 peaks between 0 and 1.
  ///
  /// * [String] source_:
  Future<Response> createVoiceJournalWithHttpInfo(MultipartFile audio, String clientEntryId, int durationMs, DateTime recordedAt, String sha256, { String? title, int? mood, String? waveform, String? source_, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/journal/voice';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['multipart/form-data'];

    bool hasFields = false;
    final mp = MultipartRequest('POST', Uri.parse(path));
    if (audio != null) {
      hasFields = true;
      mp.fields[r'audio'] = audio.field;
      mp.files.add(audio);
    }
    if (clientEntryId != null) {
      hasFields = true;
      mp.fields[r'clientEntryId'] = parameterToString(clientEntryId);
    }
    if (durationMs != null) {
      hasFields = true;
      mp.fields[r'durationMs'] = parameterToString(durationMs);
    }
    if (recordedAt != null) {
      hasFields = true;
      mp.fields[r'recordedAt'] = parameterToString(recordedAt);
    }
    if (sha256 != null) {
      hasFields = true;
      mp.fields[r'sha256'] = parameterToString(sha256);
    }
    if (title != null) {
      hasFields = true;
      mp.fields[r'title'] = parameterToString(title);
    }
    if (mood != null) {
      hasFields = true;
      mp.fields[r'mood'] = parameterToString(mood);
    }
    if (waveform != null) {
      hasFields = true;
      mp.fields[r'waveform'] = parameterToString(waveform);
    }
    if (source_ != null) {
      hasFields = true;
      mp.fields[r'source'] = parameterToString(source_);
    }
    if (hasFields) {
      postBody = mp;
    }

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Saves a voice note: the recording itself, kept byte for byte (never transcribed or analysed). Retrying with the same clientEntryId returns the saved entry (200) instead of making a second one. A JSON body (the old transcript upload) is refused with 410 update_app.
  ///
  /// Parameters:
  ///
  /// * [MultipartFile] audio (required):
  ///   M4A/AAC (phones, Safari), WebM/Opus or Ogg/Opus (other browsers).
  ///
  /// * [String] clientEntryId (required):
  ///
  /// * [int] durationMs (required):
  ///
  /// * [DateTime] recordedAt (required):
  ///
  /// * [String] sha256 (required):
  ///   Hex SHA-256 of the audio file, checked on arrival.
  ///
  /// * [String] title:
  ///
  /// * [int] mood:
  ///
  /// * [String] waveform:
  ///   JSON array of up to 200 peaks between 0 and 1.
  ///
  /// * [String] source_:
  Future<JournalResult?> createVoiceJournal(MultipartFile audio, String clientEntryId, int durationMs, DateTime recordedAt, String sha256, { String? title, int? mood, String? waveform, String? source_, Future<void>? abortTrigger, }) async {
    final response = await createVoiceJournalWithHttpInfo(audio, clientEntryId, durationMs, recordedAt, sha256, title: title, mood: mood, waveform: waveform, source_: source_, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'JournalResult',) as JournalResult;
    
    }
    return null;
  }

  /// Deletes the entry and every stored copy of its recording.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> deleteJournalWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/journal/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'DELETE',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Deletes the entry and every stored copy of its recording.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<void> deleteJournal(String id, { Future<void>? abortTrigger, }) async {
    final response = await deleteJournalWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// A private link to the recording that works for about 10 minutes. `original` downloads the file as recorded.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [String] variant:
  Future<Response> getJournalAudioUrlWithHttpInfo(String id, { String? variant, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/journal/{id}/audio-url'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (variant != null) {
      queryParams.addAll(_queryParams('', 'variant', variant));
    }

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// A private link to the recording that works for about 10 minutes. `original` downloads the file as recorded.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [String] variant:
  Future<GetJournalAudioUrl200Response?> getJournalAudioUrl(String id, { String? variant, Future<void>? abortTrigger, }) async {
    final response = await getJournalAudioUrlWithHttpInfo(id, variant: variant, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'GetJournalAudioUrl200Response',) as GetJournalAudioUrl200Response;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /journal/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> getJournalEntryWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/journal/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [String] id (required):
  Future<JournalEntry?> getJournalEntry(String id, { Future<void>? abortTrigger, }) async {
    final response = await getJournalEntryWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'JournalEntry',) as JournalEntry;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /journal/settings' operation and returns the [Response].
  Future<Response> getJournalSettingsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/journal/settings';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  Future<GetJournalSettings200Response?> getJournalSettings({ Future<void>? abortTrigger, }) async {
    final response = await getJournalSettingsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'GetJournalSettings200Response',) as GetJournalSettings200Response;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /journal' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [int] limit:
  ///
  /// * [String] type:
  ///
  /// * [String] cursor:
  ///   The id of the last entry already shown; returns the entries after it.
  Future<Response> listJournalWithHttpInfo({ int? limit, String? type, String? cursor, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/journal';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (limit != null) {
      queryParams.addAll(_queryParams('', 'limit', limit));
    }
    if (type != null) {
      queryParams.addAll(_queryParams('', 'type', type));
    }
    if (cursor != null) {
      queryParams.addAll(_queryParams('', 'cursor', cursor));
    }

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [int] limit:
  ///
  /// * [String] type:
  ///
  /// * [String] cursor:
  ///   The id of the last entry already shown; returns the entries after it.
  Future<List<JournalEntry>?> listJournal({ int? limit, String? type, String? cursor, Future<void>? abortTrigger, }) async {
    final response = await listJournalWithHttpInfo(limit: limit, type: type, cursor: cursor, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<JournalEntry>') as List)
        .cast<JournalEntry>()
        .toList(growable: false);

    }
    return null;
  }

  /// Streams a recording from a signed link (from /journal/{id}/audio-url). Supports Range requests (206) so players can seek. Cache-Control is private, no-store.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] token (required):
  ///
  /// * [String] download:
  Future<Response> streamJournalAudioWithHttpInfo(String token, { String? download, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/journal-audio/{token}'
      .replaceAll('{token}', token);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (download != null) {
      queryParams.addAll(_queryParams('', 'download', download));
    }

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Streams a recording from a signed link (from /journal/{id}/audio-url). Supports Range requests (206) so players can seek. Cache-Control is private, no-store.
  ///
  /// Parameters:
  ///
  /// * [String] token (required):
  ///
  /// * [String] download:
  Future<MultipartFile?> streamJournalAudio(String token, { String? download, Future<void>? abortTrigger, }) async {
    final response = await streamJournalAudioWithHttpInfo(token, download: download, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MultipartFile',) as MultipartFile;
    
    }
    return null;
  }

  /// A voice note's title and mood. The title is checked for crisis words.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [UpdateJournalEntryRequest] updateJournalEntryRequest (required):
  Future<Response> updateJournalEntryWithHttpInfo(String id, UpdateJournalEntryRequest updateJournalEntryRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/journal/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = updateJournalEntryRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'PATCH',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// A voice note's title and mood. The title is checked for crisis words.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [UpdateJournalEntryRequest] updateJournalEntryRequest (required):
  Future<JournalEntry?> updateJournalEntry(String id, UpdateJournalEntryRequest updateJournalEntryRequest, { Future<void>? abortTrigger, }) async {
    final response = await updateJournalEntryWithHttpInfo(id, updateJournalEntryRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'JournalEntry',) as JournalEntry;
    
    }
    return null;
  }
}
