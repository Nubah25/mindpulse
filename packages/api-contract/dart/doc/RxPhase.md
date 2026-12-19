# mindpulse_api.model.RxPhase

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**slots** | [**RxSlots**](RxSlots.md) |  | [optional] 
**slotTimes** | [**RxSlotTimes**](RxSlotTimes.md) |  | [optional] 
**times** | **List<String>** |  | [optional] [default to const []]
**meal** | [**RxMeal**](RxMeal.md) |  | [optional] 
**repeat** | **String** |  | [optional] 
**weekday** | **int** | 0 = Sunday ... 6 = Saturday; weekly only. | [optional] 
**duration** | [**RxDuration**](RxDuration.md) | Null = continue (only the last phase). | [optional] 
**asNeeded** | **bool** |  | [optional] 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


