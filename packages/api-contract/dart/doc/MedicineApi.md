# mindpulse_api.api.MedicineApi

## Load the API package
```dart
import 'package:mindpulse_api/api.dart';
```

All URIs are relative to *http://localhost:4000/api/v1*

Method | HTTP request | Description
------------- | ------------- | -------------
[**confirmPrescriptionScan**](MedicineApi.md#confirmprescriptionscan) | **POST** /medicine/prescription-scans/{id}/confirm | 
[**createPrescription**](MedicineApi.md#createprescription) | **POST** /medicine/prescriptions | 
[**createPrescriptionScan**](MedicineApi.md#createprescriptionscan) | **POST** /medicine/prescription-scans | 
[**deletePrescription**](MedicineApi.md#deleteprescription) | **DELETE** /medicine/prescriptions/{id} | 
[**deletePrescriptionScan**](MedicineApi.md#deleteprescriptionscan) | **DELETE** /medicine/prescription-scans/{id} | 
[**deletePrescriptionScanImages**](MedicineApi.md#deleteprescriptionscanimages) | **DELETE** /medicine/prescription-scans/{id}/images | 
[**deletePrescriptionUpload**](MedicineApi.md#deleteprescriptionupload) | **DELETE** /medicine/uploads/{id} | 
[**dismissMedicineSuggestion**](MedicineApi.md#dismissmedicinesuggestion) | **POST** /medicine/suggestions/{id}/dismiss | 
[**getAdherence**](MedicineApi.md#getadherence) | **GET** /medicine/adherence | 
[**getMedicineSchedule**](MedicineApi.md#getmedicineschedule) | **GET** /medicine/schedule | 
[**getMedicineSettings**](MedicineApi.md#getmedicinesettings) | **GET** /me/medicine-settings | 
[**getPrescriptionScan**](MedicineApi.md#getprescriptionscan) | **GET** /medicine/prescription-scans/{id} | 
[**getPrescriptionScanImageUrl**](MedicineApi.md#getprescriptionscanimageurl) | **GET** /medicine/prescription-scans/{id}/image-url | 
[**getTodayDoses**](MedicineApi.md#gettodaydoses) | **GET** /medicine/today | 
[**listMedicineSuggestions**](MedicineApi.md#listmedicinesuggestions) | **GET** /medicine/suggestions | 
[**listPrescriptionScans**](MedicineApi.md#listprescriptionscans) | **GET** /medicine/prescription-scans | 
[**listPrescriptionUploads**](MedicineApi.md#listprescriptionuploads) | **GET** /medicine/uploads | 
[**listPrescriptions**](MedicineApi.md#listprescriptions) | **GET** /medicine/prescriptions | 
[**respondReminder**](MedicineApi.md#respondreminder) | **POST** /medicine/reminders/{id} | 
[**setPrescriptionStatus**](MedicineApi.md#setprescriptionstatus) | **POST** /medicine/prescriptions/{id}/status | 
[**updateMedicineSettings**](MedicineApi.md#updatemedicinesettings) | **PUT** /me/medicine-settings | 
[**updatePrescription**](MedicineApi.md#updateprescription) | **PUT** /medicine/prescriptions/{id} | 
[**uploadPrescription**](MedicineApi.md#uploadprescription) | **POST** /medicine/uploads | 


# **confirmPrescriptionScan**
> PrescriptionScanConfirmed confirmPrescriptionScan(id, prescriptionScanConfirm)



Saves the medicines the patient checked. Every flagged field of every card from the reading must be listed in checked (422 unchecked_fields with draftId and fields). Nothing is saved before this call.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();
final id = id_example; // String | 
final prescriptionScanConfirm = PrescriptionScanConfirm(); // PrescriptionScanConfirm | 

try {
    final result = api_instance.confirmPrescriptionScan(id, prescriptionScanConfirm);
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->confirmPrescriptionScan: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **prescriptionScanConfirm** | [**PrescriptionScanConfirm**](PrescriptionScanConfirm.md)|  | 

### Return type

[**PrescriptionScanConfirmed**](PrescriptionScanConfirmed.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **createPrescription**
> Prescription createPrescription(prescriptionInput)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();
final prescriptionInput = PrescriptionInput(); // PrescriptionInput | 

try {
    final result = api_instance.createPrescription(prescriptionInput);
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->createPrescription: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **prescriptionInput** | [**PrescriptionInput**](PrescriptionInput.md)|  | 

### Return type

[**Prescription**](Prescription.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **createPrescriptionScan**
> PrescriptionScan createPrescriptionScan(clientScanId, images)



Uploads 1-3 pages (JPG, PNG or PDF; 4 MB in total, at most 3 pages) to be read. Needs scan consent (403 consent_required). Answers 202 at once while the reading runs; poll GET /medicine/prescription-scans/{id}. A retry with the same clientScanId returns the scan it already made (200).

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();
final clientScanId = 38400000-8cf0-11bd-b23e-10b96e4ef00d; // String | 
final images = BINARY_DATA_HERE; // MultipartFile | One page; repeat the field for each page (1-3).

try {
    final result = api_instance.createPrescriptionScan(clientScanId, images);
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->createPrescriptionScan: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **clientScanId** | **String**|  | 
 **images** | **MultipartFile**| One page; repeat the field for each page (1-3). | 

### Return type

[**PrescriptionScan**](PrescriptionScan.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: multipart/form-data
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **deletePrescription**
> deletePrescription(id)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();
final id = id_example; // String | 

try {
    api_instance.deletePrescription(id);
} catch (e) {
    print('Exception when calling MedicineApi->deletePrescription: $e\n');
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

# **deletePrescriptionScan**
> deletePrescriptionScan(id, stopMedicines)



Discards the scan, its photos and what was read. For a saved scan, stopMedicines is required: true stops its medicines (past answers kept), false keeps them.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();
final id = id_example; // String | 
final stopMedicines = stopMedicines_example; // String | 

try {
    api_instance.deletePrescriptionScan(id, stopMedicines);
} catch (e) {
    print('Exception when calling MedicineApi->deletePrescriptionScan: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **stopMedicines** | **String**|  | [optional] 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **deletePrescriptionScanImages**
> deletePrescriptionScanImages(id)



Removes the photo(s) only; the saved medicines stay.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();
final id = id_example; // String | 

try {
    api_instance.deletePrescriptionScanImages(id);
} catch (e) {
    print('Exception when calling MedicineApi->deletePrescriptionScanImages: $e\n');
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

# **deletePrescriptionUpload**
> deletePrescriptionUpload(id)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();
final id = id_example; // String | 

try {
    api_instance.deletePrescriptionUpload(id);
} catch (e) {
    print('Exception when calling MedicineApi->deletePrescriptionUpload: $e\n');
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

# **dismissMedicineSuggestion**
> dismissMedicineSuggestion(id)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();
final id = id_example; // String | 

try {
    api_instance.dismissMedicineSuggestion(id);
} catch (e) {
    print('Exception when calling MedicineApi->dismissMedicineSuggestion: $e\n');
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

# **getAdherence**
> Adherence getAdherence()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();

try {
    final result = api_instance.getAdherence();
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->getAdherence: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**Adherence**](Adherence.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getMedicineSchedule**
> MedicineSchedule getMedicineSchedule(days)



The doses and prompts ahead, for the phone to schedule its own notifications.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();
final days = 56; // int | 

try {
    final result = api_instance.getMedicineSchedule(days);
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->getMedicineSchedule: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **days** | **int**|  | [optional] [default to 14]

### Return type

[**MedicineSchedule**](MedicineSchedule.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getMedicineSettings**
> MedicineSettings getMedicineSettings()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();

try {
    final result = api_instance.getMedicineSettings();
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->getMedicineSettings: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**MedicineSettings**](MedicineSettings.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getPrescriptionScan**
> PrescriptionScan getPrescriptionScan(id)



One scan; includes the draft to review while status is needs_review.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();
final id = id_example; // String | 

try {
    final result = api_instance.getPrescriptionScan(id);
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->getPrescriptionScan: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 

### Return type

[**PrescriptionScan**](PrescriptionScan.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getPrescriptionScanImageUrl**
> GetJournalAudioUrl200Response getPrescriptionScanImageUrl(id, page)



A link to one page of the photo, valid for 10 minutes. Never log it.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();
final id = id_example; // String | 
final page = 56; // int | 

try {
    final result = api_instance.getPrescriptionScanImageUrl(id, page);
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->getPrescriptionScanImageUrl: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **page** | **int**|  | [optional] [default to 1]

### Return type

[**GetJournalAudioUrl200Response**](GetJournalAudioUrl200Response.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getTodayDoses**
> MedicineToday getTodayDoses()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();

try {
    final result = api_instance.getTodayDoses();
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->getTodayDoses: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**MedicineToday**](MedicineToday.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listMedicineSuggestions**
> List<MedicineSuggestion> listMedicineSuggestions()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();

try {
    final result = api_instance.listMedicineSuggestions();
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->listMedicineSuggestions: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**List<MedicineSuggestion>**](MedicineSuggestion.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listPrescriptionScans**
> List<PrescriptionScan> listPrescriptionScans()



The patient's own scans, newest first. Patients only; anyone else gets 404.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();

try {
    final result = api_instance.listPrescriptionScans();
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->listPrescriptionScans: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**List<PrescriptionScan>**](PrescriptionScan.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listPrescriptionUploads**
> List<PrescriptionUpload> listPrescriptionUploads()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();

try {
    final result = api_instance.listPrescriptionUploads();
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->listPrescriptionUploads: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**List<PrescriptionUpload>**](PrescriptionUpload.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listPrescriptions**
> List<Prescription> listPrescriptions()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();

try {
    final result = api_instance.listPrescriptions();
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->listPrescriptions: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**List<Prescription>**](Prescription.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **respondReminder**
> Dose respondReminder(id, respondReminderRequest)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();
final id = id_example; // String | 
final respondReminderRequest = RespondReminderRequest(); // RespondReminderRequest | 

try {
    final result = api_instance.respondReminder(id, respondReminderRequest);
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->respondReminder: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **respondReminderRequest** | [**RespondReminderRequest**](RespondReminderRequest.md)|  | 

### Return type

[**Dose**](Dose.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **setPrescriptionStatus**
> Prescription setPrescriptionStatus(id, setPrescriptionStatusRequest)



Pause, carry on or stop a medicine. A finished course can't be switched back on (409 course_finished); edit its schedule instead.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();
final id = id_example; // String | 
final setPrescriptionStatusRequest = SetPrescriptionStatusRequest(); // SetPrescriptionStatusRequest | 

try {
    final result = api_instance.setPrescriptionStatus(id, setPrescriptionStatusRequest);
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->setPrescriptionStatus: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **setPrescriptionStatusRequest** | [**SetPrescriptionStatusRequest**](SetPrescriptionStatusRequest.md)|  | 

### Return type

[**Prescription**](Prescription.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **updateMedicineSettings**
> MedicineSettings updateMedicineSettings(medicineSettingsInput)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();
final medicineSettingsInput = MedicineSettingsInput(); // MedicineSettingsInput | 

try {
    final result = api_instance.updateMedicineSettings(medicineSettingsInput);
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->updateMedicineSettings: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **medicineSettingsInput** | [**MedicineSettingsInput**](MedicineSettingsInput.md)|  | 

### Return type

[**MedicineSettings**](MedicineSettings.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **updatePrescription**
> Prescription updatePrescription(id, prescriptionInput)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();
final id = id_example; // String | 
final prescriptionInput = PrescriptionInput(); // PrescriptionInput | 

try {
    final result = api_instance.updatePrescription(id, prescriptionInput);
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->updatePrescription: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **prescriptionInput** | [**PrescriptionInput**](PrescriptionInput.md)|  | 

### Return type

[**Prescription**](Prescription.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **uploadPrescription**
> PrescriptionUpload uploadPrescription(body, xFilename)



Raw body (image/jpeg, image/png, image/webp, image/heic or application/pdf, up to 5 MB). File name in the X-Filename header.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = MedicineApi();
final body = MultipartFile(); // MultipartFile | 
final xFilename = xFilename_example; // String | 

try {
    final result = api_instance.uploadPrescription(body, xFilename);
    print(result);
} catch (e) {
    print('Exception when calling MedicineApi->uploadPrescription: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **body** | **MultipartFile**|  | 
 **xFilename** | **String**|  | [optional] 

### Return type

[**PrescriptionUpload**](PrescriptionUpload.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/octet-stream
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

