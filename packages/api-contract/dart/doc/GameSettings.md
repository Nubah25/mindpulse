# mindpulse_api.model.GameSettings

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**soundOn** | **bool** | One sound setting for every game (the games have no music). | 
**volume** | **num** | The games' sound-effect volume, 0 to 1 (default 0.6). | 
**effectsVolume** | **num** | Same as volume. Read by app versions installed before the one-volume change. | [optional] 
**musicVolume** | **num** | Always 0 (no game music). Read by older app versions. | [optional] 
**hapticsOn** | **bool** |  | 
**options** | [**GameSettingsOptions**](GameSettingsOptions.md) |  | 
**feelingPromptsLeftToday** | **int** | How many \"How do you feel now?\" prompts may still be shown today (at most 2 a day). | 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


