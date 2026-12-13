# mindpulse_api.api.WeeklyProgressApi

## Load the API package
```dart
import 'package:mindpulse_api/api.dart';
```

All URIs are relative to *http://localhost:4000/api/v1*

Method | HTTP request | Description
------------- | ------------- | -------------
[**getWeeklyProgressHistory**](WeeklyProgressApi.md#getweeklyprogresshistory) | **GET** /weekly-progress/history | 
[**getWeeklyProgressQuestions**](WeeklyProgressApi.md#getweeklyprogressquestions) | **GET** /weekly-progress/questions | 
[**getWeeklyProgressStatus**](WeeklyProgressApi.md#getweeklyprogressstatus) | **GET** /weekly-progress/status | 
[**getWeeklyReminder**](WeeklyProgressApi.md#getweeklyreminder) | **GET** /me/reminders/weekly | 
[**submitWeeklyProgress**](WeeklyProgressApi.md#submitweeklyprogress) | **POST** /weekly-progress | 
[**updateWeeklyReminder**](WeeklyProgressApi.md#updateweeklyreminder) | **PUT** /me/reminders/weekly | 


# **getWeeklyProgressHistory**
> WeeklyProgressHistory getWeeklyProgressHistory(weeks)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = WeeklyProgressApi();
final weeks = 56; // int | 

try {
    final result = api_instance.getWeeklyProgressHistory(weeks);
    print(result);
} catch (e) {
    print('Exception when calling WeeklyProgressApi->getWeeklyProgressHistory: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **weeks** | **int**|  | [optional] [default to 12]

### Return type

[**WeeklyProgressHistory**](WeeklyProgressHistory.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getWeeklyProgressQuestions**
> WeeklyProgressQuestions getWeeklyProgressQuestions()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = WeeklyProgressApi();

try {
    final result = api_instance.getWeeklyProgressQuestions();
    print(result);
} catch (e) {
    print('Exception when calling WeeklyProgressApi->getWeeklyProgressQuestions: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**WeeklyProgressQuestions**](WeeklyProgressQuestions.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getWeeklyProgressStatus**
> WeeklyProgressStatus getWeeklyProgressStatus()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = WeeklyProgressApi();

try {
    final result = api_instance.getWeeklyProgressStatus();
    print(result);
} catch (e) {
    print('Exception when calling WeeklyProgressApi->getWeeklyProgressStatus: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**WeeklyProgressStatus**](WeeklyProgressStatus.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getWeeklyReminder**
> WeeklyReminder getWeeklyReminder()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = WeeklyProgressApi();

try {
    final result = api_instance.getWeeklyReminder();
    print(result);
} catch (e) {
    print('Exception when calling WeeklyProgressApi->getWeeklyReminder: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**WeeklyReminder**](WeeklyReminder.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **submitWeeklyProgress**
> WeeklyProgressResult submitWeeklyProgress(weeklyProgressSubmit)



Scored on the server only (never send scores). The safety follow-up is required when mood ≥ 2, overall = Poor (3), or total ≥ 10; \"yes\" opens Emergency Support (an emergency support event).

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = WeeklyProgressApi();
final weeklyProgressSubmit = WeeklyProgressSubmit(); // WeeklyProgressSubmit | 

try {
    final result = api_instance.submitWeeklyProgress(weeklyProgressSubmit);
    print(result);
} catch (e) {
    print('Exception when calling WeeklyProgressApi->submitWeeklyProgress: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **weeklyProgressSubmit** | [**WeeklyProgressSubmit**](WeeklyProgressSubmit.md)|  | 

### Return type

[**WeeklyProgressResult**](WeeklyProgressResult.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **updateWeeklyReminder**
> WeeklyReminder updateWeeklyReminder(updateWeeklyReminderRequest)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = WeeklyProgressApi();
final updateWeeklyReminderRequest = UpdateWeeklyReminderRequest(); // UpdateWeeklyReminderRequest | 

try {
    final result = api_instance.updateWeeklyReminder(updateWeeklyReminderRequest);
    print(result);
} catch (e) {
    print('Exception when calling WeeklyProgressApi->updateWeeklyReminder: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **updateWeeklyReminderRequest** | [**UpdateWeeklyReminderRequest**](UpdateWeeklyReminderRequest.md)|  | 

### Return type

[**WeeklyReminder**](WeeklyReminder.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

