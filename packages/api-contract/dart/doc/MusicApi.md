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
[**addYoutubeFavorite**](MusicApi.md#addyoutubefavorite) | **POST** /music/youtube | 
[**createPlaylist**](MusicApi.md#createplaylist) | **POST** /music/playlists | 
[**deleteMusicHistory**](MusicApi.md#deletemusichistory) | **DELETE** /music/history | 
[**deletePlaylist**](MusicApi.md#deleteplaylist) | **DELETE** /music/playlists/{id} | 
[**getMusicInsights**](MusicApi.md#getmusicinsights) | **GET** /music/insights | 
[**getMusicMix**](MusicApi.md#getmusicmix) | **GET** /music/mix | 
[**getPlaylist**](MusicApi.md#getplaylist) | **GET** /music/playlists/{id} | 
[**listMusicFavorites**](MusicApi.md#listmusicfavorites) | **GET** /music/favorites | 
[**listMusicMoods**](MusicApi.md#listmusicmoods) | **GET** /music/moods | 
[**listPlaylists**](MusicApi.md#listplaylists) | **GET** /music/playlists | 
[**removeMusicFavorite**](MusicApi.md#removemusicfavorite) | **DELETE** /music/favorites/{trackId} | 
[**removePlaylistItem**](MusicApi.md#removeplaylistitem) | **DELETE** /music/playlists/{id}/items/{trackId} | 
[**reorderPlaylist**](MusicApi.md#reorderplaylist) | **PUT** /music/playlists/{id}/order | 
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
> AddPlaylistItem201Response addPlaylistItem(id, trackRef)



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
final trackRef = TrackRef(); // TrackRef | 

try {
    final result = api_instance.addPlaylistItem(id, trackRef);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->addPlaylistItem: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **trackRef** | [**TrackRef**](TrackRef.md)|  | 

### Return type

[**AddPlaylistItem201Response**](AddPlaylistItem201Response.md)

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
> PlaylistList listPlaylists()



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
    final result = api_instance.listPlaylists();
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->listPlaylists: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**PlaylistList**](PlaylistList.md)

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

# **searchMusic**
> MusicSearch searchMusic(q, page)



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
final page = 56; // int | 

try {
    final result = api_instance.searchMusic(q, page);
    print(result);
} catch (e) {
    print('Exception when calling MusicApi->searchMusic: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **q** | **String**|  | 
 **page** | **int**|  | [optional] 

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

