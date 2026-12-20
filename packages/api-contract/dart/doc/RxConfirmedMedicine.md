# mindpulse_api.model.RxConfirmedMedicine

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**draftId** | **String** | The review card it came from; absent for a medicine the patient added. | [optional] 
**name** | **String** |  | 
**form** | [**RxForm**](RxForm.md) |  | [optional] 
**strengthText** | **String** |  | [optional] 
**doseText** | **String** |  | [optional] 
**instructionsText** | **String** |  | [optional] 
**phases** | [**List<RxPhase>**](RxPhase.md) |  | [default to const []]
**confirmed** | **bool** | The patient pressed \"Looks right\". Must be true. | 
**checked** | [**List<RxField>**](RxField.md) |  | [optional] [default to const []]

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


