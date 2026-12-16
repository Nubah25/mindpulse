# mindpulse_api.api.ProfileApi

## Load the API package
```dart
import 'package:mindpulse_api/api.dart';
```

All URIs are relative to *http://localhost:4000/api/v1*

Method | HTTP request | Description
------------- | ------------- | -------------
[**deleteMyAccount**](ProfileApi.md#deletemyaccount) | **DELETE** /me/account | 
[**exportMyData**](ProfileApi.md#exportmydata) | **GET** /me/export | 
[**getProfile**](ProfileApi.md#getprofile) | **GET** /me/profile | 
[**submitOnboarding**](ProfileApi.md#submitonboarding) | **POST** /me/onboarding | 
[**updateProfile**](ProfileApi.md#updateprofile) | **PUT** /me/profile | 


# **deleteMyAccount**
> deleteMyAccount(deleteMyAccountRequest)



\"Delete my data\" (spec §9.5). Patients only; needs the password again. Permanently removes the account and every row about the person in one transaction. The audit log records only that an account was deleted, under a one-way pseudonym.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = ProfileApi();
final deleteMyAccountRequest = DeleteMyAccountRequest(); // DeleteMyAccountRequest | 

try {
    api_instance.deleteMyAccount(deleteMyAccountRequest);
} catch (e) {
    print('Exception when calling ProfileApi->deleteMyAccount: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **deleteMyAccountRequest** | [**DeleteMyAccountRequest**](DeleteMyAccountRequest.md)|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **exportMyData**
> Map<String, Object?> exportMyData()



\"Download my data\". Patients only. Everything MindPulse keeps about the person as one JSON file (Content-Disposition attachment), with encrypted text decrypted for its owner. Left out, and listed in the file's `about.notIncluded`: the password hash, sign-in tokens, push addresses, staff review records, the numbers behind the day labels, and big files (pictures and prescription uploads are listed, not attached). The audit log records that an export happened, never its content.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = ProfileApi();

try {
    final result = api_instance.exportMyData();
    print(result);
} catch (e) {
    print('Exception when calling ProfileApi->exportMyData: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

**Map<String, Object?>**

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getProfile**
> Me getProfile()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = ProfileApi();

try {
    final result = api_instance.getProfile();
    print(result);
} catch (e) {
    print('Exception when calling ProfileApi->getProfile: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**Me**](Me.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **submitOnboarding**
> SubmitOnboarding201Response submitOnboarding(onboardingRequest)



All three sign-up sections in one transaction; creates the baseline assessment. PHQ-9 ≥ 20 or item 9 > 0 returns an emergency supportEvent — the client must open Emergency Support before the home screen. Raw scores are never returned.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = ProfileApi();
final onboardingRequest = OnboardingRequest(); // OnboardingRequest | 

try {
    final result = api_instance.submitOnboarding(onboardingRequest);
    print(result);
} catch (e) {
    print('Exception when calling ProfileApi->submitOnboarding: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **onboardingRequest** | [**OnboardingRequest**](OnboardingRequest.md)|  | 

### Return type

[**SubmitOnboarding201Response**](SubmitOnboarding201Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **updateProfile**
> Me updateProfile(profileUpdate)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = ProfileApi();
final profileUpdate = ProfileUpdate(); // ProfileUpdate | 

try {
    final result = api_instance.updateProfile(profileUpdate);
    print(result);
} catch (e) {
    print('Exception when calling ProfileApi->updateProfile: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **profileUpdate** | [**ProfileUpdate**](ProfileUpdate.md)|  | 

### Return type

[**Me**](Me.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

