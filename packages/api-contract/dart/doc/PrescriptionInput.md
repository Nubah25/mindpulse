# mindpulse_api.model.PrescriptionInput

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**name** | **String** |  | 
**doseText** | **String** | Free text from the person; never computed. | [optional] 
**times** | **List<String>** |  | [optional] [default to const []]
**note** | **String** |  | [optional] 
**prescribedByNote** | **String** |  | [optional] 
**form** | [**RxForm**](RxForm.md) |  | [optional] 
**strengthText** | **String** |  | [optional] 
**instructionsText** | **String** |  | [optional] 
**phases** | [**List<RxPhase>**](RxPhase.md) | The schedule; when given, times are ignored. | [optional] [default to const []]
**startDate** | [**DateTime**](DateTime.md) |  | [optional] 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


