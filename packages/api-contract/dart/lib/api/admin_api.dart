//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


class AdminApi {
  AdminApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Anonymised aggregates. Any figure resting on fewer than 10 people is null.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [int] days:
  Future<Response> adminAnalyticsWithHttpInfo({ int? days, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/analytics';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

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

  /// Anonymised aggregates. Any figure resting on fewer than 10 people is null.
  ///
  /// Parameters:
  ///
  /// * [int] days:
  Future<Analytics?> adminAnalytics({ int? days, Future<void>? abortTrigger, }) async {
    final response = await adminAnalyticsWithHttpInfo(days: days, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'Analytics',) as Analytics;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /admin/audit-logs' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] entityType:
  ///
  /// * [String] action:
  ///
  /// * [DateTime] before:
  ///   Page cursor (nextBefore from the previous page)
  ///
  /// * [int] limit:
  Future<Response> adminAuditLogsWithHttpInfo({ String? entityType, String? action, DateTime? before, int? limit, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/audit-logs';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (entityType != null) {
      queryParams.addAll(_queryParams('', 'entityType', entityType));
    }
    if (action != null) {
      queryParams.addAll(_queryParams('', 'action', action));
    }
    if (before != null) {
      queryParams.addAll(_queryParams('', 'before', before));
    }
    if (limit != null) {
      queryParams.addAll(_queryParams('', 'limit', limit));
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
  /// * [String] entityType:
  ///
  /// * [String] action:
  ///
  /// * [DateTime] before:
  ///   Page cursor (nextBefore from the previous page)
  ///
  /// * [int] limit:
  Future<AuditLogPage?> adminAuditLogs({ String? entityType, String? action, DateTime? before, int? limit, Future<void>? abortTrigger, }) async {
    final response = await adminAuditLogsWithHttpInfo(entityType: entityType, action: action, before: before, limit: limit, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'AuditLogPage',) as AuditLogPage;
    
    }
    return null;
  }

  /// Performs an HTTP 'POST /admin/music/blocked' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [AdminBlockMusicRequest] adminBlockMusicRequest (required):
  Future<Response> adminBlockMusicWithHttpInfo(AdminBlockMusicRequest adminBlockMusicRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/music/blocked';

    // ignore: prefer_final_locals
    Object? postBody = adminBlockMusicRequest;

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
  /// * [AdminBlockMusicRequest] adminBlockMusicRequest (required):
  Future<MusicBlockedTrack?> adminBlockMusic(AdminBlockMusicRequest adminBlockMusicRequest, { Future<void>? abortTrigger, }) async {
    final response = await adminBlockMusicWithHttpInfo(adminBlockMusicRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MusicBlockedTrack',) as MusicBlockedTrack;
    
    }
    return null;
  }

  /// Check an SVG without saving it.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [AdminCheckMoodCanvasDesignRequest] adminCheckMoodCanvasDesignRequest (required):
  Future<Response> adminCheckMoodCanvasDesignWithHttpInfo(AdminCheckMoodCanvasDesignRequest adminCheckMoodCanvasDesignRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/mood-canvas/designs/check';

    // ignore: prefer_final_locals
    Object? postBody = adminCheckMoodCanvasDesignRequest;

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

  /// Check an SVG without saving it.
  ///
  /// Parameters:
  ///
  /// * [AdminCheckMoodCanvasDesignRequest] adminCheckMoodCanvasDesignRequest (required):
  Future<MoodCanvasSvgCheck?> adminCheckMoodCanvasDesign(AdminCheckMoodCanvasDesignRequest adminCheckMoodCanvasDesignRequest, { Future<void>? abortTrigger, }) async {
    final response = await adminCheckMoodCanvasDesignWithHttpInfo(adminCheckMoodCanvasDesignRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MoodCanvasSvgCheck',) as MoodCanvasSvgCheck;
    
    }
    return null;
  }

  /// Performs an HTTP 'POST /admin/crisis-keywords' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [CrisisKeywordInput] crisisKeywordInput (required):
  Future<Response> adminCreateCrisisKeywordWithHttpInfo(CrisisKeywordInput crisisKeywordInput, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/crisis-keywords';

    // ignore: prefer_final_locals
    Object? postBody = crisisKeywordInput;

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
  /// * [CrisisKeywordInput] crisisKeywordInput (required):
  Future<CrisisKeyword?> adminCreateCrisisKeyword(CrisisKeywordInput crisisKeywordInput, { Future<void>? abortTrigger, }) async {
    final response = await adminCreateCrisisKeywordWithHttpInfo(crisisKeywordInput, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'CrisisKeyword',) as CrisisKeyword;
    
    }
    return null;
  }

  /// Performs an HTTP 'POST /admin/helplines' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [HelplineInput] helplineInput (required):
  Future<Response> adminCreateHelplineWithHttpInfo(HelplineInput helplineInput, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/helplines';

    // ignore: prefer_final_locals
    Object? postBody = helplineInput;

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
  /// * [HelplineInput] helplineInput (required):
  Future<Helpline?> adminCreateHelpline(HelplineInput helplineInput, { Future<void>? abortTrigger, }) async {
    final response = await adminCreateHelplineWithHttpInfo(helplineInput, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'Helpline',) as Helpline;
    
    }
    return null;
  }

  /// Upload a design. The SVG must pass the check (closed paths with unique ids; nothing that runs code); the title and any words in it must not contain crisis keywords.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [MoodCanvasDesignInput] moodCanvasDesignInput (required):
  Future<Response> adminCreateMoodCanvasDesignWithHttpInfo(MoodCanvasDesignInput moodCanvasDesignInput, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/mood-canvas/designs';

    // ignore: prefer_final_locals
    Object? postBody = moodCanvasDesignInput;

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

  /// Upload a design. The SVG must pass the check (closed paths with unique ids; nothing that runs code); the title and any words in it must not contain crisis keywords.
  ///
  /// Parameters:
  ///
  /// * [MoodCanvasDesignInput] moodCanvasDesignInput (required):
  Future<MoodCanvasAdminDesign?> adminCreateMoodCanvasDesign(MoodCanvasDesignInput moodCanvasDesignInput, { Future<void>? abortTrigger, }) async {
    final response = await adminCreateMoodCanvasDesignWithHttpInfo(moodCanvasDesignInput, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MoodCanvasAdminDesign',) as MoodCanvasAdminDesign;
    
    }
    return null;
  }

  /// New version of the ACTIVE set with edited wording (question text, Bangla text, option labels). Keys, answer types, option values, order and safety items cannot change. The new version becomes active; past answers keep pointing at the old one. Audit-logged.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [QuestionSetVersionRequest] questionSetVersionRequest (required):
  Future<Response> adminCreateQuestionSetVersionWithHttpInfo(String id, QuestionSetVersionRequest questionSetVersionRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/question-sets/{id}/versions'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = questionSetVersionRequest;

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

  /// New version of the ACTIVE set with edited wording (question text, Bangla text, option labels). Keys, answer types, option values, order and safety items cannot change. The new version becomes active; past answers keep pointing at the old one. Audit-logged.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [QuestionSetVersionRequest] questionSetVersionRequest (required):
  Future<AdminCreateQuestionSetVersion201Response?> adminCreateQuestionSetVersion(String id, QuestionSetVersionRequest questionSetVersionRequest, { Future<void>? abortTrigger, }) async {
    final response = await adminCreateQuestionSetVersionWithHttpInfo(id, questionSetVersionRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'AdminCreateQuestionSetVersion201Response',) as AdminCreateQuestionSetVersion201Response;
    
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /admin/crisis-keywords/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> adminDeleteCrisisKeywordWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/crisis-keywords/{id}'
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

  /// Parameters:
  ///
  /// * [String] id (required):
  Future<void> adminDeleteCrisisKeyword(String id, { Future<void>? abortTrigger, }) async {
    final response = await adminDeleteCrisisKeywordWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'DELETE /admin/helplines/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> adminDeleteHelplineWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/helplines/{id}'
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

  /// Parameters:
  ///
  /// * [String] id (required):
  Future<void> adminDeleteHelpline(String id, { Future<void>? abortTrigger, }) async {
    final response = await adminDeleteHelplineWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Uploaded designs only; built-in ones can be switched off instead (400).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> adminDeleteMoodCanvasDesignWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/mood-canvas/designs/{id}'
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

  /// Uploaded designs only; built-in ones can be switched off instead (400).
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<void> adminDeleteMoodCanvasDesign(String id, { Future<void>? abortTrigger, }) async {
    final response = await adminDeleteMoodCanvasDesignWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Re-evaluate the ML risk model against this database's weekly check-ins (last 90 days).
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> adminEvaluateModelWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/model-reports/evaluate';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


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

  /// Re-evaluate the ML risk model against this database's weekly check-ins (last 90 days).
  Future<ModelReport?> adminEvaluateModel({ Future<void>? abortTrigger, }) async {
    final response = await adminEvaluateModelWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'ModelReport',) as ModelReport;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /admin/mood-canvas/designs/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> adminGetMoodCanvasDesignWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/mood-canvas/designs/{id}'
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
  Future<AdminGetMoodCanvasDesign200Response?> adminGetMoodCanvasDesign(String id, { Future<void>? abortTrigger, }) async {
    final response = await adminGetMoodCanvasDesignWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'AdminGetMoodCanvasDesign200Response',) as AdminGetMoodCanvasDesign200Response;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /admin/music/blocked' operation and returns the [Response].
  Future<Response> adminListBlockedMusicWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/music/blocked';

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

  Future<AdminListBlockedMusic200Response?> adminListBlockedMusic({ Future<void>? abortTrigger, }) async {
    final response = await adminListBlockedMusicWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'AdminListBlockedMusic200Response',) as AdminListBlockedMusic200Response;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /admin/crisis-keywords' operation and returns the [Response].
  Future<Response> adminListCrisisKeywordsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/crisis-keywords';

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

  Future<List<CrisisKeyword>?> adminListCrisisKeywords({ Future<void>? abortTrigger, }) async {
    final response = await adminListCrisisKeywordsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<CrisisKeyword>') as List)
        .cast<CrisisKeyword>()
        .toList(growable: false);

    }
    return null;
  }

  /// Performs an HTTP 'GET /admin/games' operation and returns the [Response].
  Future<Response> adminListGamesWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/games';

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

  Future<List<Game>?> adminListGames({ Future<void>? abortTrigger, }) async {
    final response = await adminListGamesWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<Game>') as List)
        .cast<Game>()
        .toList(growable: false);

    }
    return null;
  }

  /// Performs an HTTP 'GET /admin/helplines' operation and returns the [Response].
  Future<Response> adminListHelplinesWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/helplines';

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

  Future<List<Helpline>?> adminListHelplines({ Future<void>? abortTrigger, }) async {
    final response = await adminListHelplinesWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<Helpline>') as List)
        .cast<Helpline>()
        .toList(growable: false);

    }
    return null;
  }

  /// Performs an HTTP 'GET /admin/mood-canvas/designs' operation and returns the [Response].
  Future<Response> adminListMoodCanvasDesignsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/mood-canvas/designs';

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

  Future<List<MoodCanvasAdminDesign>?> adminListMoodCanvasDesigns({ Future<void>? abortTrigger, }) async {
    final response = await adminListMoodCanvasDesignsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<MoodCanvasAdminDesign>') as List)
        .cast<MoodCanvasAdminDesign>()
        .toList(growable: false);

    }
    return null;
  }

  /// Performs an HTTP 'GET /admin/music/categories' operation and returns the [Response].
  Future<Response> adminListMusicCategoriesWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/music/categories';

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

  Future<AdminListMusicCategories200Response?> adminListMusicCategories({ Future<void>? abortTrigger, }) async {
    final response = await adminListMusicCategoriesWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'AdminListMusicCategories200Response',) as AdminListMusicCategories200Response;
    
    }
    return null;
  }

  /// Every version of every question set, newest first within each type.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> adminListQuestionSetsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/question-sets';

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

  /// Every version of every question set, newest first within each type.
  Future<List<AdminQuestionSet>?> adminListQuestionSets({ Future<void>? abortTrigger, }) async {
    final response = await adminListQuestionSetsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<AdminQuestionSet>') as List)
        .cast<AdminQuestionSet>()
        .toList(growable: false);

    }
    return null;
  }

  /// Performs an HTTP 'GET /admin/model-reports' operation and returns the [Response].
  Future<Response> adminModelReportsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/model-reports';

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

  Future<ModelReports?> adminModelReports({ Future<void>? abortTrigger, }) async {
    final response = await adminModelReportsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'ModelReports',) as ModelReports;
    
    }
    return null;
  }

  /// Flagged content. Never includes the text; patients appear only as a pseudonym.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] status:
  Future<Response> adminModerationWithHttpInfo({ String? status, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/moderation';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (status != null) {
      queryParams.addAll(_queryParams('', 'status', status));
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

  /// Flagged content. Never includes the text; patients appear only as a pseudonym.
  ///
  /// Parameters:
  ///
  /// * [String] status:
  Future<List<ModerationFlag>?> adminModeration({ String? status, Future<void>? abortTrigger, }) async {
    final response = await adminModerationWithHttpInfo(status: status, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<ModerationFlag>') as List)
        .cast<ModerationFlag>()
        .toList(growable: false);

    }
    return null;
  }

  /// Performs an HTTP 'DELETE /admin/music/categories/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [MusicCategoryId] id (required):
  Future<Response> adminResetMusicCategoryWithHttpInfo(MusicCategoryId id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/music/categories/{id}'
      .replaceAll('{id}', id.toString());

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

  /// Parameters:
  ///
  /// * [MusicCategoryId] id (required):
  Future<void> adminResetMusicCategory(MusicCategoryId id, { Future<void>? abortTrigger, }) async {
    final response = await adminResetMusicCategoryWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'POST /admin/moderation/{id}/resolve' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [AdminResolveFlagRequest] adminResolveFlagRequest (required):
  Future<Response> adminResolveFlagWithHttpInfo(String id, AdminResolveFlagRequest adminResolveFlagRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/moderation/{id}/resolve'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = adminResolveFlagRequest;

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
  /// * [String] id (required):
  ///
  /// * [AdminResolveFlagRequest] adminResolveFlagRequest (required):
  Future<ModerationFlag?> adminResolveFlag(String id, AdminResolveFlagRequest adminResolveFlagRequest, { Future<void>? abortTrigger, }) async {
    final response = await adminResolveFlagWithHttpInfo(id, adminResolveFlagRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'ModerationFlag',) as ModerationFlag;
    
    }
    return null;
  }

  /// Shows one flagged item's text. Requires a reason; audit-logged.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [AdminRevealFlagRequest] adminRevealFlagRequest (required):
  Future<Response> adminRevealFlagWithHttpInfo(String id, AdminRevealFlagRequest adminRevealFlagRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/moderation/{id}/reveal'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = adminRevealFlagRequest;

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

  /// Shows one flagged item's text. Requires a reason; audit-logged.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [AdminRevealFlagRequest] adminRevealFlagRequest (required):
  Future<AdminRevealFlag200Response?> adminRevealFlag(String id, AdminRevealFlagRequest adminRevealFlagRequest, { Future<void>? abortTrigger, }) async {
    final response = await adminRevealFlagWithHttpInfo(id, adminRevealFlagRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'AdminRevealFlag200Response',) as AdminRevealFlag200Response;
    
    }
    return null;
  }

  /// Find songs to handpick for a category (the patients' search is for patients only).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] q (required):
  Future<Response> adminSearchMusicWithHttpInfo(String q, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/music/search';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

      queryParams.addAll(_queryParams('', 'q', q));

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

  /// Find songs to handpick for a category (the patients' search is for patients only).
  ///
  /// Parameters:
  ///
  /// * [String] q (required):
  Future<AdminSearchMusic200Response?> adminSearchMusic(String q, { Future<void>? abortTrigger, }) async {
    final response = await adminSearchMusicWithHttpInfo(q, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'AdminSearchMusic200Response',) as AdminSearchMusic200Response;
    
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /admin/music/blocked/{ref}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] ref (required):
  Future<Response> adminUnblockMusicWithHttpInfo(String ref, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/music/blocked/{ref}'
      .replaceAll('{ref}', ref);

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

  /// Parameters:
  ///
  /// * [String] ref (required):
  Future<void> adminUnblockMusic(String ref, { Future<void>? abortTrigger, }) async {
    final response = await adminUnblockMusicWithHttpInfo(ref, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'PUT /admin/crisis-keywords/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [CrisisKeywordInput] crisisKeywordInput (required):
  Future<Response> adminUpdateCrisisKeywordWithHttpInfo(String id, CrisisKeywordInput crisisKeywordInput, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/crisis-keywords/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = crisisKeywordInput;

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
  /// * [String] id (required):
  ///
  /// * [CrisisKeywordInput] crisisKeywordInput (required):
  Future<CrisisKeyword?> adminUpdateCrisisKeyword(String id, CrisisKeywordInput crisisKeywordInput, { Future<void>? abortTrigger, }) async {
    final response = await adminUpdateCrisisKeywordWithHttpInfo(id, crisisKeywordInput, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'CrisisKeyword',) as CrisisKeyword;
    
    }
    return null;
  }

  /// Must keep every existing top-level key with the same JSON type; lists cannot be emptied.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [AdminUpdateGameConfigRequest] adminUpdateGameConfigRequest (required):
  Future<Response> adminUpdateGameConfigWithHttpInfo(String id, AdminUpdateGameConfigRequest adminUpdateGameConfigRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/games/{id}/config'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = adminUpdateGameConfigRequest;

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

  /// Must keep every existing top-level key with the same JSON type; lists cannot be emptied.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [AdminUpdateGameConfigRequest] adminUpdateGameConfigRequest (required):
  Future<Game?> adminUpdateGameConfig(String id, AdminUpdateGameConfigRequest adminUpdateGameConfigRequest, { Future<void>? abortTrigger, }) async {
    final response = await adminUpdateGameConfigWithHttpInfo(id, adminUpdateGameConfigRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'Game',) as Game;
    
    }
    return null;
  }

  /// Performs an HTTP 'PUT /admin/helplines/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [HelplineInput] helplineInput (required):
  Future<Response> adminUpdateHelplineWithHttpInfo(String id, HelplineInput helplineInput, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/helplines/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = helplineInput;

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
  /// * [String] id (required):
  ///
  /// * [HelplineInput] helplineInput (required):
  Future<Helpline?> adminUpdateHelpline(String id, HelplineInput helplineInput, { Future<void>? abortTrigger, }) async {
    final response = await adminUpdateHelplineWithHttpInfo(id, helplineInput, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'Helpline',) as Helpline;
    
    }
    return null;
  }

  /// Performs an HTTP 'PATCH /admin/mood-canvas/designs/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [AdminUpdateMoodCanvasDesignRequest] adminUpdateMoodCanvasDesignRequest (required):
  Future<Response> adminUpdateMoodCanvasDesignWithHttpInfo(String id, AdminUpdateMoodCanvasDesignRequest adminUpdateMoodCanvasDesignRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/mood-canvas/designs/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = adminUpdateMoodCanvasDesignRequest;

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

  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [AdminUpdateMoodCanvasDesignRequest] adminUpdateMoodCanvasDesignRequest (required):
  Future<MoodCanvasAdminDesign?> adminUpdateMoodCanvasDesign(String id, AdminUpdateMoodCanvasDesignRequest adminUpdateMoodCanvasDesignRequest, { Future<void>? abortTrigger, }) async {
    final response = await adminUpdateMoodCanvasDesignWithHttpInfo(id, adminUpdateMoodCanvasDesignRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MoodCanvasAdminDesign',) as MoodCanvasAdminDesign;
    
    }
    return null;
  }

  /// Performs an HTTP 'PUT /admin/music/categories/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [MusicCategoryId] id (required):
  ///
  /// * [MusicCategoryConfig] musicCategoryConfig (required):
  Future<Response> adminUpdateMusicCategoryWithHttpInfo(MusicCategoryId id, MusicCategoryConfig musicCategoryConfig, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/music/categories/{id}'
      .replaceAll('{id}', id.toString());

    // ignore: prefer_final_locals
    Object? postBody = musicCategoryConfig;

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
  /// * [MusicCategoryId] id (required):
  ///
  /// * [MusicCategoryConfig] musicCategoryConfig (required):
  Future<void> adminUpdateMusicCategory(MusicCategoryId id, MusicCategoryConfig musicCategoryConfig, { Future<void>? abortTrigger, }) async {
    final response = await adminUpdateMusicCategoryWithHttpInfo(id, musicCategoryConfig, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Pharmacist reviewer only: in_review → approved. Prescription-only items are refused.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> approveMedicineWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/medicine-library/{id}/approve'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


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

  /// Pharmacist reviewer only: in_review → approved. Prescription-only items are refused.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<MedicineLibraryItem?> approveMedicine(String id, { Future<void>? abortTrigger, }) async {
    final response = await approveMedicineWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MedicineLibraryItem',) as MedicineLibraryItem;
    
    }
    return null;
  }

  /// Admin only; creates a draft.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [MedicineLibraryInput] medicineLibraryInput (required):
  Future<Response> createMedicineWithHttpInfo(MedicineLibraryInput medicineLibraryInput, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/medicine-library';

    // ignore: prefer_final_locals
    Object? postBody = medicineLibraryInput;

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

  /// Admin only; creates a draft.
  ///
  /// Parameters:
  ///
  /// * [MedicineLibraryInput] medicineLibraryInput (required):
  Future<MedicineLibraryItem?> createMedicine(MedicineLibraryInput medicineLibraryInput, { Future<void>? abortTrigger, }) async {
    final response = await createMedicineWithHttpInfo(medicineLibraryInput, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MedicineLibraryItem',) as MedicineLibraryItem;
    
    }
    return null;
  }

  /// Audit-logged.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> getPrescriptionFileWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/prescription-reviews/{id}/file'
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

  /// Audit-logged.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<MultipartFile?> getPrescriptionFile(String id, { Future<void>? abortTrigger, }) async {
    final response = await getPrescriptionFileWithHttpInfo(id, abortTrigger: abortTrigger,);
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

  /// Admins and pharmacist reviewers.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] status:
  Future<Response> listMedicineLibraryWithHttpInfo({ String? status, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/medicine-library';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (status != null) {
      queryParams.addAll(_queryParams('', 'status', status));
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

  /// Admins and pharmacist reviewers.
  ///
  /// Parameters:
  ///
  /// * [String] status:
  Future<List<MedicineLibraryItem>?> listMedicineLibrary({ String? status, Future<void>? abortTrigger, }) async {
    final response = await listMedicineLibraryWithHttpInfo(status: status, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<MedicineLibraryItem>') as List)
        .cast<MedicineLibraryItem>()
        .toList(growable: false);

    }
    return null;
  }

  /// Pharmacist reviewer only. First name, age, listed medicines and reminders — nothing else.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] status:
  Future<Response> listPrescriptionReviewsWithHttpInfo({ String? status, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/prescription-reviews';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (status != null) {
      queryParams.addAll(_queryParams('', 'status', status));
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

  /// Pharmacist reviewer only. First name, age, listed medicines and reminders — nothing else.
  ///
  /// Parameters:
  ///
  /// * [String] status:
  Future<List<PrescriptionReview>?> listPrescriptionReviews({ String? status, Future<void>? abortTrigger, }) async {
    final response = await listPrescriptionReviewsWithHttpInfo(status: status, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<PrescriptionReview>') as List)
        .cast<PrescriptionReview>()
        .toList(growable: false);

    }
    return null;
  }

  /// Admin only: retired → draft.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> redraftMedicineWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/medicine-library/{id}/redraft'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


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

  /// Admin only: retired → draft.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<MedicineLibraryItem?> redraftMedicine(String id, { Future<void>? abortTrigger, }) async {
    final response = await redraftMedicineWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MedicineLibraryItem',) as MedicineLibraryItem;
    
    }
    return null;
  }

  /// Admin or reviewer: hides the item from patients.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> retireMedicineWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/medicine-library/{id}/retire'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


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

  /// Admin or reviewer: hides the item from patients.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<MedicineLibraryItem?> retireMedicine(String id, { Future<void>? abortTrigger, }) async {
    final response = await retireMedicineWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MedicineLibraryItem',) as MedicineLibraryItem;
    
    }
    return null;
  }

  /// Pharmacist reviewer only: in_review → draft, with a note.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [ReturnMedicineRequest] returnMedicineRequest (required):
  Future<Response> returnMedicineWithHttpInfo(String id, ReturnMedicineRequest returnMedicineRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/medicine-library/{id}/return'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = returnMedicineRequest;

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

  /// Pharmacist reviewer only: in_review → draft, with a note.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [ReturnMedicineRequest] returnMedicineRequest (required):
  Future<MedicineLibraryItem?> returnMedicine(String id, ReturnMedicineRequest returnMedicineRequest, { Future<void>? abortTrigger, }) async {
    final response = await returnMedicineWithHttpInfo(id, returnMedicineRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MedicineLibraryItem',) as MedicineLibraryItem;
    
    }
    return null;
  }

  /// Performs an HTTP 'POST /admin/prescription-reviews/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [ReviewPrescriptionRequest] reviewPrescriptionRequest:
  Future<Response> reviewPrescriptionWithHttpInfo(String id, { ReviewPrescriptionRequest? reviewPrescriptionRequest, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/prescription-reviews/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = reviewPrescriptionRequest;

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
  /// * [String] id (required):
  ///
  /// * [ReviewPrescriptionRequest] reviewPrescriptionRequest:
  Future<ReviewPrescription200Response?> reviewPrescription(String id, { ReviewPrescriptionRequest? reviewPrescriptionRequest, Future<void>? abortTrigger, }) async {
    final response = await reviewPrescriptionWithHttpInfo(id, reviewPrescriptionRequest: reviewPrescriptionRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'ReviewPrescription200Response',) as ReviewPrescription200Response;
    
    }
    return null;
  }

  /// Admin only: draft → in_review.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> submitMedicineForReviewWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/medicine-library/{id}/submit-review'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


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

  /// Admin only: draft → in_review.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<MedicineLibraryItem?> submitMedicineForReview(String id, { Future<void>? abortTrigger, }) async {
    final response = await submitMedicineForReviewWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MedicineLibraryItem',) as MedicineLibraryItem;
    
    }
    return null;
  }

  /// Admin only; drafts only.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [MedicineLibraryInput] medicineLibraryInput (required):
  Future<Response> updateMedicineWithHttpInfo(String id, MedicineLibraryInput medicineLibraryInput, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/admin/medicine-library/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = medicineLibraryInput;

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

  /// Admin only; drafts only.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [MedicineLibraryInput] medicineLibraryInput (required):
  Future<MedicineLibraryItem?> updateMedicine(String id, MedicineLibraryInput medicineLibraryInput, { Future<void>? abortTrigger, }) async {
    final response = await updateMedicineWithHttpInfo(id, medicineLibraryInput, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MedicineLibraryItem',) as MedicineLibraryItem;
    
    }
    return null;
  }
}
