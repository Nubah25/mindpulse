//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


class GamesApi {
  GamesApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /games/{id}/sessions' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [GameSessionInput] gameSessionInput (required):
  Future<Response> createGameSessionWithHttpInfo(String id, GameSessionInput gameSessionInput, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/games/{id}/sessions'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = gameSessionInput;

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
  /// * [GameSessionInput] gameSessionInput (required):
  Future<GameSessionResult?> createGameSession(String id, GameSessionInput gameSessionInput, { Future<void>? abortTrigger, }) async {
    final response = await createGameSessionWithHttpInfo(id, gameSessionInput, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'GameSessionResult',) as GameSessionResult;
    
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /games/mood-canvas/artworks/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   The picture's id from the device (letters, digits, _ and -).
  Future<Response> deleteMoodCanvasArtworkWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/games/mood-canvas/artworks/{id}'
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
  ///   The picture's id from the device (letters, digits, _ and -).
  Future<void> deleteMoodCanvasArtwork(String id, { Future<void>? abortTrigger, }) async {
    final response = await deleteMoodCanvasArtworkWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// One game's content with an ETag; send If-None-Match to get 304 when it hasn't changed.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> getGameConfigWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/games/{id}/config'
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

  /// One game's content with an ETag; send If-None-Match to get 304 when it hasn't changed.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<GameConfig?> getGameConfig(String id, { Future<void>? abortTrigger, }) async {
    final response = await getGameConfigWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'GameConfig',) as GameConfig;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /games/settings' operation and returns the [Response].
  Future<Response> getGameSettingsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/games/settings';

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

  Future<GameSettings?> getGameSettings({ Future<void>? abortTrigger, }) async {
    final response = await getGameSettingsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'GameSettings',) as GameSettings;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /games/mood-canvas/artworks/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   The picture's id from the device (letters, digits, _ and -).
  Future<Response> getMoodCanvasArtworkWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/games/mood-canvas/artworks/{id}'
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
  ///   The picture's id from the device (letters, digits, _ and -).
  Future<MoodCanvasArtwork?> getMoodCanvasArtwork(String id, { Future<void>? abortTrigger, }) async {
    final response = await getMoodCanvasArtworkWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MoodCanvasArtwork',) as MoodCanvasArtwork;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /games/mood-canvas/designs/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> getMoodCanvasDesignSvgWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/games/mood-canvas/designs/{id}'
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
  Future<String?> getMoodCanvasDesignSvg(String id, { Future<void>? abortTrigger, }) async {
    final response = await getMoodCanvasDesignSvgWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'String',) as String;
    
    }
    return null;
  }

  /// The person's history across every game, including retired games (labelled).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [int] limit:
  Future<Response> listAllGameSessionsWithHttpInfo({ int? limit, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/games/sessions';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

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

  /// The person's history across every game, including retired games (labelled).
  ///
  /// Parameters:
  ///
  /// * [int] limit:
  Future<List<GameHistoryItem>?> listAllGameSessions({ int? limit, Future<void>? abortTrigger, }) async {
    final response = await listAllGameSessionsWithHttpInfo(limit: limit, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<GameHistoryItem>') as List)
        .cast<GameHistoryItem>()
        .toList(growable: false);

    }
    return null;
  }

  /// Performs an HTTP 'GET /games/progress' operation and returns the [Response].
  Future<Response> listGameProgressWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/games/progress';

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

  Future<List<GameProgress>?> listGameProgress({ Future<void>? abortTrigger, }) async {
    final response = await listGameProgressWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<GameProgress>') as List)
        .cast<GameProgress>()
        .toList(growable: false);

    }
    return null;
  }

  /// Performs an HTTP 'GET /games/{id}/sessions' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [int] limit:
  Future<Response> listGameSessionsWithHttpInfo(String id, { int? limit, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/games/{id}/sessions'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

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
  /// * [String] id (required):
  ///
  /// * [int] limit:
  Future<List<GameSession>?> listGameSessions(String id, { int? limit, Future<void>? abortTrigger, }) async {
    final response = await listGameSessionsWithHttpInfo(id, limit: limit, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<GameSession>') as List)
        .cast<GameSession>()
        .toList(growable: false);

    }
    return null;
  }

  /// Performs an HTTP 'GET /games' operation and returns the [Response].
  Future<Response> listGamesWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/games';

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

  Future<List<Game>?> listGames({ Future<void>? abortTrigger, }) async {
    final response = await listGamesWithHttpInfo(abortTrigger: abortTrigger,);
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

  /// The person's synced pictures (only kept while \"Keep my artwork in sync\" is on). No pixels here, only a thumbnail.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> listMoodCanvasArtworksWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/games/mood-canvas/artworks';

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

  /// The person's synced pictures (only kept while \"Keep my artwork in sync\" is on). No pixels here, only a thumbnail.
  Future<List<MoodCanvasArtworkMeta>?> listMoodCanvasArtworks({ Future<void>? abortTrigger, }) async {
    final response = await listMoodCanvasArtworksWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<MoodCanvasArtworkMeta>') as List)
        .cast<MoodCanvasArtworkMeta>()
        .toList(growable: false);

    }
    return null;
  }

  /// MoodCanvas's switched-on coloring designs, in display order. Built-in designs ship inside the app, so their SVG is left out; uploaded ones include it.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [MoodCanvasCategory] category:
  Future<Response> listMoodCanvasDesignsWithHttpInfo({ MoodCanvasCategory? category, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/games/mood-canvas/designs';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (category != null) {
      queryParams.addAll(_queryParams('', 'category', category));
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

  /// MoodCanvas's switched-on coloring designs, in display order. Built-in designs ship inside the app, so their SVG is left out; uploaded ones include it.
  ///
  /// Parameters:
  ///
  /// * [MoodCanvasCategory] category:
  Future<List<MoodCanvasDesign>?> listMoodCanvasDesigns({ MoodCanvasCategory? category, Future<void>? abortTrigger, }) async {
    final response = await listMoodCanvasDesignsWithHttpInfo(category: category, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<MoodCanvasDesign>') as List)
        .cast<MoodCanvasDesign>()
        .toList(growable: false);

    }
    return null;
  }

  /// Last write wins by the client's updatedAt.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] gameId (required):
  ///
  /// * [GameProgressInput] gameProgressInput (required):
  Future<Response> saveGameProgressWithHttpInfo(String gameId, GameProgressInput gameProgressInput, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/games/progress/{gameId}'
      .replaceAll('{gameId}', gameId);

    // ignore: prefer_final_locals
    Object? postBody = gameProgressInput;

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

  /// Last write wins by the client's updatedAt.
  ///
  /// Parameters:
  ///
  /// * [String] gameId (required):
  ///
  /// * [GameProgressInput] gameProgressInput (required):
  Future<GameProgress?> saveGameProgress(String gameId, GameProgressInput gameProgressInput, { Future<void>? abortTrigger, }) async {
    final response = await saveGameProgressWithHttpInfo(gameId, gameProgressInput, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'GameProgress',) as GameProgress;
    
    }
    return null;
  }

  /// Performs an HTTP 'PUT /games/settings' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [GameSettingsInput] gameSettingsInput (required):
  Future<Response> saveGameSettingsWithHttpInfo(GameSettingsInput gameSettingsInput, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/games/settings';

    // ignore: prefer_final_locals
    Object? postBody = gameSettingsInput;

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
  /// * [GameSettingsInput] gameSettingsInput (required):
  Future<GameSettings?> saveGameSettings(GameSettingsInput gameSettingsInput, { Future<void>? abortTrigger, }) async {
    final response = await saveGameSettingsWithHttpInfo(gameSettingsInput, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'GameSettings',) as GameSettings;
    
    }
    return null;
  }

  /// Keep a private, encrypted copy of a picture. Only while the person's canvasSync option is on (409 sync_off otherwise). PNG at most 5 MB. Last write wins by updatedAt. Pictures are never analysed.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   The picture's id from the device (letters, digits, _ and -).
  ///
  /// * [MoodCanvasArtworkInput] moodCanvasArtworkInput (required):
  Future<Response> saveMoodCanvasArtworkWithHttpInfo(String id, MoodCanvasArtworkInput moodCanvasArtworkInput, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/games/mood-canvas/artworks/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = moodCanvasArtworkInput;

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

  /// Keep a private, encrypted copy of a picture. Only while the person's canvasSync option is on (409 sync_off otherwise). PNG at most 5 MB. Last write wins by updatedAt. Pictures are never analysed.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   The picture's id from the device (letters, digits, _ and -).
  ///
  /// * [MoodCanvasArtworkInput] moodCanvasArtworkInput (required):
  Future<MoodCanvasSaved?> saveMoodCanvasArtwork(String id, MoodCanvasArtworkInput moodCanvasArtworkInput, { Future<void>? abortTrigger, }) async {
    final response = await saveMoodCanvasArtworkWithHttpInfo(id, moodCanvasArtworkInput, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MoodCanvasSaved',) as MoodCanvasSaved;
    
    }
    return null;
  }

  /// A batch of sessions (the offline queue). Idempotent by clientId; each item is created, a duplicate, or rejected.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [UploadGameSessionsRequest] uploadGameSessionsRequest (required):
  Future<Response> uploadGameSessionsWithHttpInfo(UploadGameSessionsRequest uploadGameSessionsRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/games/sessions';

    // ignore: prefer_final_locals
    Object? postBody = uploadGameSessionsRequest;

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

  /// A batch of sessions (the offline queue). Idempotent by clientId; each item is created, a duplicate, or rejected.
  ///
  /// Parameters:
  ///
  /// * [UploadGameSessionsRequest] uploadGameSessionsRequest (required):
  Future<GameSessionBatchResult?> uploadGameSessions(UploadGameSessionsRequest uploadGameSessionsRequest, { Future<void>? abortTrigger, }) async {
    final response = await uploadGameSessionsWithHttpInfo(uploadGameSessionsRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'GameSessionBatchResult',) as GameSessionBatchResult;
    
    }
    return null;
  }
}
