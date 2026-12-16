# mindpulse_api.model.MoodCanvasArtworkInput

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**mode** | **String** |  | 
**title** | **String** |  | 
**designId** | **String** |  | [optional] 
**category** | [**MoodCanvasCategory**](MoodCanvasCategory.md) |  | [optional] 
**difficulty** | [**MoodCanvasDifficulty**](MoodCanvasDifficulty.md) |  | [optional] 
**completed** | **bool** |  | [optional] 
**progress** | **num** |  | [optional] 
**createdAt** | [**DateTime**](DateTime.md) |  | 
**updatedAt** | [**DateTime**](DateTime.md) |  | 
**png** | **String** | PNG as base64, at most 5 MB. | 
**thumb** | **String** |  | [optional] 
**state** | **Map<String, Object>** |  | [default to const {}]

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


