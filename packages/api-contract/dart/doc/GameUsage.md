# mindpulse_api.model.GameUsage

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**gameId** | **String** |  | 
**title** | **String** |  | 
**players** | **int** | Null when fewer than 10 people are behind the number. | 
**sessions** | **int** | Null when fewer than 10 people are behind the number. | 
**completionRate** | **num** |  | 
**avgFrustrationDelta** | **num** | Fresh Slash only. Average change in \"how frustrated or tense\" after a Release round (after − before, 1–5 scale; below zero is calmer). Null when fewer than 10 people answered both. | [optional] 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


