# mindpulse_api.model.MedicineSettingsInput

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**dailyTimes** | [**MedicineDailyTimes**](MedicineDailyTimes.md) |  | [optional] 
**mealOffsets** | [**MedicineMealOffsets**](MedicineMealOffsets.md) |  | [optional] 
**keepPrescriptionPhotos** | **bool** |  | [optional] 
**scanConsent** | **bool** | true agrees to sending prescription photos to Gemini; false withdraws. | [optional] 
**timesChecked** | **bool** | The patient looked at their daily times. Only true is accepted. | [optional] 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


