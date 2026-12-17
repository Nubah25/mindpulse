# mindpulse_api.model.ListRecentlyPlayed200ResponseItemsInner

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**id** | **String** |  | 
**ref** | **String** | The song's catalogue reference (\"audius:D7KyD\", \"local:soft-morning\") | [optional] 
**available** | **bool** | False when the provider said the song is gone (shown greyed with Remove) | [optional] 
**source_** | **String** | bundled = composed for MindPulse (CC0, shipped with the apps); jamendo = Creative Commons stream; audius = Audius (Open Music License); youtube = YouTube's own player only | 
**externalId** | **String** | Bundled file name, Jamendo track id, or YouTube video id | 
**title** | **String** |  | 
**artist** | **String** |  | 
**durationSec** | **int** |  | [optional] 
**artworkUrl** | **String** |  | [optional] 
**streamUrl** | **String** | Direct audio (null for YouTube); bundled tracks are relative to the web origin | [optional] 
**licence** | **String** |  | [optional] 
**pageUrl** | **String** |  | [optional] 
**moodTags** | [**List<MusicMood>**](MusicMood.md) |  | [default to const []]
**energy** | **int** |  | 
**instrumental** | **bool** |  | 
**favourite** | **bool** |  | 
**opinion** | **String** |  | 
**playedAt** | [**DateTime**](DateTime.md) |  | 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


