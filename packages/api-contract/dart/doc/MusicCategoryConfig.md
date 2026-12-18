# mindpulse_api.model.MusicCategoryConfig

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**enabled** | **bool** |  | 
**audius** | [**MusicCategoryConfigAudius**](MusicCategoryConfigAudius.md) |  | 
**jamendo** | [**MusicCategoryConfigJamendo**](MusicCategoryConfigJamendo.md) |  | 
**pinned** | **List<String>** | Songs the team picked by hand (\"audius:D7KyD\"), shown first, in this order | [optional] [default to const []]
**excludeMoods** | **List<String>** |  | [default to const []]
**noExplicit** | **bool** |  | 
**preferInstrumental** | **bool** |  | 
**minDurationSec** | **int** |  | [optional] 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


