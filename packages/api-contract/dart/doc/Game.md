# mindpulse_api.model.Game

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**id** | **String** |  | 
**title** | **String** |  | 
**titleBn** | **String** |  | [optional] 
**config** | **Map<String, Object>** |  | [default to const {}]
**updatedAt** | [**DateTime**](DateTime.md) |  | 
**sortOrder** | **int** | Order in the Games hub (1 = first). | [optional] 
**colorTokens** | **Map<String, String>** | The game's colour identity, e.g. {\"from\":\"#F9BE9E\",\"to\":\"#EC8EA8\",\"ink\":\"#3A2A2E\"}. | [optional] [default to const {}]
**thumbnailKey** | **String** |  | [optional] 
**modes** | **List<String>** |  | [optional] [default to const []]
**goodFor** | **String** | \"Good for\" tag key: memory, focus, concentration, release, calm. | [optional] 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


