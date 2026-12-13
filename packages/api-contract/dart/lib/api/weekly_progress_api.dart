//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


class WeeklyProgressApi {
  WeeklyProgressApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'GET /weekly-progress/history' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [int] weeks:
  Future<Response> getWeeklyProgressHistoryWithHttpInfo({ int? weeks, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/weekly-progress/history';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (weeks != null) {
      queryParams.addAll(_queryParams('', 'weeks', weeks));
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
  /// * [int] weeks:
  Future<WeeklyProgressHistory?> getWeeklyProgressHistory({ int? weeks, Future<void>? abortTrigger, }) async {
    final response = await getWeeklyProgressHistoryWithHttpInfo(weeks: weeks, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'WeeklyProgressHistory',) as WeeklyProgressHistory;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /weekly-progress/questions' operation and returns the [Response].
  Future<Response> getWeeklyProgressQuestionsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/weekly-progress/questions';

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

  Future<WeeklyProgressQuestions?> getWeeklyProgressQuestions({ Future<void>? abortTrigger, }) async {
    final response = await getWeeklyProgressQuestionsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'WeeklyProgressQuestions',) as WeeklyProgressQuestions;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /weekly-progress/status' operation and returns the [Response].
  Future<Response> getWeeklyProgressStatusWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/weekly-progress/status';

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

  Future<WeeklyProgressStatus?> getWeeklyProgressStatus({ Future<void>? abortTrigger, }) async {
    final response = await getWeeklyProgressStatusWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'WeeklyProgressStatus',) as WeeklyProgressStatus;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /me/reminders/weekly' operation and returns the [Response].
  Future<Response> getWeeklyReminderWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/reminders/weekly';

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

  Future<WeeklyReminder?> getWeeklyReminder({ Future<void>? abortTrigger, }) async {
    final response = await getWeeklyReminderWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'WeeklyReminder',) as WeeklyReminder;
    
    }
    return null;
  }

  /// Scored on the server only (never send scores). The safety follow-up is required when mood ≥ 2, overall = Poor (3), or total ≥ 10; \"yes\" opens Emergency Support (an emergency support event).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [WeeklyProgressSubmit] weeklyProgressSubmit (required):
  Future<Response> submitWeeklyProgressWithHttpInfo(WeeklyProgressSubmit weeklyProgressSubmit, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/weekly-progress';

    // ignore: prefer_final_locals
    Object? postBody = weeklyProgressSubmit;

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

  /// Scored on the server only (never send scores). The safety follow-up is required when mood ≥ 2, overall = Poor (3), or total ≥ 10; \"yes\" opens Emergency Support (an emergency support event).
  ///
  /// Parameters:
  ///
  /// * [WeeklyProgressSubmit] weeklyProgressSubmit (required):
  Future<WeeklyProgressResult?> submitWeeklyProgress(WeeklyProgressSubmit weeklyProgressSubmit, { Future<void>? abortTrigger, }) async {
    final response = await submitWeeklyProgressWithHttpInfo(weeklyProgressSubmit, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'WeeklyProgressResult',) as WeeklyProgressResult;
    
    }
    return null;
  }

  /// Performs an HTTP 'PUT /me/reminders/weekly' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [UpdateWeeklyReminderRequest] updateWeeklyReminderRequest (required):
  Future<Response> updateWeeklyReminderWithHttpInfo(UpdateWeeklyReminderRequest updateWeeklyReminderRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/reminders/weekly';

    // ignore: prefer_final_locals
    Object? postBody = updateWeeklyReminderRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'PUT',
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
  /// * [UpdateWeeklyReminderRequest] updateWeeklyReminderRequest (required):
  Future<WeeklyReminder?> updateWeeklyReminder(UpdateWeeklyReminderRequest updateWeeklyReminderRequest, { Future<void>? abortTrigger, }) async {
    final response = await updateWeeklyReminderWithHttpInfo(updateWeeklyReminderRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'WeeklyReminder',) as WeeklyReminder;
    
    }
    return null;
  }
}
