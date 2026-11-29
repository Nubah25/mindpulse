# mindpulse_api.api.SafeboxApi

## Load the API package
```dart
import 'package:mindpulse_api/api.dart';
```

All URIs are relative to *http://localhost:4000/api/v1*

Method | HTTP request | Description
------------- | ------------- | -------------
[**createSafeboxMeta**](SafeboxApi.md#createsafeboxmeta) | **POST** /safebox/meta | 
[**deleteSafeboxMeta**](SafeboxApi.md#deletesafeboxmeta) | **DELETE** /safebox/meta/{id} | 
[**listSafeboxMeta**](SafeboxApi.md#listsafeboxmeta) | **GET** /safebox/meta | 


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

