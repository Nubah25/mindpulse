# mindpulse_api.api.AdminApi

## Load the API package
```dart
import 'package:mindpulse_api/api.dart';
```

All URIs are relative to *http://localhost:4000/api/v1*

Method | HTTP request | Description
------------- | ------------- | -------------
[**adminAnalytics**](AdminApi.md#adminanalytics) | **GET** /admin/analytics | 
[**adminAuditLogs**](AdminApi.md#adminauditlogs) | **GET** /admin/audit-logs | 
[**adminCreateCrisisKeyword**](AdminApi.md#admincreatecrisiskeyword) | **POST** /admin/crisis-keywords | 
[**adminCreateHelpline**](AdminApi.md#admincreatehelpline) | **POST** /admin/helplines | 
[**adminCreateQuestionSetVersion**](AdminApi.md#admincreatequestionsetversion) | **POST** /admin/question-sets | 
[**adminDeleteCrisisKeyword**](AdminApi.md#admindeletecrisiskeyword) | **DELETE** /admin/crisis-keywords/{id} | 
[**adminDeleteHelpline**](AdminApi.md#admindeletehelpline) | **DELETE** /admin/helplines/{id} | 
[**adminListCrisisKeywords**](AdminApi.md#adminlistcrisiskeywords) | **GET** /admin/crisis-keywords | 
[**adminListGames**](AdminApi.md#adminlistgames) | **GET** /admin/games | 
[**adminListHelplines**](AdminApi.md#adminlisthelplines) | **GET** /admin/helplines | 
[**adminListQuestionSets**](AdminApi.md#adminlistquestionsets) | **GET** /admin/question-sets | 
[**adminModelReports**](AdminApi.md#adminmodelreports) | **GET** /admin/model-reports | 
[**adminModeration**](AdminApi.md#adminmoderation) | **GET** /admin/moderation | 
[**adminUpdateCrisisKeyword**](AdminApi.md#adminupdatecrisiskeyword) | **PUT** /admin/crisis-keywords/{id} | 
[**adminUpdateGameConfig**](AdminApi.md#adminupdategameconfig) | **PUT** /admin/games/{id}/config | 
[**adminUpdateHelpline**](AdminApi.md#adminupdatehelpline) | **PUT** /admin/helplines/{id} | 
[**approveMedicine**](AdminApi.md#approvemedicine) | **POST** /admin/medicine-library/{id}/approve | 
[**createMedicine**](AdminApi.md#createmedicine) | **POST** /admin/medicine-library | 
[**getPrescriptionFile**](AdminApi.md#getprescriptionfile) | **GET** /admin/prescription-reviews/{id}/file | 
[**listMedicineLibrary**](AdminApi.md#listmedicinelibrary) | **GET** /admin/medicine-library | 
[**listPrescriptionReviews**](AdminApi.md#listprescriptionreviews) | **GET** /admin/prescription-reviews | 
[**redraftMedicine**](AdminApi.md#redraftmedicine) | **POST** /admin/medicine-library/{id}/redraft | 
[**retireMedicine**](AdminApi.md#retiremedicine) | **POST** /admin/medicine-library/{id}/retire | 
[**returnMedicine**](AdminApi.md#returnmedicine) | **POST** /admin/medicine-library/{id}/return | 
[**reviewPrescription**](AdminApi.md#reviewprescription) | **POST** /admin/prescription-reviews/{id} | 
[**submitMedicineForReview**](AdminApi.md#submitmedicineforreview) | **POST** /admin/medicine-library/{id}/submit-review | 
[**updateMedicine**](AdminApi.md#updatemedicine) | **PUT** /admin/medicine-library/{id} | 


# **adminAnalytics**
> adminAnalytics()



Anonymised aggregates; groups under 10 users are hidden.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();

try {
    api_instance.adminAnalytics();
} catch (e) {
    print('Exception when calling AdminApi->adminAnalytics: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: Not defined

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminAuditLogs**
> adminAuditLogs()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();

try {
    api_instance.adminAuditLogs();
} catch (e) {
    print('Exception when calling AdminApi->adminAuditLogs: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: Not defined

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminCreateCrisisKeyword**
> CrisisKeyword adminCreateCrisisKeyword(crisisKeywordInput)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final crisisKeywordInput = CrisisKeywordInput(); // CrisisKeywordInput | 

try {
    final result = api_instance.adminCreateCrisisKeyword(crisisKeywordInput);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminCreateCrisisKeyword: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **crisisKeywordInput** | [**CrisisKeywordInput**](CrisisKeywordInput.md)|  | 

### Return type

[**CrisisKeyword**](CrisisKeyword.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminCreateHelpline**
> Helpline adminCreateHelpline(helplineInput)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final helplineInput = HelplineInput(); // HelplineInput | 

try {
    final result = api_instance.adminCreateHelpline(helplineInput);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminCreateHelpline: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **helplineInput** | [**HelplineInput**](HelplineInput.md)|  | 

### Return type

[**Helpline**](Helpline.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminCreateQuestionSetVersion**
> adminCreateQuestionSetVersion()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();

try {
    api_instance.adminCreateQuestionSetVersion();
} catch (e) {
    print('Exception when calling AdminApi->adminCreateQuestionSetVersion: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: Not defined

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminDeleteCrisisKeyword**
> adminDeleteCrisisKeyword(id)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final id = id_example; // String | 

try {
    api_instance.adminDeleteCrisisKeyword(id);
} catch (e) {
    print('Exception when calling AdminApi->adminDeleteCrisisKeyword: $e\n');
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
 - **Accept**: Not defined

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminDeleteHelpline**
> adminDeleteHelpline(id)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final id = id_example; // String | 

try {
    api_instance.adminDeleteHelpline(id);
} catch (e) {
    print('Exception when calling AdminApi->adminDeleteHelpline: $e\n');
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
 - **Accept**: Not defined

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminListCrisisKeywords**
> List<CrisisKeyword> adminListCrisisKeywords()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();

try {
    final result = api_instance.adminListCrisisKeywords();
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminListCrisisKeywords: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**List<CrisisKeyword>**](CrisisKeyword.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminListGames**
> List<Game> adminListGames()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();

try {
    final result = api_instance.adminListGames();
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminListGames: $e\n');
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

# **adminListHelplines**
> List<Helpline> adminListHelplines()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();

try {
    final result = api_instance.adminListHelplines();
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminListHelplines: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**List<Helpline>**](Helpline.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminListQuestionSets**
> adminListQuestionSets()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();

try {
    api_instance.adminListQuestionSets();
} catch (e) {
    print('Exception when calling AdminApi->adminListQuestionSets: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: Not defined

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminModelReports**
> adminModelReports()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();

try {
    api_instance.adminModelReports();
} catch (e) {
    print('Exception when calling AdminApi->adminModelReports: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: Not defined

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminModeration**
> adminModeration()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();

try {
    api_instance.adminModeration();
} catch (e) {
    print('Exception when calling AdminApi->adminModeration: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: Not defined

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminUpdateCrisisKeyword**
> CrisisKeyword adminUpdateCrisisKeyword(id, crisisKeywordInput)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final id = id_example; // String | 
final crisisKeywordInput = CrisisKeywordInput(); // CrisisKeywordInput | 

try {
    final result = api_instance.adminUpdateCrisisKeyword(id, crisisKeywordInput);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminUpdateCrisisKeyword: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **crisisKeywordInput** | [**CrisisKeywordInput**](CrisisKeywordInput.md)|  | 

### Return type

[**CrisisKeyword**](CrisisKeyword.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminUpdateGameConfig**
> Game adminUpdateGameConfig(id, adminUpdateGameConfigRequest)



Must keep every existing top-level key with the same JSON type; lists cannot be emptied.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final id = id_example; // String | 
final adminUpdateGameConfigRequest = AdminUpdateGameConfigRequest(); // AdminUpdateGameConfigRequest | 

try {
    final result = api_instance.adminUpdateGameConfig(id, adminUpdateGameConfigRequest);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminUpdateGameConfig: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **adminUpdateGameConfigRequest** | [**AdminUpdateGameConfigRequest**](AdminUpdateGameConfigRequest.md)|  | 

### Return type

[**Game**](Game.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminUpdateHelpline**
> Helpline adminUpdateHelpline(id, helplineInput)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final id = id_example; // String | 
final helplineInput = HelplineInput(); // HelplineInput | 

try {
    final result = api_instance.adminUpdateHelpline(id, helplineInput);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminUpdateHelpline: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **helplineInput** | [**HelplineInput**](HelplineInput.md)|  | 

### Return type

[**Helpline**](Helpline.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **approveMedicine**
> MedicineLibraryItem approveMedicine(id)



Pharmacist reviewer only: in_review → approved. Prescription-only items are refused.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final id = id_example; // String | 

try {
    final result = api_instance.approveMedicine(id);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->approveMedicine: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 

### Return type

[**MedicineLibraryItem**](MedicineLibraryItem.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **createMedicine**
> MedicineLibraryItem createMedicine(medicineLibraryInput)



Admin only; creates a draft.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final medicineLibraryInput = MedicineLibraryInput(); // MedicineLibraryInput | 

try {
    final result = api_instance.createMedicine(medicineLibraryInput);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->createMedicine: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **medicineLibraryInput** | [**MedicineLibraryInput**](MedicineLibraryInput.md)|  | 

### Return type

[**MedicineLibraryItem**](MedicineLibraryItem.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getPrescriptionFile**
> MultipartFile getPrescriptionFile(id)



Audit-logged.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final id = id_example; // String | 

try {
    final result = api_instance.getPrescriptionFile(id);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->getPrescriptionFile: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 

### Return type

[**MultipartFile**](MultipartFile.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/octet-stream, application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listMedicineLibrary**
> List<MedicineLibraryItem> listMedicineLibrary(status)



Admins and pharmacist reviewers.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final status = status_example; // String | 

try {
    final result = api_instance.listMedicineLibrary(status);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->listMedicineLibrary: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **status** | **String**|  | [optional] 

### Return type

[**List<MedicineLibraryItem>**](MedicineLibraryItem.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listPrescriptionReviews**
> List<PrescriptionReview> listPrescriptionReviews(status)



Pharmacist reviewer only. First name, age, listed medicines and reminders — nothing else.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final status = status_example; // String | 

try {
    final result = api_instance.listPrescriptionReviews(status);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->listPrescriptionReviews: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **status** | **String**|  | [optional] 

### Return type

[**List<PrescriptionReview>**](PrescriptionReview.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **redraftMedicine**
> MedicineLibraryItem redraftMedicine(id)



Admin only: retired → draft.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final id = id_example; // String | 

try {
    final result = api_instance.redraftMedicine(id);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->redraftMedicine: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 

### Return type

[**MedicineLibraryItem**](MedicineLibraryItem.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **retireMedicine**
> MedicineLibraryItem retireMedicine(id)



Admin or reviewer: hides the item from patients.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final id = id_example; // String | 

try {
    final result = api_instance.retireMedicine(id);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->retireMedicine: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 

### Return type

[**MedicineLibraryItem**](MedicineLibraryItem.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **returnMedicine**
> MedicineLibraryItem returnMedicine(id, returnMedicineRequest)



Pharmacist reviewer only: in_review → draft, with a note.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final id = id_example; // String | 
final returnMedicineRequest = ReturnMedicineRequest(); // ReturnMedicineRequest | 

try {
    final result = api_instance.returnMedicine(id, returnMedicineRequest);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->returnMedicine: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **returnMedicineRequest** | [**ReturnMedicineRequest**](ReturnMedicineRequest.md)|  | 

### Return type

[**MedicineLibraryItem**](MedicineLibraryItem.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **reviewPrescription**
> ReviewPrescription200Response reviewPrescription(id, reviewPrescriptionRequest)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final id = id_example; // String | 
final reviewPrescriptionRequest = ReviewPrescriptionRequest(); // ReviewPrescriptionRequest | 

try {
    final result = api_instance.reviewPrescription(id, reviewPrescriptionRequest);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->reviewPrescription: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **reviewPrescriptionRequest** | [**ReviewPrescriptionRequest**](ReviewPrescriptionRequest.md)|  | [optional] 

### Return type

[**ReviewPrescription200Response**](ReviewPrescription200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **submitMedicineForReview**
> MedicineLibraryItem submitMedicineForReview(id)



Admin only: draft → in_review.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final id = id_example; // String | 

try {
    final result = api_instance.submitMedicineForReview(id);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->submitMedicineForReview: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 

### Return type

[**MedicineLibraryItem**](MedicineLibraryItem.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **updateMedicine**
> MedicineLibraryItem updateMedicine(id, medicineLibraryInput)



Admin only; drafts only.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = AdminApi();
final id = id_example; // String | 
final medicineLibraryInput = MedicineLibraryInput(); // MedicineLibraryInput | 

try {
    final result = api_instance.updateMedicine(id, medicineLibraryInput);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->updateMedicine: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **medicineLibraryInput** | [**MedicineLibraryInput**](MedicineLibraryInput.md)|  | 

### Return type

[**MedicineLibraryItem**](MedicineLibraryItem.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

