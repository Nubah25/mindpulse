# mindpulse_api.model.PlaylistDetail

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**id** | **String** |  | 
**name** | **String** |  | 
**description** | **String** |  | [optional] 
**mood** | [**MusicMood**](MusicMood.md) |  | [optional] 
**coverEmoji** | **String** |  | [optional] 
**trackCount** | **int** |  | 
**createdAt** | [**DateTime**](DateTime.md) |  | [optional] 
**updatedAt** | [**DateTime**](DateTime.md) |  | [optional] 
**support** | **bool** | Create / rename only — the name contains a crisis keyword; offer support | [optional] 
**hasSong** | **bool** | Only with `?ref=` — the song is already in this playlist | [optional] 
**tracks** | [**List<MusicTrack>**](MusicTrack.md) |  | [default to const []]

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


