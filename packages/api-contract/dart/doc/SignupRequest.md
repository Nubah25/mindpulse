# mindpulse_api.model.SignupRequest

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**email** | **String** |  | 
**password** | **String** |  | 
**fullName** | **String** |  | 
**age** | **int** |  | 
**occupation** | **String** |  | [optional] 
**bedtime** | **String** | Local time HH:mm | [optional] 
**wakeTime** | **String** | Local time HH:mm | [optional] 
**emergencyContacts** | [**List<EmergencyContactInput>**](EmergencyContactInput.md) |  | [default to const []]
**medications** | **List<String>** |  | [optional] [default to const []]
**acceptedDisclaimer** | **bool** | Must be true | 
**language** | **String** |  | [optional] 
**timezone** | **String** |  | [optional] 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


