# mindpulse_api.model.JournalEntry

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**id** | **String** |  | 
**type** | **String** |  | 
**text** | **String** | The words of a text entry. Empty for voice notes, except older ones whose audio wasn't kept. | 
**title** | **String** |  | [optional] 
**mood** | **String** |  | 
**feeling** | **int** | The mood face picked for a voice note (1 lowest – 5). | [optional] 
**hasAudio** | **bool** |  | [optional] 
**audioStatus** | **String** |  | [optional] 
**audioMime** | **String** |  | [optional] 
**durationMs** | **int** |  | [optional] 
**waveform** | **List<num>** |  | [optional] [default to const []]
**recordedAt** | [**DateTime**](DateTime.md) |  | [optional] 
**clientEntryId** | **String** |  | [optional] 
**crisisFlag** | **bool** |  | [optional] 
**createdAt** | [**DateTime**](DateTime.md) |  | 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


