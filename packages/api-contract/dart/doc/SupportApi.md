# mindpulse_api.api.SupportApi

## Load the API package
```dart
import 'package:mindpulse_api/api.dart';
```

All URIs are relative to *http://localhost:4000/api/v1*

Method | HTTP request | Description
------------- | ------------- | -------------
[**ackSupportEvent**](SupportApi.md#acksupportevent) | **POST** /support/events/{id}/ack | 
[**getEmergencySupport**](SupportApi.md#getemergencysupport) | **GET** /support/emergency | 


# **ackSupportEvent**
> ackSupportEvent(id)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = SupportApi();
final id = id_example; // String | 

try {
    api_instance.ackSupportEvent(id);
} catch (e) {
    print('Exception when calling SupportApi->ackSupportEvent: $e\n');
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

# **getEmergencySupport**
> EmergencySupport getEmergencySupport(eventId)



Passing eventId logs that the screen was shown for that event.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = SupportApi();
final eventId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 

try {
    final result = api_instance.getEmergencySupport(eventId);
    print(result);
} catch (e) {
    print('Exception when calling SupportApi->getEmergencySupport: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **eventId** | **String**|  | [optional] 

### Return type

[**EmergencySupport**](EmergencySupport.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

