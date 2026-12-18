# mindpulse_api.api.SafeboxApi

## Load the API package
```dart
import 'package:mindpulse_api/api.dart';
```

All URIs are relative to *http://localhost:4000/api/v1*

Method | HTTP request | Description
------------- | ------------- | -------------
[**createSafeboxMeta**](SafeboxApi.md#createsafeboxmeta) | **POST** /safebox/meta | 
[**deleteSafeboxItem**](SafeboxApi.md#deletesafeboxitem) | **DELETE** /safebox/items/{itemId} | 
[**deleteSafeboxMeta**](SafeboxApi.md#deletesafeboxmeta) | **DELETE** /safebox/meta/{id} | 
[**getSafeboxFile**](SafeboxApi.md#getsafeboxfile) | **GET** /safebox/items/{itemId}/file | 
[**listSafeboxItems**](SafeboxApi.md#listsafeboxitems) | **GET** /safebox/items | 
[**listSafeboxMeta**](SafeboxApi.md#listsafeboxmeta) | **GET** /safebox/meta | 
[**putSafeboxItem**](SafeboxApi.md#putsafeboxitem) | **PUT** /safebox/items/{itemId} | 
[**uploadSafeboxFile**](SafeboxApi.md#uploadsafeboxfile) | **POST** /safebox/items/{itemId}/file | 


# **createSafeboxMeta**
> SafeboxItem createSafeboxMeta(safeboxItemInput)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = SafeboxApi();
final safeboxItemInput = SafeboxItemInput(); // SafeboxItemInput | 

try {
    final result = api_instance.createSafeboxMeta(safeboxItemInput);
    print(result);
} catch (e) {
    print('Exception when calling SafeboxApi->createSafeboxMeta: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **safeboxItemInput** | [**SafeboxItemInput**](SafeboxItemInput.md)|  | 

### Return type

[**SafeboxItem**](SafeboxItem.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **deleteSafeboxItem**
> deleteSafeboxItem(itemId)



Safe to repeat.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = SafeboxApi();
final itemId = itemId_example; // String | 

try {
    api_instance.deleteSafeboxItem(itemId);
} catch (e) {
    print('Exception when calling SafeboxApi->deleteSafeboxItem: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **itemId** | **String**|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: Not defined

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **deleteSafeboxMeta**
> deleteSafeboxMeta(id)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = SafeboxApi();
final id = id_example; // String | 

try {
    api_instance.deleteSafeboxMeta(id);
} catch (e) {
    print('Exception when calling SafeboxApi->deleteSafeboxMeta: $e\n');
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

# **getSafeboxFile**
> MultipartFile getSafeboxFile(itemId)



The file, only to its owner.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = SafeboxApi();
final itemId = itemId_example; // String | 

try {
    final result = api_instance.getSafeboxFile(itemId);
    print(result);
} catch (e) {
    print('Exception when calling SafeboxApi->getSafeboxFile: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **itemId** | **String**|  | 

### Return type

[**MultipartFile**](MultipartFile.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/octet-stream, application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listSafeboxItems**
> SafeboxContentPage listSafeboxItems(updatedSince)



This account's Safe Box items with their text, newest first. With updatedSince, only what changed after it, deletions included (deleted true).

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = SafeboxApi();
final updatedSince = 2013-10-20T19:20:30+01:00; // DateTime | 

try {
    final result = api_instance.listSafeboxItems(updatedSince);
    print(result);
} catch (e) {
    print('Exception when calling SafeboxApi->listSafeboxItems: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **updatedSince** | **DateTime**|  | [optional] 

### Return type

[**SafeboxContentPage**](SafeboxContentPage.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listSafeboxMeta**
> List<SafeboxItem> listSafeboxMeta()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = SafeboxApi();

try {
    final result = api_instance.listSafeboxMeta();
    print(result);
} catch (e) {
    print('Exception when calling SafeboxApi->listSafeboxMeta: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**List<SafeboxItem>**](SafeboxItem.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **putSafeboxItem**
> SafeboxContent putSafeboxItem(itemId, safeboxContentInput)



Create or update; safe to repeat. The id is made by the device. An item deleted on another device stays deleted (200 with deleted true).

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = SafeboxApi();
final itemId = itemId_example; // String | 
final safeboxContentInput = SafeboxContentInput(); // SafeboxContentInput | 

try {
    final result = api_instance.putSafeboxItem(itemId, safeboxContentInput);
    print(result);
} catch (e) {
    print('Exception when calling SafeboxApi->putSafeboxItem: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **itemId** | **String**|  | 
 **safeboxContentInput** | [**SafeboxContentInput**](SafeboxContentInput.md)|  | 

### Return type

[**SafeboxContent**](SafeboxContent.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **uploadSafeboxFile**
> SafeboxContent uploadSafeboxFile(itemId, body)



The photo or voice note as the raw body, with its own Content-Type (image/_* or audio/_*, up to 4 MB). Replaces an earlier file.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = SafeboxApi();
final itemId = itemId_example; // String | 
final body = MultipartFile(); // MultipartFile | 

try {
    final result = api_instance.uploadSafeboxFile(itemId, body);
    print(result);
} catch (e) {
    print('Exception when calling SafeboxApi->uploadSafeboxFile: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **itemId** | **String**|  | 
 **body** | **MultipartFile**|  | 

### Return type

[**SafeboxContent**](SafeboxContent.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/octet-stream
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

