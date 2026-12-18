# mindpulse_api.api.MusicApi

## Load the API package
```dart
import 'package:mindpulse_api/api.dart';
```

All URIs are relative to *http://localhost:4000/api/v1*

Method | HTTP request | Description
------------- | ------------- | -------------
[**addMusicFavorite**](MusicApi.md#addmusicfavorite) | **POST** /music/favorites | 
[**addPlaylistItem**](MusicApi.md#addplaylistitem) | **POST** /music/playlists/{id}/items | 
[**addToMusicLibrary**](MusicApi.md#addtomusiclibrary) | **POST** /music/library | 
[**addYoutubeFavorite**](MusicApi.md#addyoutubefavorite) | **POST** /music/youtube | 
[**clearRecentlyPlayed**](MusicApi.md#clearrecentlyplayed) | **DELETE** /music/recent | 
[**createPlaylist**](MusicApi.md#createplaylist) | **POST** /music/playlists | 
[**deleteMusicHistory**](MusicApi.md#deletemusichistory) | **DELETE** /music/history | 
[**deletePlaylist**](MusicApi.md#deleteplaylist) | **DELETE** /music/playlists/{id} | 
[**getMusicCategoryTracks**](MusicApi.md#getmusiccategorytracks) | **GET** /music/categories/{id}/tracks | 
[**getMusicInsights**](MusicApi.md#getmusicinsights) | **GET** /music/insights | 
[**getMusicMix**](MusicApi.md#getmusicmix) | **GET** /music/mix | 
[**getMusicPlayback**](MusicApi.md#getmusicplayback) | **POST** /music/tracks/{ref}/playback | 
[**getMusicTrack**](MusicApi.md#getmusictrack) | **GET** /music/tracks/{ref} | 
[**getMusicTrending**](MusicApi.md#getmusictrending) | **GET** /music/trending | 
[**getPlaylist**](MusicApi.md#getplaylist) | **GET** /music/playlists/{id} | 
[**listMusicFavorites**](MusicApi.md#listmusicfavorites) | **GET** /music/favorites | 
[**listMusicLibrary**](MusicApi.md#listmusiclibrary) | **GET** /music/library | 
[**listMusicLibraryRefs**](MusicApi.md#listmusiclibraryrefs) | **GET** /music/library/refs | 
[**listMusicMoods**](MusicApi.md#listmusicmoods) | **GET** /music/moods | 
[**listPlaylists**](MusicApi.md#listplaylists) | **GET** /music/playlists | 
[**listRecentlyPlayed**](MusicApi.md#listrecentlyplayed) | **GET** /music/recent | 
[**movePlaylistItem**](MusicApi.md#moveplaylistitem) | **PATCH** /music/playlists/{id}/items/{trackId}/position | 
[**putMusicLibrary**](MusicApi.md#putmusiclibrary) | **PUT** /music/library/{ref} | 
[**recordRecentlyPlayed**](MusicApi.md#recordrecentlyplayed) | **POST** /music/recent | 
[**removeFromMusicLibrary**](MusicApi.md#removefrommusiclibrary) | **DELETE** /music/library/{ref} | 
[**removeMusicFavorite**](MusicApi.md#removemusicfavorite) | **DELETE** /music/favorites/{trackId} | 
[**removePlaylistItem**](MusicApi.md#removeplaylistitem) | **DELETE** /music/playlists/{id}/items/{trackId} | 
[**reorderPlaylist**](MusicApi.md#reorderplaylist) | **PUT** /music/playlists/{id}/order | 
[**resolveMusicTracks**](MusicApi.md#resolvemusictracks) | **POST** /music/tracks/resolve | 
[**restorePlaylist**](MusicApi.md#restoreplaylist) | **POST** /music/playlists/{id}/restore | 
[**searchMusic**](MusicApi.md#searchmusic) | **GET** /music/search | 
[**setTrackOpinion**](MusicApi.md#settrackopinion) | **POST** /music/tracks/{id}/opinion | 
[**startListenSession**](MusicApi.md#startlistensession) | **POST** /music/sessions | 
[**updateListenSession**](MusicApi.md#updatelistensession) | **PATCH** /music/sessions/{id} | 
[**updatePlaylist**](MusicApi.md#updateplaylist) | **PATCH** /music/playlists/{id} | 


# **addMusicFavorite**
> addMusicFavorite(trackRef)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final trackRef = TrackRef(); // TrackRef | 

try {
    api_instance.addMusicFavorite(trackRef);
} catch (e) {
    print('Exception when calling MusicApi->addMusicFavorite: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **trackRef** | [**TrackRef**](TrackRef.md)|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **addPlaylistItem**
> AddPlaylistItem201Response addPlaylistItem(id, addPlaylistItemRequest)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final id = id_example; // String | 
final addPlaylistItemRequest = AddPlaylistItemRequest(); // AddPlaylistItemRequest | 

try {
    final result = api_instance.addPlaylistItem(id, addPlaylistItemRequest);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->addPlaylistItem: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **addPlaylistItemRequest** | [**AddPlaylistItemRequest**](AddPlaylistItemRequest.md)|  | 

### Return type

[**AddPlaylistItem201Response**](AddPlaylistItem201Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **addToMusicLibrary**
> AddToMusicLibrary201Response addToMusicLibrary(adminBlockMusicRequest)



Save a song (by `ref`) to My Library, the same list as Favourites. Saving twice keeps one.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final adminBlockMusicRequest = AdminBlockMusicRequest(); // AdminBlockMusicRequest | 

try {
    final result = api_instance.addToMusicLibrary(adminBlockMusicRequest);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->addToMusicLibrary: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **adminBlockMusicRequest** | [**AdminBlockMusicRequest**](AdminBlockMusicRequest.md)|  | 

### Return type

[**AddToMusicLibrary201Response**](AddToMusicLibrary201Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **addYoutubeFavorite**
> MusicTrack addYoutubeFavorite(addYoutubeFavoriteRequest)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final addYoutubeFavoriteRequest = AddYoutubeFavoriteRequest(); // AddYoutubeFavoriteRequest | 

try {
    final result = api_instance.addYoutubeFavorite(addYoutubeFavoriteRequest);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->addYoutubeFavorite: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **addYoutubeFavoriteRequest** | [**AddYoutubeFavoriteRequest**](AddYoutubeFavoriteRequest.md)|  | 

### Return type

[**MusicTrack**](MusicTrack.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **clearRecentlyPlayed**
> clearRecentlyPlayed()



Clear history (Recently Played only).

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();

try {
    api_instance.clearRecentlyPlayed();
} catch (e) {
    print('Exception when calling MusicApi->clearRecentlyPlayed: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: Not defined

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **createPlaylist**
> PlaylistSummary createPlaylist(playlistInput)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final playlistInput = PlaylistInput(); // PlaylistInput | 

try {
    final result = api_instance.createPlaylist(playlistInput);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->createPlaylist: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **playlistInput** | [**PlaylistInput**](PlaylistInput.md)|  | 

### Return type

[**PlaylistSummary**](PlaylistSummary.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **deleteMusicHistory**
> deleteMusicHistory()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();

try {
    api_instance.deleteMusicHistory();
} catch (e) {
    print('Exception when calling MusicApi->deleteMusicHistory: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: Not defined

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **deletePlaylist**
> deletePlaylist(id)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final id = id_example; // String | 

try {
    api_instance.deletePlaylist(id);
} catch (e) {
    print('Exception when calling MusicApi->deletePlaylist: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getMusicCategoryTracks**
> MusicTrackPage getMusicCategoryTracks(id, cursor, limit)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final id = ; // MusicCategoryId | 
final cursor = cursor_example; // String | 
final limit = 56; // int | 

try {
    final result = api_instance.getMusicCategoryTracks(id, cursor, limit);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->getMusicCategoryTracks: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | [**MusicCategoryId**](.md)|  | 
 **cursor** | **String**|  | [optional] 
 **limit** | **int**|  | [optional] 

### Return type

[**MusicTrackPage**](MusicTrackPage.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getMusicInsights**
> MusicInsights getMusicInsights()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();

try {
    final result = api_instance.getMusicInsights();
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->getMusicInsights: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**MusicInsights**](MusicInsights.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getMusicMix**
> MusicMix getMusicMix(mood, instrumental)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final mood = ; // MusicMood | 
final instrumental = instrumental_example; // String | 

try {
    final result = api_instance.getMusicMix(mood, instrumental);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->getMusicMix: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **mood** | [**MusicMood**](.md)|  | 
 **instrumental** | **String**|  | [optional] 

### Return type

[**MusicMix**](MusicMix.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getMusicPlayback**
> MusicPlayback getMusicPlayback(ref)



A link to play the song, fetched when needed. Play it without the bearer token. It never contains a key, and is never stored. 120 a minute per person.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final ref = ref_example; // String | 

try {
    final result = api_instance.getMusicPlayback(ref);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->getMusicPlayback: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **ref** | **String**|  | 

### Return type

[**MusicPlayback**](MusicPlayback.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getMusicTrack**
> MusicCatalogueTrack getMusicTrack(ref)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final ref = ref_example; // String | Song reference, e.g. audius:D7KyD

try {
    final result = api_instance.getMusicTrack(ref);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->getMusicTrack: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **ref** | **String**| Song reference, e.g. audius:D7KyD | 

### Return type

[**MusicCatalogueTrack**](MusicCatalogueTrack.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getMusicTrending**
> MusicTrackPage getMusicTrending(cursor, limit)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final cursor = cursor_example; // String | 
final limit = 56; // int | 

try {
    final result = api_instance.getMusicTrending(cursor, limit);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->getMusicTrending: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **cursor** | **String**|  | [optional] 
 **limit** | **int**|  | [optional] 

### Return type

[**MusicTrackPage**](MusicTrackPage.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getPlaylist**
> PlaylistDetail getPlaylist(id)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final id = id_example; // String | 

try {
    final result = api_instance.getPlaylist(id);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->getPlaylist: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 

### Return type

[**PlaylistDetail**](PlaylistDetail.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listMusicFavorites**
> List<MusicTrack> listMusicFavorites()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();

try {
    final result = api_instance.listMusicFavorites();
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->listMusicFavorites: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**List<MusicTrack>**](MusicTrack.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listMusicLibrary**
> ListMusicLibrary200Response listMusicLibrary(sort, q, cursor, limit)



My Library (the same list as Favourites), newest first or A–Z, with an optional filter on the song name or artist. A song the provider removed stays, with `available` false, until the person removes it.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final sort = sort_example; // String | 
final q = q_example; // String | 
final cursor = cursor_example; // String | 
final limit = 56; // int | 

try {
    final result = api_instance.listMusicLibrary(sort, q, cursor, limit);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->listMusicLibrary: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **sort** | **String**|  | [optional] [default to 'newest']
 **q** | **String**|  | [optional] 
 **cursor** | **String**|  | [optional] 
 **limit** | **int**|  | [optional] [default to 50]

### Return type

[**ListMusicLibrary200Response**](ListMusicLibrary200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listMusicLibraryRefs**
> ListMusicLibraryRefs200Response listMusicLibraryRefs()



Which songs are in My Library (refs only), so lists already on screen can show the right hearts after a change on another device.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();

try {
    final result = api_instance.listMusicLibraryRefs();
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->listMusicLibraryRefs: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**ListMusicLibraryRefs200Response**](ListMusicLibraryRefs200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listMusicMoods**
> MusicMoods listMusicMoods()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();

try {
    final result = api_instance.listMusicMoods();
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->listMusicMoods: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**MusicMoods**](MusicMoods.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listPlaylists**
> PlaylistList listPlaylists(ref)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final ref = ref_example; // String | A song; each playlist then says whether it already has it (`hasSong`).

try {
    final result = api_instance.listPlaylists(ref);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->listPlaylists: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **ref** | **String**| A song; each playlist then says whether it already has it (`hasSong`). | [optional] 

### Return type

[**PlaylistList**](PlaylistList.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listRecentlyPlayed**
> ListRecentlyPlayed200Response listRecentlyPlayed(limit)



Recently Played, latest first (at most 50; one row per song).

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final limit = 56; // int | 

try {
    final result = api_instance.listRecentlyPlayed(limit);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->listRecentlyPlayed: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **limit** | **int**|  | [optional] [default to 50]

### Return type

[**ListRecentlyPlayed200Response**](ListRecentlyPlayed200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **movePlaylistItem**
> movePlaylistItem(id, trackId, movePlaylistItemRequest)



Move one song (by its track id or ref) to `index` (0 = first). Only that song's row changes.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final id = id_example; // String | 
final trackId = trackId_example; // String | 
final movePlaylistItemRequest = MovePlaylistItemRequest(); // MovePlaylistItemRequest | 

try {
    api_instance.movePlaylistItem(id, trackId, movePlaylistItemRequest);
} catch (e) {
    print('Exception when calling MusicApi->movePlaylistItem: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **trackId** | **String**|  | 
 **movePlaylistItemRequest** | [**MovePlaylistItemRequest**](MovePlaylistItemRequest.md)|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **putMusicLibrary**
> AddToMusicLibrary201Response putMusicLibrary(ref)



Save a song to My Library. Safe to repeat.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final ref = ref_example; // String | 

try {
    final result = api_instance.putMusicLibrary(ref);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->putMusicLibrary: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **ref** | **String**|  | 

### Return type

[**AddToMusicLibrary201Response**](AddToMusicLibrary201Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **recordRecentlyPlayed**
> RecordRecentlyPlayed201Response recordRecentlyPlayed(adminBlockMusicRequest)



A song was listened to (30 seconds, or half of a song shorter than a minute). Its time moves to now; only the latest 50 are kept.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final adminBlockMusicRequest = AdminBlockMusicRequest(); // AdminBlockMusicRequest | 

try {
    final result = api_instance.recordRecentlyPlayed(adminBlockMusicRequest);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->recordRecentlyPlayed: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **adminBlockMusicRequest** | [**AdminBlockMusicRequest**](AdminBlockMusicRequest.md)|  | 

### Return type

[**RecordRecentlyPlayed201Response**](RecordRecentlyPlayed201Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **removeFromMusicLibrary**
> removeFromMusicLibrary(ref)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final ref = ref_example; // String | 

try {
    api_instance.removeFromMusicLibrary(ref);
} catch (e) {
    print('Exception when calling MusicApi->removeFromMusicLibrary: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **ref** | **String**|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **removeMusicFavorite**
> removeMusicFavorite(trackId)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final trackId = trackId_example; // String | 

try {
    api_instance.removeMusicFavorite(trackId);
} catch (e) {
    print('Exception when calling MusicApi->removeMusicFavorite: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **trackId** | **String**|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: Not defined

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **removePlaylistItem**
> removePlaylistItem(id, trackId)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final id = id_example; // String | 
final trackId = trackId_example; // String | 

try {
    api_instance.removePlaylistItem(id, trackId);
} catch (e) {
    print('Exception when calling MusicApi->removePlaylistItem: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **trackId** | **String**|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **reorderPlaylist**
> reorderPlaylist(id, reorderPlaylistRequest)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final id = id_example; // String | 
final reorderPlaylistRequest = ReorderPlaylistRequest(); // ReorderPlaylistRequest | 

try {
    api_instance.reorderPlaylist(id, reorderPlaylistRequest);
} catch (e) {
    print('Exception when calling MusicApi->reorderPlaylist: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **reorderPlaylistRequest** | [**ReorderPlaylistRequest**](ReorderPlaylistRequest.md)|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **resolveMusicTracks**
> ResolveMusicTracks200Response resolveMusicTracks(resolveMusicTracksRequest)



Songs from the home, category and search lists (by `ref`) in the shape the players play from, in the order asked. Songs that are gone, blocked, or whose provider can't be reached right now are left out.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final resolveMusicTracksRequest = ResolveMusicTracksRequest(); // ResolveMusicTracksRequest | 

try {
    final result = api_instance.resolveMusicTracks(resolveMusicTracksRequest);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->resolveMusicTracks: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **resolveMusicTracksRequest** | [**ResolveMusicTracksRequest**](ResolveMusicTracksRequest.md)|  | 

### Return type

[**ResolveMusicTracks200Response**](ResolveMusicTracks200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **restorePlaylist**
> PlaylistSummary restorePlaylist(id)



Undo a delete (possible for a day).

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final id = id_example; // String | 

try {
    final result = api_instance.restorePlaylist(id);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->restorePlaylist: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 

### Return type

[**PlaylistSummary**](PlaylistSummary.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **searchMusic**
> MusicSearch searchMusic(q, page, cursor, limit, genre, mood, instrumental, category, settled)



With a `cursor` parameter (empty for the first page) the answer is `{ items, nextCursor, partial, support }` (Audius first, Jamendo when `settled`, the bundled tracks if both are down). Without one it is the older `{ source, tracks }`. 30 searches a minute per person.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final q = q_example; // String | 
final page = 56; // int | Older contract only
final cursor = cursor_example; // String | Send it (empty for the first page) to get the new paged answer
final limit = 56; // int | 
final genre = genre_example; // String | 
final mood = mood_example; // String | 
final instrumental = instrumental_example; // String | 
final category = ; // MusicCategoryId | A filter chip (Calm, Sleep…) adds that category's filters
final settled = settled_example; // String | true after Enter or a pause in typing: Jamendo joins and the crisis keyword check runs

try {
    final result = api_instance.searchMusic(q, page, cursor, limit, genre, mood, instrumental, category, settled);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->searchMusic: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **q** | **String**|  | 
 **page** | **int**| Older contract only | [optional] 
 **cursor** | **String**| Send it (empty for the first page) to get the new paged answer | [optional] 
 **limit** | **int**|  | [optional] 
 **genre** | **String**|  | [optional] 
 **mood** | **String**|  | [optional] 
 **instrumental** | **String**|  | [optional] 
 **category** | [**MusicCategoryId**](.md)| A filter chip (Calm, Sleep…) adds that category's filters | [optional] 
 **settled** | **String**| true after Enter or a pause in typing: Jamendo joins and the crisis keyword check runs | [optional] 

### Return type

[**MusicSearch**](MusicSearch.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **setTrackOpinion**
> setTrackOpinion(id, setTrackOpinionRequest)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final id = id_example; // String | 
final setTrackOpinionRequest = SetTrackOpinionRequest(); // SetTrackOpinionRequest | 

try {
    api_instance.setTrackOpinion(id, setTrackOpinionRequest);
} catch (e) {
    print('Exception when calling MusicApi->setTrackOpinion: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **setTrackOpinionRequest** | [**SetTrackOpinionRequest**](SetTrackOpinionRequest.md)|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **startListenSession**
> StartListenSession201Response startListenSession(startListenSessionRequest)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final startListenSessionRequest = StartListenSessionRequest(); // StartListenSessionRequest | 

try {
    final result = api_instance.startListenSession(startListenSessionRequest);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->startListenSession: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **startListenSessionRequest** | [**StartListenSessionRequest**](StartListenSessionRequest.md)|  | 

### Return type

[**StartListenSession201Response**](StartListenSession201Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **updateListenSession**
> updateListenSession(id, updateListenSessionRequest)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final id = id_example; // String | 
final updateListenSessionRequest = UpdateListenSessionRequest(); // UpdateListenSessionRequest | 

try {
    api_instance.updateListenSession(id, updateListenSessionRequest);
} catch (e) {
    print('Exception when calling MusicApi->updateListenSession: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **updateListenSessionRequest** | [**UpdateListenSessionRequest**](UpdateListenSessionRequest.md)|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **updatePlaylist**
> PlaylistSummary updatePlaylist(id, playlistPatch)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MusicApi();
final id = id_example; // String | 
final playlistPatch = PlaylistPatch(); // PlaylistPatch | 

try {
    final result = api_instance.updatePlaylist(id, playlistPatch);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->updatePlaylist: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **playlistPatch** | [**PlaylistPatch**](PlaylistPatch.md)|  | 

### Return type

[**PlaylistSummary**](PlaylistSummary.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

