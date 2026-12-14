# mindpulse_api.model.GameSessionBatchItem

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**startedAt** | [**DateTime**](DateTime.md) |  | 
**endedAt** | [**DateTime**](DateTime.md) |  | [optional] 
**completed** | **bool** |  | 
**localHour** | **int** |  | 
**metrics** | **Map<String, Object>** |  | [default to const {}]
**freeText** | **String** | Only kept for games that collect free text (Echoes of Joy's reflection); runs through the crisis check. | [optional] 
**mode** | **String** |  | [optional] 
**feelingAfter** | **int** | Optional \"How do you feel now?\" after playing (1 low … 5 good). | [optional] 
**source_** | **String** |  | [optional] 
**clientId** | **String** | Generated on the device, so an offline batch sent twice is stored once. | 
**gameId** | **String** |  | 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


