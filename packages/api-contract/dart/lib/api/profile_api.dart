//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


class ProfileApi {
  ProfileApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// \"Delete my data\" (spec §9.5). Patients only; needs the password again. Permanently removes the account and every row about the person in one transaction. The audit log records only that an account was deleted, under a one-way pseudonym.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [DeleteMyAccountRequest] deleteMyAccountRequest (required):
  Future<Response> deleteMyAccountWithHttpInfo(DeleteMyAccountRequest deleteMyAccountRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/account';

    // ignore: prefer_final_locals
    Object? postBody = deleteMyAccountRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];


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

  /// \"Delete my data\" (spec §9.5). Patients only; needs the password again. Permanently removes the account and every row about the person in one transaction. The audit log records only that an account was deleted, under a one-way pseudonym.
  ///
  /// Parameters:
  ///
  /// * [DeleteMyAccountRequest] deleteMyAccountRequest (required):
  Future<void> deleteMyAccount(DeleteMyAccountRequest deleteMyAccountRequest, { Future<void>? abortTrigger, }) async {
    final response = await deleteMyAccountWithHttpInfo(deleteMyAccountRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// \"Download my data\". Patients only. Everything MindPulse keeps about the person as one JSON file (Content-Disposition attachment), with encrypted text decrypted for its owner. Left out, and listed in the file's `about.notIncluded`: the password hash, sign-in tokens, push addresses, staff review records, the numbers behind the day labels, and big files (pictures and prescription uploads are listed, not attached). The audit log records that an export happened, never its content.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> exportMyDataWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/export';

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

  /// \"Download my data\". Patients only. Everything MindPulse keeps about the person as one JSON file (Content-Disposition attachment), with encrypted text decrypted for its owner. Left out, and listed in the file's `about.notIncluded`: the password hash, sign-in tokens, push addresses, staff review records, the numbers behind the day labels, and big files (pictures and prescription uploads are listed, not attached). The audit log records that an export happened, never its content.
  Future<Map<String, Object?>?> exportMyData({ Future<void>? abortTrigger, }) async {
    final response = await exportMyDataWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return Map<String, Object?>.from(await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'Map<String, Object?>'),);

    }
    return null;
  }

  /// Performs an HTTP 'GET /me/profile' operation and returns the [Response].
  Future<Response> getProfileWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/profile';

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

  Future<Me?> getProfile({ Future<void>? abortTrigger, }) async {
    final response = await getProfileWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'Me',) as Me;
    
    }
    return null;
  }

  /// All three sign-up sections in one transaction; creates the baseline assessment. PHQ-9 ≥ 20 or item 9 > 0 returns an emergency supportEvent — the client must open Emergency Support before the home screen. Raw scores are never returned.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [OnboardingRequest] onboardingRequest (required):
  Future<Response> submitOnboardingWithHttpInfo(OnboardingRequest onboardingRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/onboarding';

    // ignore: prefer_final_locals
    Object? postBody = onboardingRequest;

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

  /// All three sign-up sections in one transaction; creates the baseline assessment. PHQ-9 ≥ 20 or item 9 > 0 returns an emergency supportEvent — the client must open Emergency Support before the home screen. Raw scores are never returned.
  ///
  /// Parameters:
  ///
  /// * [OnboardingRequest] onboardingRequest (required):
  Future<SubmitOnboarding201Response?> submitOnboarding(OnboardingRequest onboardingRequest, { Future<void>? abortTrigger, }) async {
    final response = await submitOnboardingWithHttpInfo(onboardingRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'SubmitOnboarding201Response',) as SubmitOnboarding201Response;
    
    }
    return null;
  }

  /// Performs an HTTP 'PUT /me/profile' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [ProfileUpdate] profileUpdate (required):
  Future<Response> updateProfileWithHttpInfo(ProfileUpdate profileUpdate, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/profile';

    // ignore: prefer_final_locals
    Object? postBody = profileUpdate;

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
  /// * [ProfileUpdate] profileUpdate (required):
  Future<Me?> updateProfile(ProfileUpdate profileUpdate, { Future<void>? abortTrigger, }) async {
    final response = await updateProfileWithHttpInfo(profileUpdate, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'Me',) as Me;
    
    }
    return null;
  }
}
