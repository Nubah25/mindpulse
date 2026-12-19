//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


class MedicineApi {
  MedicineApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Saves the medicines the patient checked. Every flagged field of every card from the reading must be listed in checked (422 unchecked_fields with draftId and fields). Nothing is saved before this call.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [PrescriptionScanConfirm] prescriptionScanConfirm (required):
  Future<Response> confirmPrescriptionScanWithHttpInfo(String id, PrescriptionScanConfirm prescriptionScanConfirm, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/prescription-scans/{id}/confirm'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = prescriptionScanConfirm;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Saves the medicines the patient checked. Every flagged field of every card from the reading must be listed in checked (422 unchecked_fields with draftId and fields). Nothing is saved before this call.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [PrescriptionScanConfirm] prescriptionScanConfirm (required):
  Future<PrescriptionScanConfirmed?> confirmPrescriptionScan(String id, PrescriptionScanConfirm prescriptionScanConfirm, { Future<void>? abortTrigger, }) async {
    final response = await confirmPrescriptionScanWithHttpInfo(id, prescriptionScanConfirm, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'PrescriptionScanConfirmed',) as PrescriptionScanConfirmed;
    
    }
    return null;
  }

  /// Performs an HTTP 'POST /medicine/prescriptions' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [PrescriptionInput] prescriptionInput (required):
  Future<Response> createPrescriptionWithHttpInfo(PrescriptionInput prescriptionInput, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/prescriptions';

    // ignore: prefer_final_locals
    Object? postBody = prescriptionInput;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [PrescriptionInput] prescriptionInput (required):
  Future<Prescription?> createPrescription(PrescriptionInput prescriptionInput, { Future<void>? abortTrigger, }) async {
    final response = await createPrescriptionWithHttpInfo(prescriptionInput, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'Prescription',) as Prescription;
    
    }
    return null;
  }

