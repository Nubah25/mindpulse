# mindpulse_api.api.JournalApi

## Load the API package
```dart
import 'package:mindpulse_api/api.dart';
```

All URIs are relative to *http://localhost:4000/api/v1*

Method | HTTP request | Description
------------- | ------------- | -------------
[**createTextJournal**](JournalApi.md#createtextjournal) | **POST** /journal/text | 
[**createVoiceJournal**](JournalApi.md#createvoicejournal) | **POST** /journal/voice | 
[**deleteJournal**](JournalApi.md#deletejournal) | **DELETE** /journal/{id} | 
[**getJournalAudioUrl**](JournalApi.md#getjournalaudiourl) | **GET** /journal/{id}/audio-url | 
[**getJournalEntry**](JournalApi.md#getjournalentry) | **GET** /journal/{id} | 
[**getJournalSettings**](JournalApi.md#getjournalsettings) | **GET** /journal/settings | 
[**listJournal**](JournalApi.md#listjournal) | **GET** /journal | 
[**streamJournalAudio**](JournalApi.md#streamjournalaudio) | **GET** /journal-audio/{token} | 
[**updateJournalEntry**](JournalApi.md#updatejournalentry) | **PATCH** /journal/{id} | 


# **createTextJournal**
> JournalResult createTextJournal(createTextJournalRequest)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = JournalApi();
final createTextJournalRequest = CreateTextJournalRequest(); // CreateTextJournalRequest | 

try {
    final result = api_instance.createTextJournal(createTextJournalRequest);
    print(result);
} catch (e) {
    print('Exception when calling JournalApi->createTextJournal: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **createTextJournalRequest** | [**CreateTextJournalRequest**](CreateTextJournalRequest.md)|  | 

### Return type

[**JournalResult**](JournalResult.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **createVoiceJournal**
> JournalResult createVoiceJournal(audio, clientEntryId, durationMs, recordedAt, sha256, title, mood, waveform, source_)



Saves a voice note: the recording itself, kept byte for byte (never transcribed or analysed). Retrying with the same clientEntryId returns the saved entry (200) instead of making a second one. A JSON body (the old transcript upload) is refused with 410 update_app.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = JournalApi();
final audio = BINARY_DATA_HERE; // MultipartFile | M4A/AAC (phones, Safari), WebM/Opus or Ogg/Opus (other browsers).
final clientEntryId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 
final durationMs = 56; // int | 
final recordedAt = 2013-10-20T19:20:30+01:00; // DateTime | 
final sha256 = sha256_example; // String | Hex SHA-256 of the audio file, checked on arrival.
final title = title_example; // String | 
final mood = 56; // int | 
final waveform = waveform_example; // String | JSON array of up to 200 peaks between 0 and 1.
final source_ = source__example; // String | 

try {
    final result = api_instance.createVoiceJournal(audio, clientEntryId, durationMs, recordedAt, sha256, title, mood, waveform, source_);
    print(result);
} catch (e) {
    print('Exception when calling JournalApi->createVoiceJournal: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **audio** | **MultipartFile**| M4A/AAC (phones, Safari), WebM/Opus or Ogg/Opus (other browsers). | 
 **clientEntryId** | **String**|  | 
 **durationMs** | **int**|  | 
 **recordedAt** | **DateTime**|  | 
 **sha256** | **String**| Hex SHA-256 of the audio file, checked on arrival. | 
 **title** | **String**|  | [optional] 
 **mood** | **int**|  | [optional] 
 **waveform** | **String**| JSON array of up to 200 peaks between 0 and 1. | [optional] 
 **source_** | **String**|  | [optional] 

### Return type

[**JournalResult**](JournalResult.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: multipart/form-data
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **deleteJournal**
> deleteJournal(id)



Deletes the entry and every stored copy of its recording.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = JournalApi();
final id = id_example; // String | 

try {
    api_instance.deleteJournal(id);
} catch (e) {
    print('Exception when calling JournalApi->deleteJournal: $e\n');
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

# **getJournalAudioUrl**
> GetJournalAudioUrl200Response getJournalAudioUrl(id, variant)



A private link to the recording that works for about 10 minutes. `original` downloads the file as recorded.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = JournalApi();
final id = id_example; // String | 
final variant = variant_example; // String | 

try {
    final result = api_instance.getJournalAudioUrl(id, variant);
    print(result);
} catch (e) {
    print('Exception when calling JournalApi->getJournalAudioUrl: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **variant** | **String**|  | [optional] [default to 'playback']

### Return type

[**GetJournalAudioUrl200Response**](GetJournalAudioUrl200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getJournalEntry**
> JournalEntry getJournalEntry(id)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = JournalApi();
final id = id_example; // String | 

try {
    final result = api_instance.getJournalEntry(id);
    print(result);
} catch (e) {
    print('Exception when calling JournalApi->getJournalEntry: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 

### Return type

[**JournalEntry**](JournalEntry.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getJournalSettings**
> GetJournalSettings200Response getJournalSettings()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = JournalApi();

try {
    final result = api_instance.getJournalSettings();
    print(result);
} catch (e) {
    print('Exception when calling JournalApi->getJournalSettings: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**GetJournalSettings200Response**](GetJournalSettings200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listJournal**
> List<JournalEntry> listJournal(limit, type, cursor)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = JournalApi();
final limit = 56; // int | 
final type = type_example; // String | 
final cursor = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | The id of the last entry already shown; returns the entries after it.

try {
    final result = api_instance.listJournal(limit, type, cursor);
    print(result);
} catch (e) {
    print('Exception when calling JournalApi->listJournal: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **limit** | **int**|  | [optional] [default to 20]
 **type** | **String**|  | [optional] [default to 'all']
 **cursor** | **String**| The id of the last entry already shown; returns the entries after it. | [optional] 

### Return type

[**List<JournalEntry>**](JournalEntry.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **streamJournalAudio**
> MultipartFile streamJournalAudio(token, download)



Streams a recording from a signed link (from /journal/{id}/audio-url). Supports Range requests (206) so players can seek. Cache-Control is private, no-store.

### Example
```dart
import 'package:mindpulse_api/api.dart';

final api_instance = JournalApi();
final token = token_example; // String | 
final download = download_example; // String | 

try {
    final result = api_instance.streamJournalAudio(token, download);
    print(result);
} catch (e) {
    print('Exception when calling JournalApi->streamJournalAudio: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **token** | **String**|  | 
 **download** | **String**|  | [optional] 

### Return type

[**MultipartFile**](MultipartFile.md)

### Authorization

No authorization required

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: audio/*, application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **updateJournalEntry**
> JournalEntry updateJournalEntry(id, updateJournalEntryRequest)



A voice note's title and mood. The title is checked for crisis words.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = JournalApi();
final id = id_example; // String | 
final updateJournalEntryRequest = UpdateJournalEntryRequest(); // UpdateJournalEntryRequest | 

try {
    final result = api_instance.updateJournalEntry(id, updateJournalEntryRequest);
    print(result);
} catch (e) {
    print('Exception when calling JournalApi->updateJournalEntry: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **updateJournalEntryRequest** | [**UpdateJournalEntryRequest**](UpdateJournalEntryRequest.md)|  | 

### Return type

[**JournalEntry**](JournalEntry.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

