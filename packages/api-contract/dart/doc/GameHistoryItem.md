# mindpulse_api.model.GameHistoryItem

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**id** | **String** |  | [optional] 
**startedAt** | [**DateTime**](DateTime.md) |  | [optional] 
**endedAt** | **String** |  | [optional] 
**completed** | **bool** |  | [optional] 
**localHour** | **int** |  | [optional] 
**metrics** | **Map<String, Object>** |  | [optional] [default to const {}]
**freeText** | **String** |  | [optional] 
**source_** | **String** |  | [optional] 
**mode** | **String** |  | [optional] 
**modeLabel** | **String** | The mode's readable name, including modes that are no longer offered (e.g. \"Daily Word (no longer offered)\"). | [optional] 
**feelingAfter** | **int** |  | [optional] 
**gameId** | **String** |  | 
**title** | **String** |  | 
**titleBn** | **String** |  | [optional] 
**retired** | **bool** | The game has been retired; the session stays in the person's history. | 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