  /// Uploads 1-3 pages (JPG, PNG or PDF; 4 MB in total, at most 3 pages) to be read. Needs scan consent (403 consent_required). Answers 202 at once while the reading runs; poll GET /medicine/prescription-scans/{id}. A retry with the same clientScanId returns the scan it already made (200).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] clientScanId (required):
  ///
  /// * [MultipartFile] images (required):
  ///   One page; repeat the field for each page (1-3).
  Future<Response> createPrescriptionScanWithHttpInfo(String clientScanId, MultipartFile images, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/prescription-scans';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['multipart/form-data'];

    bool hasFields = false;
    final mp = MultipartRequest('POST', Uri.parse(path));
    if (clientScanId != null) {
      hasFields = true;
      mp.fields[r'clientScanId'] = parameterToString(clientScanId);
    }
    if (images != null) {
      hasFields = true;
      mp.fields[r'images'] = images.field;
      mp.files.add(images);
    }
    if (hasFields) {
      postBody = mp;
    }

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Uploads 1-3 pages (JPG, PNG or PDF; 4 MB in total, at most 3 pages) to be read. Needs scan consent (403 consent_required). Answers 202 at once while the reading runs; poll GET /medicine/prescription-scans/{id}. A retry with the same clientScanId returns the scan it already made (200).
  ///
  /// Parameters:
  ///
  /// * [String] clientScanId (required):
  ///
  /// * [MultipartFile] images (required):
  ///   One page; repeat the field for each page (1-3).
  Future<PrescriptionScan?> createPrescriptionScan(String clientScanId, MultipartFile images, { Future<void>? abortTrigger, }) async {
    final response = await createPrescriptionScanWithHttpInfo(clientScanId, images, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'PrescriptionScan',) as PrescriptionScan;
    
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /medicine/prescriptions/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> deletePrescriptionWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/prescriptions/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'DELETE',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [String] id (required):
  Future<void> deletePrescription(String id, { Future<void>? abortTrigger, }) async {
    final response = await deletePrescriptionWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Discards the scan, its photos and what was read. For a saved scan, stopMedicines is required: true stops its medicines (past answers kept), false keeps them.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [String] stopMedicines:
  Future<Response> deletePrescriptionScanWithHttpInfo(String id, { String? stopMedicines, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/prescription-scans/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (stopMedicines != null) {
      queryParams.addAll(_queryParams('', 'stopMedicines', stopMedicines));
    }

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'DELETE',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Discards the scan, its photos and what was read. For a saved scan, stopMedicines is required: true stops its medicines (past answers kept), false keeps them.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [String] stopMedicines:
  Future<void> deletePrescriptionScan(String id, { String? stopMedicines, Future<void>? abortTrigger, }) async {
    final response = await deletePrescriptionScanWithHttpInfo(id, stopMedicines: stopMedicines, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Removes the photo(s) only; the saved medicines stay.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> deletePrescriptionScanImagesWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/prescription-scans/{id}/images'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'DELETE',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Removes the photo(s) only; the saved medicines stay.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<void> deletePrescriptionScanImages(String id, { Future<void>? abortTrigger, }) async {
    final response = await deletePrescriptionScanImagesWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'DELETE /medicine/uploads/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> deletePrescriptionUploadWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/uploads/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'DELETE',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [String] id (required):
  Future<void> deletePrescriptionUpload(String id, { Future<void>? abortTrigger, }) async {
    final response = await deletePrescriptionUploadWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'POST /medicine/suggestions/{id}/dismiss' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> dismissMedicineSuggestionWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/suggestions/{id}/dismiss'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [String] id (required):
  Future<void> dismissMedicineSuggestion(String id, { Future<void>? abortTrigger, }) async {
    final response = await dismissMedicineSuggestionWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'GET /medicine/adherence' operation and returns the [Response].
  Future<Response> getAdherenceWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/adherence';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  Future<Adherence?> getAdherence({ Future<void>? abortTrigger, }) async {
    final response = await getAdherenceWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'Adherence',) as Adherence;
    
    }
    return null;
  }

  /// The doses and prompts ahead, for the phone to schedule its own notifications.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [int] days:
  Future<Response> getMedicineScheduleWithHttpInfo({ int? days, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/schedule';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (days != null) {
      queryParams.addAll(_queryParams('', 'days', days));
    }

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// The doses and prompts ahead, for the phone to schedule its own notifications.
  ///
  /// Parameters:
  ///
  /// * [int] days:
  Future<MedicineSchedule?> getMedicineSchedule({ int? days, Future<void>? abortTrigger, }) async {
    final response = await getMedicineScheduleWithHttpInfo(days: days, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MedicineSchedule',) as MedicineSchedule;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /me/medicine-settings' operation and returns the [Response].
  Future<Response> getMedicineSettingsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/medicine-settings';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  Future<MedicineSettings?> getMedicineSettings({ Future<void>? abortTrigger, }) async {
    final response = await getMedicineSettingsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MedicineSettings',) as MedicineSettings;
    
    }
    return null;
  }

  /// One scan; includes the draft to review while status is needs_review.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> getPrescriptionScanWithHttpInfo(String id, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/prescription-scans/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// One scan; includes the draft to review while status is needs_review.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<PrescriptionScan?> getPrescriptionScan(String id, { Future<void>? abortTrigger, }) async {
    final response = await getPrescriptionScanWithHttpInfo(id, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'PrescriptionScan',) as PrescriptionScan;
    
    }
    return null;
  }

  /// A link to one page of the photo, valid for 10 minutes. Never log it.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [int] page:
  Future<Response> getPrescriptionScanImageUrlWithHttpInfo(String id, { int? page, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/prescription-scans/{id}/image-url'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (page != null) {
      queryParams.addAll(_queryParams('', 'page', page));
    }

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// A link to one page of the photo, valid for 10 minutes. Never log it.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [int] page:
  Future<GetJournalAudioUrl200Response?> getPrescriptionScanImageUrl(String id, { int? page, Future<void>? abortTrigger, }) async {
    final response = await getPrescriptionScanImageUrlWithHttpInfo(id, page: page, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'GetJournalAudioUrl200Response',) as GetJournalAudioUrl200Response;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /medicine/today' operation and returns the [Response].
  Future<Response> getTodayDosesWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/today';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  Future<MedicineToday?> getTodayDoses({ Future<void>? abortTrigger, }) async {
    final response = await getTodayDosesWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MedicineToday',) as MedicineToday;
    
    }
    return null;
  }

  /// Performs an HTTP 'GET /medicine/suggestions' operation and returns the [Response].
  Future<Response> listMedicineSuggestionsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/suggestions';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  Future<List<MedicineSuggestion>?> listMedicineSuggestions({ Future<void>? abortTrigger, }) async {
    final response = await listMedicineSuggestionsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<MedicineSuggestion>') as List)
        .cast<MedicineSuggestion>()
        .toList(growable: false);

    }
    return null;
  }

  /// The patient's own scans, newest first. Patients only; anyone else gets 404.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> listPrescriptionScansWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/prescription-scans';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// The patient's own scans, newest first. Patients only; anyone else gets 404.
  Future<List<PrescriptionScan>?> listPrescriptionScans({ Future<void>? abortTrigger, }) async {
    final response = await listPrescriptionScansWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<PrescriptionScan>') as List)
        .cast<PrescriptionScan>()
        .toList(growable: false);

    }
    return null;
  }

  /// Performs an HTTP 'GET /medicine/uploads' operation and returns the [Response].
  Future<Response> listPrescriptionUploadsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/uploads';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  Future<List<PrescriptionUpload>?> listPrescriptionUploads({ Future<void>? abortTrigger, }) async {
    final response = await listPrescriptionUploadsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<PrescriptionUpload>') as List)
        .cast<PrescriptionUpload>()
        .toList(growable: false);

    }
    return null;
  }

