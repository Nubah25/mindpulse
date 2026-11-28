# mindpulse_api.model.Me

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**id** | **String** |  | 
**email** | **String** |  | 
**role** | **String** |  | 
**profile** | [**PatientProfile**](PatientProfile.md) | Absent/null for staff accounts. | [optional] 
**allergies** | [**List<MeAllergiesInner>**](MeAllergiesInner.md) |  | [default to const []]
**currentMedicines** | [**List<MeCurrentMedicinesInner>**](MeCurrentMedicinesInner.md) |  | [default to const []]
**emergencyContacts** | [**List<MeEmergencyContactsInner>**](MeEmergencyContactsInner.md) |  | [default to const []]
**onboarded** | **bool** |  | 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


