# mindpulse_api.api.RealtimeApi

## Load the API package
```dart
import 'package:mindpulse_api/api.dart';
```

All URIs are relative to *http://localhost:4000/api/v1*

Method | HTTP request | Description
------------- | ------------- | -------------
[**getRealtimeInfo**](RealtimeApi.md#getrealtimeinfo) | **GET** /realtime | 


# **getRealtimeInfo**
> GetRealtimeInfo200Response getRealtimeInfo()



Whether the server offers Socket.IO realtime sync (false on serverless hosts). If enabled, connect to `path` with `auth: { token: <access token> }`; the server emits `event` ({ topic, at }) to the room user:{id} after any write by that user.

### Example
```dart
import 'package:mindpulse_api/api.dart';

final api_instance = RealtimeApi();

try {
    final result = api_instance.getRealtimeInfo();
    print(result);
} catch (e) {
    print('Exception when calling RealtimeApi->getRealtimeInfo: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**GetRealtimeInfo200Response**](GetRealtimeInfo200Response.md)

### Authorization

No authorization required

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

