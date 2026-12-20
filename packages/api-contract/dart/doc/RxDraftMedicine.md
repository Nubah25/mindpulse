# mindpulse_api.model.RxDraftMedicine

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**id** | **String** |  | 
**name** | **String** |  | 
**form** | [**RxForm**](RxForm.md) |  | 
**strengthText** | **String** |  | 
**doseText** | **String** |  | 
**instructionsText** | **String** |  | 
**phases** | [**List<RxPhase>**](RxPhase.md) | Null when the schedule couldn't be read; the patient sets it. | [default to const []]
**flags** | [**List<RxField>**](RxField.md) | Fields the patient must look at before confirming. | [default to const []]
**confidence** | [**RxDraftMedicineConfidence**](RxDraftMedicineConfidence.md) |  | 
**region** | [**RxDraftMedicineRegion**](RxDraftMedicineRegion.md) |  | 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


