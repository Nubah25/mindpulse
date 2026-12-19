# mindpulse_api.model.Prescription

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**id** | **String** |  | 
**name** | **String** |  | 
**doseText** | **String** |  | 
**times** | **List<String>** |  | [default to const []]
**note** | **String** |  | [optional] 
**prescribedByNote** | **String** |  | [optional] 
**active** | **bool** |  | 
**createdAt** | [**DateTime**](DateTime.md) |  | 
**source_** | **String** |  | [optional] 
**scanId** | **String** |  | [optional] 
**form** | [**RxForm**](RxForm.md) |  | [optional] 
**strengthText** | **String** |  | [optional] 
**instructionsText** | **String** |  | [optional] 
**phases** | [**List<RxPhase>**](RxPhase.md) |  | [optional] [default to const []]
**startDate** | [**DateTime**](DateTime.md) |  | [optional] 
**endDate** | [**DateTime**](DateTime.md) |  | [optional] 
**status** | [**RxStatus**](RxStatus.md) |  | [optional] 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


