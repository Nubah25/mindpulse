//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


class CheckinsApi {
  CheckinsApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'GET /question-sets/{type}/active' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] type (required):
  Future<Response> getActiveQuestionSetWithHttpInfo(String type, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/question-sets/{type}/active'
      .replaceAll('{type}', type);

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
  /// * [String] type (required):
  Future<QuestionSet?> getActiveQuestionSet(String type, { Future<void>? abortTrigger, }) async {
    final response = await getActiveQuestionSetWithHttpInfo(type, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'QuestionSet',) as QuestionSet;
    
    }
    return null;
  }

  /// Old check-in endpoint, kept for one release. kind=daily → 410 Gone (the daily check-in was removed); kind=weekly → the five Weekly Progress questions (alias). Use /weekly-progress.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] kind (required):
  Future<Response> getNextCheckinWithHttpInfo(String kind, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/checkins/next';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

      queryParams.addAll(_queryParams('', 'kind', kind));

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

  /// Old check-in endpoint, kept for one release. kind=daily → 410 Gone (the daily check-in was removed); kind=weekly → the five Weekly Progress questions (alias). Use /weekly-progress.
  ///
  /// Parameters:
  ///
  /// * [String] kind (required):
  Future<CheckinNext?> getNextCheckin(String kind, { Future<void>? abortTrigger, }) async {
    final response = await getNextCheckinWithHttpInfo(kind, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'CheckinNext',) as CheckinNext;
    
    }
    return null;
  }

  /// Past records, including legacy daily and weekly check-ins (kept for history).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] kind:
  ///
  /// * [int] days:
  Future<Response> listCheckinsWithHttpInfo({ String? kind, int? days, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/checkins';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (kind != null) {
      queryParams.addAll(_queryParams('', 'kind', kind));
    }
    if (days != null) {
      queryParams.addAll(_queryParams('', 'days', days));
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

  /// Past records, including legacy daily and weekly check-ins (kept for history).
  ///
  /// Parameters:
  ///
  /// * [String] kind:
  ///
  /// * [int] days:
  Future<List<CheckinSummary>?> listCheckins({ String? kind, int? days, Future<void>? abortTrigger, }) async {
    final response = await listCheckinsWithHttpInfo(kind: kind, days: days, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<CheckinSummary>') as List)
        .cast<CheckinSummary>()
        .toList(growable: false);

    }
    return null;
  }

  /// Weekly Q5 > 0 returns an emergency supportEvent.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CheckinSubmit] checkinSubmit (required):
  Future<Response> submitCheckinWithHttpInfo(CheckinSubmit checkinSubmit, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/checkins';

    // ignore: prefer_final_locals
    Object? postBody = checkinSubmit;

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

  /// Weekly Q5 > 0 returns an emergency supportEvent.
  ///
  /// Parameters:
  ///
  /// * [CheckinSubmit] checkinSubmit (required):
  Future<CheckinResult?> submitCheckin(CheckinSubmit checkinSubmit, { Future<void>? abortTrigger, }) async {
    final response = await submitCheckinWithHttpInfo(checkinSubmit, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'CheckinResult',) as CheckinResult;
    
    }
    return null;
  }
}
