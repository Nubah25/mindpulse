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
  /// * [AddPlaylistItemRequest] addPlaylistItemRequest (required):
  Future<Response> addPlaylistItemWithHttpInfo(String id, AddPlaylistItemRequest addPlaylistItemRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/playlists/{id}/items'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = addPlaylistItemRequest;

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
  /// * [AddPlaylistItemRequest] addPlaylistItemRequest (required):
  Future<AddPlaylistItem201Response?> addPlaylistItem(String id, AddPlaylistItemRequest addPlaylistItemRequest, { Future<void>? abortTrigger, }) async {
    final response = await addPlaylistItemWithHttpInfo(id, addPlaylistItemRequest, abortTrigger: abortTrigger,);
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

  /// Save a song (by `ref`) to My Library, the same list as Favourites. Saving twice keeps one.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [AdminBlockMusicRequest] adminBlockMusicRequest (required):
  Future<Response> addToMusicLibraryWithHttpInfo(AdminBlockMusicRequest adminBlockMusicRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/library';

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

  /// Save a song (by `ref`) to My Library, the same list as Favourites. Saving twice keeps one.
  ///
  /// Parameters:
  ///
  /// * [AdminBlockMusicRequest] adminBlockMusicRequest (required):
  Future<AddToMusicLibrary201Response?> addToMusicLibrary(AdminBlockMusicRequest adminBlockMusicRequest, { Future<void>? abortTrigger, }) async {
    final response = await addToMusicLibraryWithHttpInfo(adminBlockMusicRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'AddToMusicLibrary201Response',) as AddToMusicLibrary201Response;
    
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

  /// Clear history (Recently Played only).
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> clearRecentlyPlayedWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/recent';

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

  /// Clear history (Recently Played only).
  Future<void> clearRecentlyPlayed({ Future<void>? abortTrigger, }) async {
    final response = await clearRecentlyPlayedWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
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

  /// Performs an HTTP 'GET /music/categories/{id}/tracks' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [MusicCategoryId] id (required):
  ///
  /// * [String] cursor:
  ///
  /// * [int] limit:
  Future<Response> getMusicCategoryTracksWithHttpInfo(MusicCategoryId id, { String? cursor, int? limit, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/categories/{id}/tracks'
      .replaceAll('{id}', id.toString());

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (cursor != null) {
      queryParams.addAll(_queryParams('', 'cursor', cursor));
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
  /// * [MusicCategoryId] id (required):
  ///
  /// * [String] cursor:
  ///
  /// * [int] limit:
  Future<MusicTrackPage?> getMusicCategoryTracks(MusicCategoryId id, { String? cursor, int? limit, Future<void>? abortTrigger, }) async {
    final response = await getMusicCategoryTracksWithHttpInfo(id, cursor: cursor, limit: limit, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MusicTrackPage',) as MusicTrackPage;
    
    }
    return null;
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

  /// A link to play the song, fetched when needed. Play it without the bearer token. It never contains a key, and is never stored. 120 a minute per person.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] ref (required):
  Future<Response> getMusicPlaybackWithHttpInfo(String ref, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/tracks/{ref}/playback'
      .replaceAll('{ref}', ref);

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

  /// A link to play the song, fetched when needed. Play it without the bearer token. It never contains a key, and is never stored. 120 a minute per person.
  ///
  /// Parameters:
  ///
  /// * [String] ref (required):
  Future<MusicPlayback?> getMusicPlayback(String ref, { Future<void>? abortTrigger, }) async {
    final response = await getMusicPlaybackWithHttpInfo(ref, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MusicPlayback',) as MusicPlayback;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /music/tracks/{ref}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] ref (required):
  ///   Song reference, e.g. audius:D7KyD
  Future<Response> getMusicTrackWithHttpInfo(String ref, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/tracks/{ref}'
      .replaceAll('{ref}', ref);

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
  /// * [String] ref (required):
  ///   Song reference, e.g. audius:D7KyD
  Future<MusicCatalogueTrack?> getMusicTrack(String ref, { Future<void>? abortTrigger, }) async {
    final response = await getMusicTrackWithHttpInfo(ref, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MusicCatalogueTrack',) as MusicCatalogueTrack;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /music/trending' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] cursor:
  ///
  /// * [int] limit:
  Future<Response> getMusicTrendingWithHttpInfo({ String? cursor, int? limit, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/trending';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (cursor != null) {
      queryParams.addAll(_queryParams('', 'cursor', cursor));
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
  /// * [String] cursor:
  ///
  /// * [int] limit:
  Future<MusicTrackPage?> getMusicTrending({ String? cursor, int? limit, Future<void>? abortTrigger, }) async {
    final response = await getMusicTrendingWithHttpInfo(cursor: cursor, limit: limit, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MusicTrackPage',) as MusicTrackPage;
    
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

  /// My Library (the same list as Favourites), newest first or A–Z, with an optional filter on the song name or artist. A song the provider removed stays, with `available` false, until the person removes it.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] sort:
  ///
  /// * [String] q:
  ///
  /// * [String] cursor:
  ///
  /// * [int] limit:
  Future<Response> listMusicLibraryWithHttpInfo({ String? sort, String? q, String? cursor, int? limit, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/library';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (sort != null) {
      queryParams.addAll(_queryParams('', 'sort', sort));
    }
    if (q != null) {
      queryParams.addAll(_queryParams('', 'q', q));
    }
    if (cursor != null) {
      queryParams.addAll(_queryParams('', 'cursor', cursor));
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

  /// My Library (the same list as Favourites), newest first or A–Z, with an optional filter on the song name or artist. A song the provider removed stays, with `available` false, until the person removes it.
  ///
  /// Parameters:
  ///
  /// * [String] sort:
  ///
  /// * [String] q:
  ///
  /// * [String] cursor:
  ///
  /// * [int] limit:
  Future<ListMusicLibrary200Response?> listMusicLibrary({ String? sort, String? q, String? cursor, int? limit, Future<void>? abortTrigger, }) async {
    final response = await listMusicLibraryWithHttpInfo(sort: sort, q: q, cursor: cursor, limit: limit, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'ListMusicLibrary200Response',) as ListMusicLibrary200Response;
    
    }
    return null;
  }

  /// Which songs are in My Library (refs only), so lists already on screen can show the right hearts after a change on another device.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> listMusicLibraryRefsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/library/refs';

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

  /// Which songs are in My Library (refs only), so lists already on screen can show the right hearts after a change on another device.
  Future<ListMusicLibraryRefs200Response?> listMusicLibraryRefs({ Future<void>? abortTrigger, }) async {
    final response = await listMusicLibraryRefsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'ListMusicLibraryRefs200Response',) as ListMusicLibraryRefs200Response;
    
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
  /// Parameters:
  ///
  /// * [String] ref:
  ///   A song; each playlist then says whether it already has it (`hasSong`).
  Future<Response> listPlaylistsWithHttpInfo({ String? ref, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/playlists';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (ref != null) {
      queryParams.addAll(_queryParams('', 'ref', ref));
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
  /// * [String] ref:
  ///   A song; each playlist then says whether it already has it (`hasSong`).
  Future<PlaylistList?> listPlaylists({ String? ref, Future<void>? abortTrigger, }) async {
    final response = await listPlaylistsWithHttpInfo(ref: ref, abortTrigger: abortTrigger,);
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

  /// Recently Played, latest first (at most 50; one row per song).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [int] limit:
  Future<Response> listRecentlyPlayedWithHttpInfo({ int? limit, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/recent';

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

  /// Recently Played, latest first (at most 50; one row per song).
  ///
  /// Parameters:
  ///
  /// * [int] limit:
  Future<ListRecentlyPlayed200Response?> listRecentlyPlayed({ int? limit, Future<void>? abortTrigger, }) async {
    final response = await listRecentlyPlayedWithHttpInfo(limit: limit, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'ListRecentlyPlayed200Response',) as ListRecentlyPlayed200Response;
    
    }
    return null;
  }

  /// Move one song (by its track id or ref) to `index` (0 = first). Only that song's row changes.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [String] trackId (required):
  ///
  /// * [MovePlaylistItemRequest] movePlaylistItemRequest (required):
  Future<Response> movePlaylistItemWithHttpInfo(String id, String trackId, MovePlaylistItemRequest movePlaylistItemRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/playlists/{id}/items/{trackId}/position'
      .replaceAll('{id}', id)
      .replaceAll('{trackId}', trackId);

    // ignore: prefer_final_locals
    Object? postBody = movePlaylistItemRequest;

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

  /// Move one song (by its track id or ref) to `index` (0 = first). Only that song's row changes.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [String] trackId (required):
  ///
  /// * [MovePlaylistItemRequest] movePlaylistItemRequest (required):
  Future<void> movePlaylistItem(String id, String trackId, MovePlaylistItemRequest movePlaylistItemRequest, { Future<void>? abortTrigger, }) async {
    final response = await movePlaylistItemWithHttpInfo(id, trackId, movePlaylistItemRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Save a song to My Library. Safe to repeat.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] ref (required):
  Future<Response> putMusicLibraryWithHttpInfo(String ref, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/library/{ref}'
      .replaceAll('{ref}', ref);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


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

  /// Save a song to My Library. Safe to repeat.
  ///
  /// Parameters:
  ///
  /// * [String] ref (required):
  Future<AddToMusicLibrary201Response?> putMusicLibrary(String ref, { Future<void>? abortTrigger, }) async {
    final response = await putMusicLibraryWithHttpInfo(ref, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'AddToMusicLibrary201Response',) as AddToMusicLibrary201Response;
    
    }
    return null;
  }

  /// A song was listened to (30 seconds, or half of a song shorter than a minute). Its time moves to now; only the latest 50 are kept.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [AdminBlockMusicRequest] adminBlockMusicRequest (required):
  Future<Response> recordRecentlyPlayedWithHttpInfo(AdminBlockMusicRequest adminBlockMusicRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/recent';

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

  /// A song was listened to (30 seconds, or half of a song shorter than a minute). Its time moves to now; only the latest 50 are kept.
  ///
  /// Parameters:
  ///
  /// * [AdminBlockMusicRequest] adminBlockMusicRequest (required):
  Future<RecordRecentlyPlayed201Response?> recordRecentlyPlayed(AdminBlockMusicRequest adminBlockMusicRequest, { Future<void>? abortTrigger, }) async {
    final response = await recordRecentlyPlayedWithHttpInfo(adminBlockMusicRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'RecordRecentlyPlayed201Response',) as RecordRecentlyPlayed201Response;
    
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /music/library/{ref}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] ref (required):
  Future<Response> removeFromMusicLibraryWithHttpInfo(String ref, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/library/{ref}'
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
  Future<void> removeFromMusicLibrary(String ref, { Future<void>? abortTrigger, }) async {
    final response = await removeFromMusicLibraryWithHttpInfo(ref, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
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

  /// Songs from the home, category and search lists (by `ref`) in the shape the players play from, in the order asked. Songs that are gone, blocked, or whose provider can't be reached right now are left out.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [ResolveMusicTracksRequest] resolveMusicTracksRequest (required):
  Future<Response> resolveMusicTracksWithHttpInfo(ResolveMusicTracksRequest resolveMusicTracksRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/tracks/resolve';

    // ignore: prefer_final_locals
    Object? postBody = resolveMusicTracksRequest;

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

  /// Songs from the home, category and search lists (by `ref`) in the shape the players play from, in the order asked. Songs that are gone, blocked, or whose provider can't be reached right now are left out.
  ///
  /// Parameters:
  ///
  /// * [ResolveMusicTracksRequest] resolveMusicTracksRequest (required):
  Future<ResolveMusicTracks200Response?> resolveMusicTracks(ResolveMusicTracksRequest resolveMusicTracksRequest, { Future<void>? abortTrigger, }) async {
    final response = await resolveMusicTracksWithHttpInfo(resolveMusicTracksRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'ResolveMusicTracks200Response',) as ResolveMusicTracks200Response;
    
    }
    return null;
  }

  /// Undo a delete (possible for a day).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> restorePlaylistWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/music/playlists/{id}/restore'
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

  /// Undo a delete (possible for a day).
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<PlaylistSummary?> restorePlaylist(String id, { Future<void>? abortTrigger, }) async {
    final response = await restorePlaylistWithHttpInfo(id, abortTrigger: abortTrigger,);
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

  /// With a `cursor` parameter (empty for the first page) the answer is `{ items, nextCursor, partial, support }` (Audius first, Jamendo when `settled`, the bundled tracks if both are down). Without one it is the older `{ source, tracks }`. 30 searches a minute per person.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] q (required):
  ///
  /// * [int] page:
  ///   Older contract only
  ///
  /// * [String] cursor:
  ///   Send it (empty for the first page) to get the new paged answer
  ///
  /// * [int] limit:
  ///
  /// * [String] genre:
  ///
  /// * [String] mood:
  ///
  /// * [String] instrumental:
  ///
  /// * [MusicCategoryId] category:
  ///   A filter chip (Calm, Sleep…) adds that category's filters
  ///
  /// * [String] settled:
  ///   true after Enter or a pause in typing: Jamendo joins and the crisis keyword check runs
  Future<Response> searchMusicWithHttpInfo(String q, { int? page, String? cursor, int? limit, String? genre, String? mood, String? instrumental, MusicCategoryId? category, String? settled, Future<void>? abortTrigger, }) async {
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
    if (cursor != null) {
      queryParams.addAll(_queryParams('', 'cursor', cursor));
    }
    if (limit != null) {
      queryParams.addAll(_queryParams('', 'limit', limit));
    }
    if (genre != null) {
      queryParams.addAll(_queryParams('', 'genre', genre));
    }
    if (mood != null) {
      queryParams.addAll(_queryParams('', 'mood', mood));
    }
    if (instrumental != null) {
      queryParams.addAll(_queryParams('', 'instrumental', instrumental));
    }
    if (category != null) {
      queryParams.addAll(_queryParams('', 'category', category));
    }
    if (settled != null) {
      queryParams.addAll(_queryParams('', 'settled', settled));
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

  /// With a `cursor` parameter (empty for the first page) the answer is `{ items, nextCursor, partial, support }` (Audius first, Jamendo when `settled`, the bundled tracks if both are down). Without one it is the older `{ source, tracks }`. 30 searches a minute per person.
  ///
  /// Parameters:
  ///
  /// * [String] q (required):
  ///
  /// * [int] page:
  ///   Older contract only
  ///
  /// * [String] cursor:
  ///   Send it (empty for the first page) to get the new paged answer
  ///
  /// * [int] limit:
  ///
  /// * [String] genre:
  ///
  /// * [String] mood:
  ///
  /// * [String] instrumental:
  ///
  /// * [MusicCategoryId] category:
  ///   A filter chip (Calm, Sleep…) adds that category's filters
  ///
  /// * [String] settled:
  ///   true after Enter or a pause in typing: Jamendo joins and the crisis keyword check runs
  Future<MusicSearch?> searchMusic(String q, { int? page, String? cursor, int? limit, String? genre, String? mood, String? instrumental, MusicCategoryId? category, String? settled, Future<void>? abortTrigger, }) async {
    final response = await searchMusicWithHttpInfo(q, page: page, cursor: cursor, limit: limit, genre: genre, mood: mood, instrumental: instrumental, category: category, settled: settled, abortTrigger: abortTrigger,);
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
