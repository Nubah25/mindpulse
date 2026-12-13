# mindpulse_api.model.ModelReports

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**active** | **String** | The ML model version in use, or the rules version when the model is off | 
**rules** | **String** | The transparent rules version (rules-v2 since the daily check-in was removed) | [optional] 
**usage** | [**List<ModelReportsUsageInner>**](ModelReportsUsageInner.md) |  | [default to const []]
**reports** | [**List<ModelReport>**](ModelReport.md) |  | [default to const []]

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