  /// Performs an HTTP 'GET /medicine/prescriptions' operation and returns the [Response].
  Future<Response> listPrescriptionsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/prescriptions';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  Future<List<Prescription>?> listPrescriptions({ Future<void>? abortTrigger, }) async {
    final response = await listPrescriptionsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<Prescription>') as List)
        .cast<Prescription>()
        .toList(growable: false);

    }
    return null;
  }

  /// Performs an HTTP 'POST /medicine/reminders/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [RespondReminderRequest] respondReminderRequest (required):
  Future<Response> respondReminderWithHttpInfo(String id, RespondReminderRequest respondReminderRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/reminders/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = respondReminderRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [RespondReminderRequest] respondReminderRequest (required):
  Future<Dose?> respondReminder(String id, RespondReminderRequest respondReminderRequest, { Future<void>? abortTrigger, }) async {
    final response = await respondReminderWithHttpInfo(id, respondReminderRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'Dose',) as Dose;
    
    }
    return null;
  }

  /// Pause, carry on or stop a medicine. A finished course can't be switched back on (409 course_finished); edit its schedule instead.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [SetPrescriptionStatusRequest] setPrescriptionStatusRequest (required):
  Future<Response> setPrescriptionStatusWithHttpInfo(String id, SetPrescriptionStatusRequest setPrescriptionStatusRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/prescriptions/{id}/status'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = setPrescriptionStatusRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Pause, carry on or stop a medicine. A finished course can't be switched back on (409 course_finished); edit its schedule instead.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [SetPrescriptionStatusRequest] setPrescriptionStatusRequest (required):
  Future<Prescription?> setPrescriptionStatus(String id, SetPrescriptionStatusRequest setPrescriptionStatusRequest, { Future<void>? abortTrigger, }) async {
    final response = await setPrescriptionStatusWithHttpInfo(id, setPrescriptionStatusRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'Prescription',) as Prescription;
    
    }
    return null;
  }

  /// Performs an HTTP 'PUT /me/medicine-settings' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [MedicineSettingsInput] medicineSettingsInput (required):
  Future<Response> updateMedicineSettingsWithHttpInfo(MedicineSettingsInput medicineSettingsInput, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/medicine-settings';

    // ignore: prefer_final_locals
    Object? postBody = medicineSettingsInput;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'PUT',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [MedicineSettingsInput] medicineSettingsInput (required):
  Future<MedicineSettings?> updateMedicineSettings(MedicineSettingsInput medicineSettingsInput, { Future<void>? abortTrigger, }) async {
    final response = await updateMedicineSettingsWithHttpInfo(medicineSettingsInput, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'MedicineSettings',) as MedicineSettings;
    
    }
    return null;
  }

  /// Performs an HTTP 'PUT /medicine/prescriptions/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [PrescriptionInput] prescriptionInput (required):
  Future<Response> updatePrescriptionWithHttpInfo(String id, PrescriptionInput prescriptionInput, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/prescriptions/{id}'
      .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = prescriptionInput;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'PUT',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [PrescriptionInput] prescriptionInput (required):
  Future<Prescription?> updatePrescription(String id, PrescriptionInput prescriptionInput, { Future<void>? abortTrigger, }) async {
    final response = await updatePrescriptionWithHttpInfo(id, prescriptionInput, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'Prescription',) as Prescription;
    
    }
    return null;
  }

  /// Raw body (image/jpeg, image/png, image/webp, image/heic or application/pdf, up to 5 MB). File name in the X-Filename header.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [MultipartFile] body (required):
  ///
  /// * [String] xFilename:
  Future<Response> uploadPrescriptionWithHttpInfo(MultipartFile body, { String? xFilename, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/medicine/uploads';

    // ignore: prefer_final_locals
    Object? postBody = body;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (xFilename != null) {
      headerParams[r'X-Filename'] = parameterToString(xFilename);
    }

    const contentTypes = <String>['application/octet-stream'];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Raw body (image/jpeg, image/png, image/webp, image/heic or application/pdf, up to 5 MB). File name in the X-Filename header.
  ///
  /// Parameters:
  ///
  /// * [MultipartFile] body (required):
  ///
  /// * [String] xFilename:
  Future<PrescriptionUpload?> uploadPrescription(MultipartFile body, { String? xFilename, Future<void>? abortTrigger, }) async {
    final response = await uploadPrescriptionWithHttpInfo(body, xFilename: xFilename, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'PrescriptionUpload',) as PrescriptionUpload;
    
    }
    return null;
  }
}
