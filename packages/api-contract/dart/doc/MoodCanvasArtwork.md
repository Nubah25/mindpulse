# mindpulse_api.model.MoodCanvasArtwork

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**id** | **String** |  | 
**mode** | **String** |  | 
**title** | **String** |  | 
**designId** | **String** |  | [optional] 
**category** | **String** |  | [optional] 
**difficulty** | **String** |  | [optional] 
**completed** | **bool** |  | 
**progress** | **num** |  | 
**thumb** | **String** | A small PNG, base64. | [optional] 
**sizeBytes** | **int** |  | 
**createdAt** | [**DateTime**](DateTime.md) |  | 
**updatedAt** | [**DateTime**](DateTime.md) |  | 
**png** | **String** | The picture, PNG as base64. | 
**state** | **Map<String, Object>** | The steps to keep editing it. | [default to const {}]

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


