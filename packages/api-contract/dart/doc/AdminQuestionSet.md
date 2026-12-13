# mindpulse_api.model.AdminQuestionSet

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**id** | **String** |  | 
**type** | **String** |  | 
**version** | **int** |  | 
**isActive** | **bool** |  | 
**scoringKey** | **String** | Locked scoring shared by wording versions (e.g. wp-v1); scores are only compared within one key | [optional] 
**legacy** | **bool** | The old daily / weekly check-in sets, kept so past answers stay readable (not editable) | [optional] 
**createdAt** | [**DateTime**](DateTime.md) |  | 
**uses** | **int** | Submissions that used this version | 
**questions** | [**List<AdminQuestion>**](AdminQuestion.md) |  | [default to const []]

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


