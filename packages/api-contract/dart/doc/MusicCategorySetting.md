# mindpulse_api.model.MusicCategorySetting

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**id** | [**MusicCategoryId**](MusicCategoryId.md) |  | 
**config** | [**MusicCategoryConfig**](MusicCategoryConfig.md) |  | 
**changed** | **bool** |  | 
**default_** | [**MusicCategoryConfig**](MusicCategoryConfig.md) |  | 
**pinnedTracks** | [**List<MusicCategorySettingPinnedTracksInner>**](MusicCategorySettingPinnedTracksInner.md) | The handpicked songs with their names (available false = gone, or its source can't be reached now) | [optional] [default to const []]

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


