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
[**adminBlockMusic**](AdminApi.md#adminblockmusic) | **POST** /admin/music/blocked | 
[**adminCheckMoodCanvasDesign**](AdminApi.md#admincheckmoodcanvasdesign) | **POST** /admin/mood-canvas/designs/check | 
[**adminCreateCrisisKeyword**](AdminApi.md#admincreatecrisiskeyword) | **POST** /admin/crisis-keywords | 
[**adminCreateHelpline**](AdminApi.md#admincreatehelpline) | **POST** /admin/helplines | 
[**adminCreateMoodCanvasDesign**](AdminApi.md#admincreatemoodcanvasdesign) | **POST** /admin/mood-canvas/designs | 
[**adminCreateQuestionSetVersion**](AdminApi.md#admincreatequestionsetversion) | **POST** /admin/question-sets/{id}/versions | 
[**adminDeleteCrisisKeyword**](AdminApi.md#admindeletecrisiskeyword) | **DELETE** /admin/crisis-keywords/{id} | 
[**adminDeleteHelpline**](AdminApi.md#admindeletehelpline) | **DELETE** /admin/helplines/{id} | 
[**adminDeleteMoodCanvasDesign**](AdminApi.md#admindeletemoodcanvasdesign) | **DELETE** /admin/mood-canvas/designs/{id} | 
[**adminEvaluateModel**](AdminApi.md#adminevaluatemodel) | **POST** /admin/model-reports/evaluate | 
[**adminGetMoodCanvasDesign**](AdminApi.md#admingetmoodcanvasdesign) | **GET** /admin/mood-canvas/designs/{id} | 
[**adminListBlockedMusic**](AdminApi.md#adminlistblockedmusic) | **GET** /admin/music/blocked | 
[**adminListCrisisKeywords**](AdminApi.md#adminlistcrisiskeywords) | **GET** /admin/crisis-keywords | 
[**adminListGames**](AdminApi.md#adminlistgames) | **GET** /admin/games | 
[**adminListHelplines**](AdminApi.md#adminlisthelplines) | **GET** /admin/helplines | 
[**adminListMoodCanvasDesigns**](AdminApi.md#adminlistmoodcanvasdesigns) | **GET** /admin/mood-canvas/designs | 
[**adminListMusicCategories**](AdminApi.md#adminlistmusiccategories) | **GET** /admin/music/categories | 
[**adminListQuestionSets**](AdminApi.md#adminlistquestionsets) | **GET** /admin/question-sets | 
[**adminModelReports**](AdminApi.md#adminmodelreports) | **GET** /admin/model-reports | 
[**adminModeration**](AdminApi.md#adminmoderation) | **GET** /admin/moderation | 
[**adminResetMusicCategory**](AdminApi.md#adminresetmusiccategory) | **DELETE** /admin/music/categories/{id} | 
[**adminResolveFlag**](AdminApi.md#adminresolveflag) | **POST** /admin/moderation/{id}/resolve | 
[**adminRevealFlag**](AdminApi.md#adminrevealflag) | **POST** /admin/moderation/{id}/reveal | 
[**adminSearchMusic**](AdminApi.md#adminsearchmusic) | **GET** /admin/music/search | 
[**adminUnblockMusic**](AdminApi.md#adminunblockmusic) | **DELETE** /admin/music/blocked/{ref} | 
[**adminUpdateCrisisKeyword**](AdminApi.md#adminupdatecrisiskeyword) | **PUT** /admin/crisis-keywords/{id} | 
[**adminUpdateGameConfig**](AdminApi.md#adminupdategameconfig) | **PUT** /admin/games/{id}/config | 
[**adminUpdateHelpline**](AdminApi.md#adminupdatehelpline) | **PUT** /admin/helplines/{id} | 
[**adminUpdateMoodCanvasDesign**](AdminApi.md#adminupdatemoodcanvasdesign) | **PATCH** /admin/mood-canvas/designs/{id} | 
[**adminUpdateMusicCategory**](AdminApi.md#adminupdatemusiccategory) | **PUT** /admin/music/categories/{id} | 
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
> Analytics adminAnalytics(days)



Anonymised aggregates. Any figure resting on fewer than 10 people is null.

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
final days = 56; // int | 

try {
    final result = api_instance.adminAnalytics(days);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminAnalytics: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **days** | **int**|  | [optional] 

### Return type

[**Analytics**](Analytics.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminAuditLogs**
> AuditLogPage adminAuditLogs(entityType, action, before, limit)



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
final entityType = entityType_example; // String | 
final action = action_example; // String | 
final before = 2013-10-20T19:20:30+01:00; // DateTime | Page cursor (nextBefore from the previous page)
final limit = 56; // int | 

try {
    final result = api_instance.adminAuditLogs(entityType, action, before, limit);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminAuditLogs: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **entityType** | **String**|  | [optional] 
 **action** | **String**|  | [optional] 
 **before** | **DateTime**| Page cursor (nextBefore from the previous page) | [optional] 
 **limit** | **int**|  | [optional] 

### Return type

[**AuditLogPage**](AuditLogPage.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminBlockMusic**
> MusicBlockedTrack adminBlockMusic(adminBlockMusicRequest)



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
final adminBlockMusicRequest = AdminBlockMusicRequest(); // AdminBlockMusicRequest | 

try {
    final result = api_instance.adminBlockMusic(adminBlockMusicRequest);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminBlockMusic: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **adminBlockMusicRequest** | [**AdminBlockMusicRequest**](AdminBlockMusicRequest.md)|  | 

### Return type

[**MusicBlockedTrack**](MusicBlockedTrack.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminCheckMoodCanvasDesign**
> MoodCanvasSvgCheck adminCheckMoodCanvasDesign(adminCheckMoodCanvasDesignRequest)



Check an SVG without saving it.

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
final adminCheckMoodCanvasDesignRequest = AdminCheckMoodCanvasDesignRequest(); // AdminCheckMoodCanvasDesignRequest | 

try {
    final result = api_instance.adminCheckMoodCanvasDesign(adminCheckMoodCanvasDesignRequest);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminCheckMoodCanvasDesign: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **adminCheckMoodCanvasDesignRequest** | [**AdminCheckMoodCanvasDesignRequest**](AdminCheckMoodCanvasDesignRequest.md)|  | 

### Return type

[**MoodCanvasSvgCheck**](MoodCanvasSvgCheck.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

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

# **adminCreateMoodCanvasDesign**
> MoodCanvasAdminDesign adminCreateMoodCanvasDesign(moodCanvasDesignInput)



Upload a design. The SVG must pass the check (closed paths with unique ids; nothing that runs code); the title and any words in it must not contain crisis keywords.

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
final moodCanvasDesignInput = MoodCanvasDesignInput(); // MoodCanvasDesignInput | 

try {
    final result = api_instance.adminCreateMoodCanvasDesign(moodCanvasDesignInput);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminCreateMoodCanvasDesign: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **moodCanvasDesignInput** | [**MoodCanvasDesignInput**](MoodCanvasDesignInput.md)|  | 

### Return type

[**MoodCanvasAdminDesign**](MoodCanvasAdminDesign.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminCreateQuestionSetVersion**
> AdminCreateQuestionSetVersion201Response adminCreateQuestionSetVersion(id, questionSetVersionRequest)



New version of the ACTIVE set with edited wording (question text, Bangla text, option labels). Keys, answer types, option values, order and safety items cannot change. The new version becomes active; past answers keep pointing at the old one. Audit-logged.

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
final questionSetVersionRequest = QuestionSetVersionRequest(); // QuestionSetVersionRequest | 

try {
    final result = api_instance.adminCreateQuestionSetVersion(id, questionSetVersionRequest);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminCreateQuestionSetVersion: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **questionSetVersionRequest** | [**QuestionSetVersionRequest**](QuestionSetVersionRequest.md)|  | 

### Return type

[**AdminCreateQuestionSetVersion201Response**](AdminCreateQuestionSetVersion201Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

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

# **adminDeleteMoodCanvasDesign**
> adminDeleteMoodCanvasDesign(id)



Uploaded designs only; built-in ones can be switched off instead (400).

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
    api_instance.adminDeleteMoodCanvasDesign(id);
} catch (e) {
    print('Exception when calling AdminApi->adminDeleteMoodCanvasDesign: $e\n');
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

# **adminEvaluateModel**
> ModelReport adminEvaluateModel()



Re-evaluate the ML risk model against this database's weekly check-ins (last 90 days).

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
    final result = api_instance.adminEvaluateModel();
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminEvaluateModel: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**ModelReport**](ModelReport.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminGetMoodCanvasDesign**
> AdminGetMoodCanvasDesign200Response adminGetMoodCanvasDesign(id)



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
    final result = api_instance.adminGetMoodCanvasDesign(id);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminGetMoodCanvasDesign: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 

### Return type

[**AdminGetMoodCanvasDesign200Response**](AdminGetMoodCanvasDesign200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminListBlockedMusic**
> AdminListBlockedMusic200Response adminListBlockedMusic()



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
    final result = api_instance.adminListBlockedMusic();
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminListBlockedMusic: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**AdminListBlockedMusic200Response**](AdminListBlockedMusic200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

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

# **adminListMoodCanvasDesigns**
> List<MoodCanvasAdminDesign> adminListMoodCanvasDesigns()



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
    final result = api_instance.adminListMoodCanvasDesigns();
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminListMoodCanvasDesigns: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**List<MoodCanvasAdminDesign>**](MoodCanvasAdminDesign.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminListMusicCategories**
> AdminListMusicCategories200Response adminListMusicCategories()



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
    final result = api_instance.adminListMusicCategories();
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminListMusicCategories: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**AdminListMusicCategories200Response**](AdminListMusicCategories200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminListQuestionSets**
> List<AdminQuestionSet> adminListQuestionSets()



Every version of every question set, newest first within each type.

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
    final result = api_instance.adminListQuestionSets();
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminListQuestionSets: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**List<AdminQuestionSet>**](AdminQuestionSet.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminModelReports**
> ModelReports adminModelReports()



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
    final result = api_instance.adminModelReports();
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminModelReports: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**ModelReports**](ModelReports.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminModeration**
> List<ModerationFlag> adminModeration(status)



Flagged content. Never includes the text; patients appear only as a pseudonym.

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
    final result = api_instance.adminModeration(status);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminModeration: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **status** | **String**|  | [optional] 

### Return type

[**List<ModerationFlag>**](ModerationFlag.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminResetMusicCategory**
> adminResetMusicCategory(id)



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
final id = ; // MusicCategoryId | 

try {
    api_instance.adminResetMusicCategory(id);
} catch (e) {
    print('Exception when calling AdminApi->adminResetMusicCategory: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | [**MusicCategoryId**](.md)|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: Not defined

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminResolveFlag**
> ModerationFlag adminResolveFlag(id, adminResolveFlagRequest)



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
final adminResolveFlagRequest = AdminResolveFlagRequest(); // AdminResolveFlagRequest | 

try {
    final result = api_instance.adminResolveFlag(id, adminResolveFlagRequest);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminResolveFlag: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **adminResolveFlagRequest** | [**AdminResolveFlagRequest**](AdminResolveFlagRequest.md)|  | 

### Return type

[**ModerationFlag**](ModerationFlag.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminRevealFlag**
> AdminRevealFlag200Response adminRevealFlag(id, adminRevealFlagRequest)



Shows one flagged item's text. Requires a reason; audit-logged.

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
final adminRevealFlagRequest = AdminRevealFlagRequest(); // AdminRevealFlagRequest | 

try {
    final result = api_instance.adminRevealFlag(id, adminRevealFlagRequest);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminRevealFlag: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **adminRevealFlagRequest** | [**AdminRevealFlagRequest**](AdminRevealFlagRequest.md)|  | 

### Return type

[**AdminRevealFlag200Response**](AdminRevealFlag200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminSearchMusic**
> AdminSearchMusic200Response adminSearchMusic(q)



Find songs to handpick for a category (the patients' search is for patients only).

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
final q = q_example; // String | 

try {
    final result = api_instance.adminSearchMusic(q);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminSearchMusic: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **q** | **String**|  | 

### Return type

[**AdminSearchMusic200Response**](AdminSearchMusic200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminUnblockMusic**
> adminUnblockMusic(ref)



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
final ref = ref_example; // String | 

try {
    api_instance.adminUnblockMusic(ref);
} catch (e) {
    print('Exception when calling AdminApi->adminUnblockMusic: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **ref** | **String**|  | 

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

# **adminUpdateMoodCanvasDesign**
> MoodCanvasAdminDesign adminUpdateMoodCanvasDesign(id, adminUpdateMoodCanvasDesignRequest)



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
final adminUpdateMoodCanvasDesignRequest = AdminUpdateMoodCanvasDesignRequest(); // AdminUpdateMoodCanvasDesignRequest | 

try {
    final result = api_instance.adminUpdateMoodCanvasDesign(id, adminUpdateMoodCanvasDesignRequest);
    print(result);
} catch (e) {
    print('Exception when calling AdminApi->adminUpdateMoodCanvasDesign: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **adminUpdateMoodCanvasDesignRequest** | [**AdminUpdateMoodCanvasDesignRequest**](AdminUpdateMoodCanvasDesignRequest.md)|  | 

### Return type

[**MoodCanvasAdminDesign**](MoodCanvasAdminDesign.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **adminUpdateMusicCategory**
> adminUpdateMusicCategory(id, musicCategoryConfig)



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
final id = ; // MusicCategoryId | 
final musicCategoryConfig = MusicCategoryConfig(); // MusicCategoryConfig | 

try {
    api_instance.adminUpdateMusicCategory(id, musicCategoryConfig);
} catch (e) {
    print('Exception when calling AdminApi->adminUpdateMusicCategory: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | [**MusicCategoryId**](.md)|  | 
 **musicCategoryConfig** | [**MusicCategoryConfig**](MusicCategoryConfig.md)|  | 

### Return type

void (empty response body)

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

