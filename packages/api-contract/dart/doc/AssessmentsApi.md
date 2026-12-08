# mindpulse_api.api.AssessmentsApi

## Load the API package
```dart
import 'package:mindpulse_api/api.dart';
```

All URIs are relative to *http://localhost:4000/api/v1*

Method | HTTP request | Description
------------- | ------------- | -------------
[**getDueAssessments**](AssessmentsApi.md#getdueassessments) | **GET** /assessments/due | 
[**listAssessments**](AssessmentsApi.md#listassessments) | **GET** /assessments | 
[**submitAssessment**](AssessmentsApi.md#submitassessment) | **POST** /assessments | 


# **getDueAssessments**
> AssessmentsDue getDueAssessments()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AssessmentsApi();

try {
    final result = api_instance.getDueAssessments();
    print(result);
} catch (e) {
    print('Exception when calling AssessmentsApi->getDueAssessments: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**AssessmentsDue**](AssessmentsDue.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listAssessments**
> List<AssessmentSummary> listAssessments()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AssessmentsApi();

try {
    final result = api_instance.listAssessments();
    print(result);
} catch (e) {
    print('Exception when calling AssessmentsApi->listAssessments: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**List<AssessmentSummary>**](AssessmentSummary.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **submitAssessment**
> AssessmentResult submitAssessment(assessmentSubmit)



Monthly PHQ-9 + GAD-7. Item 9 > 0 returns an emergency supportEvent; \"worsening\" returns extra support.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AssessmentsApi();
final assessmentSubmit = AssessmentSubmit(); // AssessmentSubmit | 

try {
    final result = api_instance.submitAssessment(assessmentSubmit);
    print(result);
} catch (e) {
    print('Exception when calling AssessmentsApi->submitAssessment: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **assessmentSubmit** | [**AssessmentSubmit**](AssessmentSubmit.md)|  | 

### Return type

[**AssessmentResult**](AssessmentResult.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

