# mindpulse_api.model.PrescriptionScan

## Load the model package
```dart
import 'package:mindpulse_api/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**id** | **String** |  | 
**status** | **String** |  | 
**errorCode** | **String** | When failed: not_prescription, nothing_read, timeout, invalid_output, reader_error, reader_unavailable, image_missing or internal. | 
**pages** | **int** |  | 
**photosDeleted** | **bool** |  | 
**doctorName** | **String** |  | 
**prescribedOn** | [**DateTime**](DateTime.md) |  | 
**createdAt** | [**DateTime**](DateTime.md) |  | 
**confirmedAt** | [**DateTime**](DateTime.md) |  | 
**draft** | [**RxDraft**](RxDraft.md) | Only on GET /medicine/prescription-scans/{id} while needs_review. | 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


