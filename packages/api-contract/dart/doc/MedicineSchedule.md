# mindpulse_api.model.MedicineSchedule

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**timezone** | **String** |  | 
**from** | [**DateTime**](DateTime.md) |  | 
**to** | [**DateTime**](DateTime.md) |  | 
**doseTimes** | [**List<DoseTime>**](DoseTime.md) | Upcoming doses; those at the same minute together (one notification). | [default to const []]
**prompts** | [**List<MedicinePrompt>**](MedicinePrompt.md) |  | [default to const []]

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


