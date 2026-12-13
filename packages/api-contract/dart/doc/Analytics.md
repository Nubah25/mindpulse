# mindpulse_api.model.Analytics

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**period** | [**AnalyticsPeriod**](AnalyticsPeriod.md) |  | 
**minGroupSize** | **int** |  | 
**patients** | **int** | Null when fewer than 10 people are behind the number. | 
**activeUsers** | **int** | Null when fewer than 10 people are behind the number. | 
**weeklyCompletion** | **num** | Share (0–1) of due Weekly Progress weeks that were answered | 
**weeklyBands** | [**RiskBandCounts**](RiskBandCounts.md) | Each person's latest Weekly Progress band in the period (patterns, not a diagnosis) | [optional] 
**riskBands** | [**RiskBandCounts**](RiskBandCounts.md) |  | 
**games** | [**List<GameUsage>**](GameUsage.md) |  | [default to const []]
**chatbot** | [**ChatbotVolume**](ChatbotVolume.md) |  | 
**music** | [**MusicUsage**](MusicUsage.md) |  | [optional] 
**weeks** | [**List<AnalyticsWeek>**](AnalyticsWeek.md) |  | [default to const []]

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


