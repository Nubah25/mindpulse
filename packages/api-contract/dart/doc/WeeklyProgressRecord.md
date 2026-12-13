# mindpulse_api.model.WeeklyProgressRecord

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**id** | **String** |  | 
**submittedAt** | [**DateTime**](DateTime.md) |  | 
**scoringKey** | **String** |  | [optional] 
**total** | **num** | MindPulse's own tracking score, 0–15 (not a diagnostic score) | 
**band** | **String** |  | 
**coreMoodScore** | **int** |  | [optional] 
**scores** | [**WpScores**](WpScores.md) |  | 
**trend** | **String** |  | 
**flags** | **List<String>** |  | [default to const []]
**sleepChip** | **String** |  | [optional] 
**safetyAnswer** | **String** |  | [optional] 
**nextStep** | **String** |  | [optional] 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


