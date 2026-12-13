# mindpulse_api.api.CheckinsApi

## Load the API package
```dart
import 'package:mindpulse_api/api.dart';
```

All URIs are relative to *http://localhost:4000/api/v1*

Method | HTTP request | Description
------------- | ------------- | -------------
[**getActiveQuestionSet**](CheckinsApi.md#getactivequestionset) | **GET** /question-sets/{type}/active | 
[**getNextCheckin**](CheckinsApi.md#getnextcheckin) | **GET** /checkins/next | 
[**listCheckins**](CheckinsApi.md#listcheckins) | **GET** /checkins | 
[**submitCheckin**](CheckinsApi.md#submitcheckin) | **POST** /checkins | 


# **getActiveQuestionSet**
> QuestionSet getActiveQuestionSet(type)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = CheckinsApi();
final type = type_example; // String | 

try {
    final result = api_instance.getActiveQuestionSet(type);
    print(result);
} catch (e) {
    print('Exception when calling CheckinsApi->getActiveQuestionSet: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **type** | **String**|  | 

### Return type

[**QuestionSet**](QuestionSet.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getNextCheckin**
> CheckinNext getNextCheckin(kind)



Old check-in endpoint, kept for one release. kind=daily → 410 Gone (the daily check-in was removed); kind=weekly → the five Weekly Progress questions (alias). Use /weekly-progress.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = CheckinsApi();
final kind = kind_example; // String | 

try {
    final result = api_instance.getNextCheckin(kind);
    print(result);
} catch (e) {
    print('Exception when calling CheckinsApi->getNextCheckin: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **kind** | **String**|  | 

### Return type

[**CheckinNext**](CheckinNext.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listCheckins**
> List<CheckinSummary> listCheckins(kind, days)



Past records, including legacy daily and weekly check-ins (kept for history).

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = CheckinsApi();
final kind = kind_example; // String | 
final days = 56; // int | 

try {
    final result = api_instance.listCheckins(kind, days);
    print(result);
} catch (e) {
    print('Exception when calling CheckinsApi->listCheckins: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **kind** | **String**|  | [optional] 
 **days** | **int**|  | [optional] [default to 30]

### Return type

[**List<CheckinSummary>**](CheckinSummary.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **submitCheckin**
> CheckinResult submitCheckin(checkinSubmit)



Weekly Q5 > 0 returns an emergency supportEvent.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = CheckinsApi();
final checkinSubmit = CheckinSubmit(); // CheckinSubmit | 

try {
    final result = api_instance.submitCheckin(checkinSubmit);
    print(result);
} catch (e) {
    print('Exception when calling CheckinsApi->submitCheckin: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **checkinSubmit** | [**CheckinSubmit**](CheckinSubmit.md)|  | 

### Return type

[**CheckinResult**](CheckinResult.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

