# mindpulse_api.api.MedicineApi

## Load the API package
```dart
import 'package:mindpulse_api/api.dart';
```

All URIs are relative to *http://localhost:4000/api/v1*

Method | HTTP request | Description
------------- | ------------- | -------------
[**createPrescription**](MedicineApi.md#createprescription) | **POST** /medicine/prescriptions | 
[**deletePrescription**](MedicineApi.md#deleteprescription) | **DELETE** /medicine/prescriptions/{id} | 
[**deletePrescriptionUpload**](MedicineApi.md#deleteprescriptionupload) | **DELETE** /medicine/uploads/{id} | 
[**dismissMedicineSuggestion**](MedicineApi.md#dismissmedicinesuggestion) | **POST** /medicine/suggestions/{id}/dismiss | 
[**getAdherence**](MedicineApi.md#getadherence) | **GET** /medicine/adherence | 
[**getTodayDoses**](MedicineApi.md#gettodaydoses) | **GET** /medicine/today | 
[**listMedicineSuggestions**](MedicineApi.md#listmedicinesuggestions) | **GET** /medicine/suggestions | 
[**listPrescriptionUploads**](MedicineApi.md#listprescriptionuploads) | **GET** /medicine/uploads | 
[**listPrescriptions**](MedicineApi.md#listprescriptions) | **GET** /medicine/prescriptions | 
[**respondReminder**](MedicineApi.md#respondreminder) | **POST** /medicine/reminders/{id} | 
[**updatePrescription**](MedicineApi.md#updateprescription) | **PUT** /medicine/prescriptions/{id} | 
[**uploadPrescription**](MedicineApi.md#uploadprescription) | **POST** /medicine/uploads | 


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

