# mindpulse_api.model.PlaylistInput

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**name** | **String** |  | 
**description** | **String** |  | [optional] 
**mood** | [**MusicMood**](MusicMood.md) |  | [optional] 
**coverEmoji** | **String** |  | [optional] 
**fromStarter** | **String** | Copy a starter playlist by key | [optional] 
**trackIds** | **List<String>** | Initial tracks, in order (e.g. \"save this mix as a playlist\") | [optional] [default to const []]

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


