# mindpulse_api.model.ChatReply

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**userMessage** | [**ChatMessage**](ChatMessage.md) |  | 
**assistantMessage** | [**ChatMessage**](ChatMessage.md) |  | 
**riskLevel** | **String** |  | 
**supportEvent** | [**SupportEvent**](SupportEvent.md) |  | [optional] 
**safeboxSuggestion** | [**SafeboxSuggestion**](SafeboxSuggestion.md) |  | [optional] 
**support** | [**EmergencySupport**](EmergencySupport.md) |  | [optional] 
**fallback** | **bool** |  | 
**safety** | **bool** |  | [optional] 
**musicMood** | [**MusicMood**](MusicMood.md) | Show a music card for this mood (only when they asked for music or accepted an offer; never on risky turns) | [optional] 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


