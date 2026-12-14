# mindpulse_api.api.GamesApi

## Load the API package
```dart
import 'package:mindpulse_api/api.dart';
```

All URIs are relative to *http://localhost:4000/api/v1*

Method | HTTP request | Description
------------- | ------------- | -------------
[**createGameSession**](GamesApi.md#creategamesession) | **POST** /games/{id}/sessions | 
[**getGameConfig**](GamesApi.md#getgameconfig) | **GET** /games/{id}/config | 
[**getGameSettings**](GamesApi.md#getgamesettings) | **GET** /games/settings | 
[**listAllGameSessions**](GamesApi.md#listallgamesessions) | **GET** /games/sessions | 
[**listGameProgress**](GamesApi.md#listgameprogress) | **GET** /games/progress | 
[**listGameSessions**](GamesApi.md#listgamesessions) | **GET** /games/{id}/sessions | 
[**listGames**](GamesApi.md#listgames) | **GET** /games | 
[**saveGameProgress**](GamesApi.md#savegameprogress) | **PUT** /games/progress/{gameId} | 
[**saveGameSettings**](GamesApi.md#savegamesettings) | **PUT** /games/settings | 
[**uploadGameSessions**](GamesApi.md#uploadgamesessions) | **POST** /games/sessions | 


# **createGameSession**
> GameSessionResult createGameSession(id, gameSessionInput)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = GamesApi();
final id = id_example; // String | 
final gameSessionInput = GameSessionInput(); // GameSessionInput | 

try {
    final result = api_instance.createGameSession(id, gameSessionInput);
    print(result);
} catch (e) {
    print('Exception when calling GamesApi->createGameSession: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **gameSessionInput** | [**GameSessionInput**](GameSessionInput.md)|  | 

### Return type

[**GameSessionResult**](GameSessionResult.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getGameConfig**
> GameConfig getGameConfig(id)



One game's content with an ETag; send If-None-Match to get 304 when it hasn't changed.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = GamesApi();
final id = id_example; // String | 

try {
    final result = api_instance.getGameConfig(id);
    print(result);
} catch (e) {
    print('Exception when calling GamesApi->getGameConfig: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 

### Return type

[**GameConfig**](GameConfig.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getGameSettings**
> GameSettings getGameSettings()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = GamesApi();

try {
    final result = api_instance.getGameSettings();
    print(result);
} catch (e) {
    print('Exception when calling GamesApi->getGameSettings: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**GameSettings**](GameSettings.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listAllGameSessions**
> List<GameHistoryItem> listAllGameSessions(limit)



The person's history across every game, including retired games (labelled).

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = GamesApi();
final limit = 56; // int | 

try {
    final result = api_instance.listAllGameSessions(limit);
    print(result);
} catch (e) {
    print('Exception when calling GamesApi->listAllGameSessions: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **limit** | **int**|  | [optional] 

### Return type

[**List<GameHistoryItem>**](GameHistoryItem.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listGameProgress**
> List<GameProgress> listGameProgress()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = GamesApi();

try {
    final result = api_instance.listGameProgress();
    print(result);
} catch (e) {
    print('Exception when calling GamesApi->listGameProgress: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**List<GameProgress>**](GameProgress.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listGameSessions**
> List<GameSession> listGameSessions(id, limit)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = GamesApi();
final id = id_example; // String | 
final limit = 56; // int | 

try {
    final result = api_instance.listGameSessions(id, limit);
    print(result);
} catch (e) {
    print('Exception when calling GamesApi->listGameSessions: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **limit** | **int**|  | [optional] 

### Return type

[**List<GameSession>**](GameSession.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listGames**
> List<Game> listGames()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = GamesApi();

try {
    final result = api_instance.listGames();
    print(result);
} catch (e) {
    print('Exception when calling GamesApi->listGames: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**List<Game>**](Game.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **saveGameProgress**
> GameProgress saveGameProgress(gameId, gameProgressInput)



Last write wins by the client's updatedAt.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = GamesApi();
final gameId = gameId_example; // String | 
final gameProgressInput = GameProgressInput(); // GameProgressInput | 

try {
    final result = api_instance.saveGameProgress(gameId, gameProgressInput);
    print(result);
} catch (e) {
    print('Exception when calling GamesApi->saveGameProgress: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **gameId** | **String**|  | 
 **gameProgressInput** | [**GameProgressInput**](GameProgressInput.md)|  | 

### Return type

[**GameProgress**](GameProgress.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **saveGameSettings**
> GameSettings saveGameSettings(gameSettingsInput)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = GamesApi();
final gameSettingsInput = GameSettingsInput(); // GameSettingsInput | 

try {
    final result = api_instance.saveGameSettings(gameSettingsInput);
    print(result);
} catch (e) {
    print('Exception when calling GamesApi->saveGameSettings: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **gameSettingsInput** | [**GameSettingsInput**](GameSettingsInput.md)|  | 

### Return type

[**GameSettings**](GameSettings.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **uploadGameSessions**
> GameSessionBatchResult uploadGameSessions(uploadGameSessionsRequest)



A batch of sessions (the offline queue). Idempotent by clientId; each item is created, a duplicate, or rejected.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = GamesApi();
final uploadGameSessionsRequest = UploadGameSessionsRequest(); // UploadGameSessionsRequest | 

try {
    final result = api_instance.uploadGameSessions(uploadGameSessionsRequest);
    print(result);
} catch (e) {
    print('Exception when calling GamesApi->uploadGameSessions: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **uploadGameSessionsRequest** | [**UploadGameSessionsRequest**](UploadGameSessionsRequest.md)|  | 

### Return type

[**GameSessionBatchResult**](GameSessionBatchResult.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

