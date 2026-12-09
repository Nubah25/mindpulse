//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


class MusicApi {
  MusicApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /music/favorites' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [TrackRef] trackRef (required):
  Future<Response> addMusicFavoriteWithHttpInfo(TrackRef trackRef, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/favorites';

    // ignore: prefer_final_locals
    Object? postBody = trackRef;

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
  /// * [TrackRef] trackRef (required):
  Future<void> addMusicFavorite(TrackRef trackRef, { Future<void>? abortTrigger, }) async {
    final response = await addMusicFavoriteWithHttpInfo(trackRef, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'POST /music/playlists/{id}/items' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [TrackRef] trackRef (required):
  Future<Response> addPlaylistItemWithHttpInfo(String id, TrackRef trackRef, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/playlists/{id}/items'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = trackRef;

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
  /// * [TrackRef] trackRef (required):
  Future<AddPlaylistItem201Response?> addPlaylistItem(String id, TrackRef trackRef, { Future<void>? abortTrigger, }) async {
    final response = await addPlaylistItemWithHttpInfo(id, trackRef, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'AddPlaylistItem201Response',) as AddPlaylistItem201Response;
    
    }
    return null;
  }

  /// Performs an HTTP 'POST /music/youtube' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [AddYoutubeFavoriteRequest] addYoutubeFavoriteRequest (required):
  Future<Response> addYoutubeFavoriteWithHttpInfo(AddYoutubeFavoriteRequest addYoutubeFavoriteRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/youtube';

    // ignore: prefer_final_locals
    Object? postBody = addYoutubeFavoriteRequest;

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
  /// * [AddYoutubeFavoriteRequest] addYoutubeFavoriteRequest (required):
  Future<MusicTrack?> addYoutubeFavorite(AddYoutubeFavoriteRequest addYoutubeFavoriteRequest, { Future<void>? abortTrigger, }) async {
    final response = await addYoutubeFavoriteWithHttpInfo(addYoutubeFavoriteRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MusicTrack',) as MusicTrack;
    
    }
    return null;
  }

  /// Performs an HTTP 'POST /music/playlists' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [PlaylistInput] playlistInput (required):
  Future<Response> createPlaylistWithHttpInfo(PlaylistInput playlistInput, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/playlists';

    // ignore: prefer_final_locals
    Object? postBody = playlistInput;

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
  /// * [PlaylistInput] playlistInput (required):
  Future<PlaylistSummary?> createPlaylist(PlaylistInput playlistInput, { Future<void>? abortTrigger, }) async {
    final response = await createPlaylistWithHttpInfo(playlistInput, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'PlaylistSummary',) as PlaylistSummary;
    
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /music/history' operation and returns the [Response].
  Future<Response> deleteMusicHistoryWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/history';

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

  Future<void> deleteMusicHistory({ Future<void>? abortTrigger, }) async {
    final response = await deleteMusicHistoryWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'DELETE /music/playlists/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> deletePlaylistWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/playlists/{id}'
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
  Future<void> deletePlaylist(String id, { Future<void>? abortTrigger, }) async {
    final response = await deletePlaylistWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'GET /music/insights' operation and returns the [Response].
  Future<Response> getMusicInsightsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/insights';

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

  Future<MusicInsights?> getMusicInsights({ Future<void>? abortTrigger, }) async {
    final response = await getMusicInsightsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MusicInsights',) as MusicInsights;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /music/mix' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [MusicMood] mood (required):
  ///
  /// * [String] instrumental:
  Future<Response> getMusicMixWithHttpInfo(MusicMood mood, { String? instrumental, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/mix';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

      queryParams.addAll(_queryParams('', 'mood', mood));
    if (instrumental != null) {
      queryParams.addAll(_queryParams('', 'instrumental', instrumental));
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
  /// * [MusicMood] mood (required):
  ///
  /// * [String] instrumental:
  Future<MusicMix?> getMusicMix(MusicMood mood, { String? instrumental, Future<void>? abortTrigger, }) async {
    final response = await getMusicMixWithHttpInfo(mood, instrumental: instrumental, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MusicMix',) as MusicMix;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /music/playlists/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> getPlaylistWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/playlists/{id}'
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
  Future<PlaylistDetail?> getPlaylist(String id, { Future<void>? abortTrigger, }) async {
    final response = await getPlaylistWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'PlaylistDetail',) as PlaylistDetail;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /music/favorites' operation and returns the [Response].
  Future<Response> listMusicFavoritesWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/favorites';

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

  Future<List<MusicTrack>?> listMusicFavorites({ Future<void>? abortTrigger, }) async {
    final response = await listMusicFavoritesWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<MusicTrack>') as List)
        .cast<MusicTrack>()
        .toList(growable: false);

    }
    return null;
  }

  /// Performs an HTTP 'GET /music/moods' operation and returns the [Response].
  Future<Response> listMusicMoodsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/moods';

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

  Future<MusicMoods?> listMusicMoods({ Future<void>? abortTrigger, }) async {
    final response = await listMusicMoodsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MusicMoods',) as MusicMoods;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /music/playlists' operation and returns the [Response].
  Future<Response> listPlaylistsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/playlists';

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

  Future<PlaylistList?> listPlaylists({ Future<void>? abortTrigger, }) async {
    final response = await listPlaylistsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'PlaylistList',) as PlaylistList;
    
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /music/favorites/{trackId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] trackId (required):
  Future<Response> removeMusicFavoriteWithHttpInfo(String trackId, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/favorites/{trackId}'
      .replaceAll('{trackId}', trackId);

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
  /// * [String] trackId (required):
  Future<void> removeMusicFavorite(String trackId, { Future<void>? abortTrigger, }) async {
    final response = await removeMusicFavoriteWithHttpInfo(trackId, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'DELETE /music/playlists/{id}/items/{trackId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [String] trackId (required):
  Future<Response> removePlaylistItemWithHttpInfo(String id, String trackId, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/playlists/{id}/items/{trackId}'
      .replaceAll('{id}', id)
      .replaceAll('{trackId}', trackId);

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
  ///
  /// * [String] trackId (required):
  Future<void> removePlaylistItem(String id, String trackId, { Future<void>? abortTrigger, }) async {
    final response = await removePlaylistItemWithHttpInfo(id, trackId, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'PUT /music/playlists/{id}/order' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [ReorderPlaylistRequest] reorderPlaylistRequest (required):
  Future<Response> reorderPlaylistWithHttpInfo(String id, ReorderPlaylistRequest reorderPlaylistRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/playlists/{id}/order'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = reorderPlaylistRequest;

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
  /// * [ReorderPlaylistRequest] reorderPlaylistRequest (required):
  Future<void> reorderPlaylist(String id, ReorderPlaylistRequest reorderPlaylistRequest, { Future<void>? abortTrigger, }) async {
    final response = await reorderPlaylistWithHttpInfo(id, reorderPlaylistRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'GET /music/search' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] q (required):
  ///
  /// * [int] page:
  Future<Response> searchMusicWithHttpInfo(String q, { int? page, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/search';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

      queryParams.addAll(_queryParams('', 'q', q));
    if (page != null) {
      queryParams.addAll(_queryParams('', 'page', page));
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
  /// * [String] q (required):
  ///
  /// * [int] page:
  Future<MusicSearch?> searchMusic(String q, { int? page, Future<void>? abortTrigger, }) async {
    final response = await searchMusicWithHttpInfo(q, page: page, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MusicSearch',) as MusicSearch;
    
    }
    return null;
  }

  /// Performs an HTTP 'POST /music/tracks/{id}/opinion' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [SetTrackOpinionRequest] setTrackOpinionRequest (required):
  Future<Response> setTrackOpinionWithHttpInfo(String id, SetTrackOpinionRequest setTrackOpinionRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/tracks/{id}/opinion'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = setTrackOpinionRequest;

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
  /// * [SetTrackOpinionRequest] setTrackOpinionRequest (required):
  Future<void> setTrackOpinion(String id, SetTrackOpinionRequest setTrackOpinionRequest, { Future<void>? abortTrigger, }) async {
    final response = await setTrackOpinionWithHttpInfo(id, setTrackOpinionRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'POST /music/sessions' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [StartListenSessionRequest] startListenSessionRequest (required):
  Future<Response> startListenSessionWithHttpInfo(StartListenSessionRequest startListenSessionRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/sessions';

    // ignore: prefer_final_locals
    Object? postBody = startListenSessionRequest;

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
  /// * [StartListenSessionRequest] startListenSessionRequest (required):
  Future<StartListenSession201Response?> startListenSession(StartListenSessionRequest startListenSessionRequest, { Future<void>? abortTrigger, }) async {
    final response = await startListenSessionWithHttpInfo(startListenSessionRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'StartListenSession201Response',) as StartListenSession201Response;
    
    }
    return null;
  }

  /// Performs an HTTP 'PATCH /music/sessions/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [UpdateListenSessionRequest] updateListenSessionRequest (required):
  Future<Response> updateListenSessionWithHttpInfo(String id, UpdateListenSessionRequest updateListenSessionRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/sessions/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = updateListenSessionRequest;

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
  /// * [UpdateListenSessionRequest] updateListenSessionRequest (required):
  Future<void> updateListenSession(String id, UpdateListenSessionRequest updateListenSessionRequest, { Future<void>? abortTrigger, }) async {
    final response = await updateListenSessionWithHttpInfo(id, updateListenSessionRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'PATCH /music/playlists/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [PlaylistPatch] playlistPatch (required):
  Future<Response> updatePlaylistWithHttpInfo(String id, PlaylistPatch playlistPatch, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/playlists/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = playlistPatch;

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
  /// * [PlaylistPatch] playlistPatch (required):
  Future<PlaylistSummary?> updatePlaylist(String id, PlaylistPatch playlistPatch, { Future<void>? abortTrigger, }) async {
    final response = await updatePlaylistWithHttpInfo(id, playlistPatch, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'PlaylistSummary',) as PlaylistSummary;
    
    }
    return null;
  }
}
