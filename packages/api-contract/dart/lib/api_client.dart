//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ApiClient {
  ApiClient({this.basePath = 'http://localhost:4000/api/v1', this.authentication,});

  final String basePath;
  final Authentication? authentication;

  var _client = Client();
  final _defaultHeaderMap = <String, String>{};

  /// Returns the current HTTP [Client] instance to use in this class.
  ///
  /// The return value is guaranteed to never be null.
  Client get client => _client;

  /// Requests to use a new HTTP [Client] in this class.
  set client(Client newClient) {
    _client = newClient;
  }

  Map<String, String> get defaultHeaderMap => _defaultHeaderMap;

  void addDefaultHeader(String key, String value) {
     _defaultHeaderMap[key] = value;
  }

  // We don't use a Map<String, String> for queryParams.
  // If collectionFormat is 'multi', a key might appear multiple times.
  Future<Response> invokeAPI(
    String path,
    String method,
    List<QueryParam> queryParams,
    Object? body,
    Map<String, String> headerParams,
    Map<String, String> formParams,
    String? contentType, {
    Future<void>? abortTrigger,
  }) async {
    await authentication?.applyToParams(queryParams, headerParams);

    headerParams.addAll(_defaultHeaderMap);
    if (contentType != null) {
      headerParams['Content-Type'] = contentType;
    }

    final urlEncodedQueryParams = queryParams.map((param) => '$param');
    final queryString = urlEncodedQueryParams.isNotEmpty ? '?${urlEncodedQueryParams.join('&')}' : '';
    final uri = Uri.parse('$basePath$path$queryString');

    try {
      // Special case for uploading a single file which isn't a 'multipart/form-data'.
      if (
        body is MultipartFile && (contentType == null ||
        !contentType.toLowerCase().startsWith('multipart/form-data'))
      ) {
        final request = AbortableStreamedRequest(method, uri, abortTrigger: abortTrigger);
        request.headers.addAll(headerParams);
        request.contentLength = body.length;
        body.finalize().listen(
          request.sink.add,
          onDone: request.sink.close,
          // ignore: avoid_types_on_closure_parameters
          onError: (Object error, StackTrace trace) => request.sink.close(),
          cancelOnError: true,
        );
        final response = await _client.send(request);
        return Response.fromStream(response);
      }

      if (body is MultipartRequest) {
        final request = AbortableMultipartRequest(method, uri, abortTrigger: abortTrigger);
        request.fields.addAll(body.fields);
        request.files.addAll(body.files);
        request.headers.addAll(body.headers);
        request.headers.addAll(headerParams);
        final response = await _client.send(request);
        return Response.fromStream(response);
      }

      final msgBody = contentType == 'application/x-www-form-urlencoded'
        ? formParams
        : await serializeAsync(body);
      final nullableHeaderParams = headerParams.isEmpty ? null : headerParams;

      final request = AbortableRequest(method, uri, abortTrigger: abortTrigger);
      if (nullableHeaderParams != null) {
        request.headers.addAll(nullableHeaderParams);
      }
      if (msgBody is String && msgBody.isNotEmpty) {
        request.body = msgBody;
      } else if (msgBody is List<int> && msgBody.isNotEmpty) {
        request.bodyBytes = msgBody;
      } else if (msgBody is Map<String, String>) {
        request.bodyFields = msgBody;
      }
      final response = await _client.send(request);
      return Response.fromStream(response);
    } on SocketException catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.badRequest,
        'Socket operation failed: $method $path',
        error,
        trace,
      );
    } on TlsException catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.badRequest,
        'TLS/SSL communication failed: $method $path',
        error,
        trace,
      );
    } on IOException catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.badRequest,
        'I/O operation failed: $method $path',
        error,
        trace,
      );
    } on ClientException catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.badRequest,
        'HTTP connection failed: $method $path',
        error,
        trace,
      );
    } on Exception catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.badRequest,
        'Exception occurred: $method $path',
        error,
        trace,
      );
    }
  }

  Future<dynamic> deserializeAsync(String value, String targetType, {bool growable = false,}) async =>
    // ignore: deprecated_member_use_from_same_package
    deserialize(value, targetType, growable: growable);

  @Deprecated('Scheduled for removal in OpenAPI Generator 6.x. Use deserializeAsync() instead.')
  dynamic deserialize(String value, String targetType, {bool growable = false,}) {
    // Remove all spaces. Necessary for regular expressions as well.
    targetType = targetType.replaceAll(' ', ''); // ignore: parameter_assignments

    // If the expected target type is String, nothing to do...
    return targetType == 'String'
      ? value
      : fromJson(json.decode(value), targetType, growable: growable);
  }

  // ignore: deprecated_member_use_from_same_package
  Future<String> serializeAsync(Object? value) async => serialize(value);

  @Deprecated('Scheduled for removal in OpenAPI Generator 6.x. Use serializeAsync() instead.')
  String serialize(Object? value) => value == null ? '' : json.encode(value);

  /// Returns a native instance of an OpenAPI class matching the [specified type][targetType].
  static dynamic fromJson(dynamic value, String targetType, {bool growable = false,}) {
    try {
      switch (targetType) {
        case 'String':
          return value is String ? value : value.toString();
        case 'int':
          return value is int ? value : int.parse('$value');
        case 'double':
          return value is double ? value : double.parse('$value');
        case 'bool':
          if (value is bool) {
            return value;
          }
          final valueString = '$value'.toLowerCase();
          return valueString == 'true' || valueString == '1';
        case 'DateTime':
          return value is DateTime ? value : DateTime.tryParse(value);
        case 'AddPlaylistItem201Response':
          return AddPlaylistItem201Response.fromJson(value);
        case 'AddPlaylistItemRequest':
          return AddPlaylistItemRequest.fromJson(value);
        case 'AddToMusicLibrary201Response':
          return AddToMusicLibrary201Response.fromJson(value);
        case 'AddYoutubeFavoriteRequest':
          return AddYoutubeFavoriteRequest.fromJson(value);
        case 'Adherence':
          return Adherence.fromJson(value);
        case 'AdherenceDaysInner':
          return AdherenceDaysInner.fromJson(value);
        case 'AdminBlockMusicRequest':
          return AdminBlockMusicRequest.fromJson(value);
        case 'AdminCheckMoodCanvasDesignRequest':
          return AdminCheckMoodCanvasDesignRequest.fromJson(value);
        case 'AdminCreateQuestionSetVersion201Response':
          return AdminCreateQuestionSetVersion201Response.fromJson(value);
        case 'AdminGetMoodCanvasDesign200Response':
          return AdminGetMoodCanvasDesign200Response.fromJson(value);
        case 'AdminListBlockedMusic200Response':
          return AdminListBlockedMusic200Response.fromJson(value);
        case 'AdminListMusicCategories200Response':
          return AdminListMusicCategories200Response.fromJson(value);
        case 'AdminQuestion':
          return AdminQuestion.fromJson(value);
        case 'AdminQuestionSet':
          return AdminQuestionSet.fromJson(value);
        case 'AdminResolveFlagRequest':
          return AdminResolveFlagRequest.fromJson(value);
        case 'AdminRevealFlag200Response':
          return AdminRevealFlag200Response.fromJson(value);
        case 'AdminRevealFlagRequest':
          return AdminRevealFlagRequest.fromJson(value);
        case 'AdminSearchMusic200Response':
          return AdminSearchMusic200Response.fromJson(value);
        case 'AdminUpdateGameConfigRequest':
          return AdminUpdateGameConfigRequest.fromJson(value);
        case 'AdminUpdateMoodCanvasDesignRequest':
          return AdminUpdateMoodCanvasDesignRequest.fromJson(value);
        case 'Analytics':
          return Analytics.fromJson(value);
        case 'AnalyticsPeriod':
          return AnalyticsPeriod.fromJson(value);
        case 'AnalyticsWeek':
          return AnalyticsWeek.fromJson(value);
        case 'AssessmentPart':
          return AssessmentPart.fromJson(value);
        case 'AssessmentResult':
          return AssessmentResult.fromJson(value);
        case 'AssessmentSubmit':
          return AssessmentSubmit.fromJson(value);
        case 'AssessmentSummary':
          return AssessmentSummary.fromJson(value);
        case 'AssessmentsDue':
          return AssessmentsDue.fromJson(value);
        case 'AuditLogEntry':
          return AuditLogEntry.fromJson(value);
        case 'AuditLogPage':
          return AuditLogPage.fromJson(value);
        case 'AuthResponse':
          return AuthResponse.fromJson(value);
        case 'AuthResponseUser':
          return AuthResponseUser.fromJson(value);
        case 'ChatMessage':
          return ChatMessage.fromJson(value);
        case 'ChatReply':
          return ChatReply.fromJson(value);
        case 'ChatbotVolume':
          return ChatbotVolume.fromJson(value);
        case 'CheckinNext':
          return CheckinNext.fromJson(value);
        case 'CheckinResult':
          return CheckinResult.fromJson(value);
        case 'CheckinResultCheckin':
          return CheckinResultCheckin.fromJson(value);
        case 'CheckinSubmit':
          return CheckinSubmit.fromJson(value);
        case 'CheckinSubmitAnswersInner':
          return CheckinSubmitAnswersInner.fromJson(value);
        case 'CheckinSummary':
          return CheckinSummary.fromJson(value);
        case 'CompanionMemory':
          return CompanionMemory.fromJson(value);
        case 'Conversation':
          return Conversation.fromJson(value);
        case 'ConversationSummary':
          return ConversationSummary.fromJson(value);
        case 'CreateConversationRequest':
          return CreateConversationRequest.fromJson(value);
        case 'CreateTextJournalRequest':
          return CreateTextJournalRequest.fromJson(value);
        case 'CrisisKeyword':
          return CrisisKeyword.fromJson(value);
        case 'CrisisKeywordInput':
          return CrisisKeywordInput.fromJson(value);
        case 'DeleteMyAccountRequest':
          return DeleteMyAccountRequest.fromJson(value);
        case 'Dose':
          return Dose.fromJson(value);
        case 'DoseTime':
          return DoseTime.fromJson(value);
        case 'EmergencyContactInput':
          return EmergencyContactInput.fromJson(value);
        case 'EmergencySupport':
          return EmergencySupport.fromJson(value);
        case 'EmergencySupportEmergencyContactsInner':
          return EmergencySupportEmergencyContactsInner.fromJson(value);
        case 'EmergencySupportHelplinesInner':
          return EmergencySupportHelplinesInner.fromJson(value);
        case 'Game':
          return Game.fromJson(value);
        case 'GameConfig':
          return GameConfig.fromJson(value);
        case 'GameHistoryItem':
          return GameHistoryItem.fromJson(value);
        case 'GameProgress':
          return GameProgress.fromJson(value);
        case 'GameProgressInput':
          return GameProgressInput.fromJson(value);
        case 'GameSession':
          return GameSession.fromJson(value);
        case 'GameSessionBatchItem':
          return GameSessionBatchItem.fromJson(value);
        case 'GameSessionBatchResult':
          return GameSessionBatchResult.fromJson(value);
        case 'GameSessionBatchResultResultsInner':
          return GameSessionBatchResultResultsInner.fromJson(value);
        case 'GameSessionBatchResultResultsInnerSession':
          return GameSessionBatchResultResultsInnerSession.fromJson(value);
        case 'GameSessionInput':
          return GameSessionInput.fromJson(value);
        case 'GameSessionResult':
          return GameSessionResult.fromJson(value);
        case 'GameSessionResultSession':
          return GameSessionResultSession.fromJson(value);
        case 'GameSettings':
          return GameSettings.fromJson(value);
        case 'GameSettingsInput':
          return GameSettingsInput.fromJson(value);
        case 'GameSettingsOptions':
          return GameSettingsOptions.fromJson(value);
        case 'GameUsage':
          return GameUsage.fromJson(value);
        case 'GetJournalAudioUrl200Response':
          return GetJournalAudioUrl200Response.fromJson(value);
        case 'GetJournalSettings200Response':
          return GetJournalSettings200Response.fromJson(value);
        case 'GetRealtimeInfo200Response':
          return GetRealtimeInfo200Response.fromJson(value);
        case 'Helpline':
          return Helpline.fromJson(value);
        case 'HelplineInput':
          return HelplineInput.fromJson(value);
        case 'InlineObject':
          return InlineObject.fromJson(value);
        case 'InlineObjectError':
          return InlineObjectError.fromJson(value);
        case 'JournalEntry':
          return JournalEntry.fromJson(value);
        case 'JournalResult':
          return JournalResult.fromJson(value);
        case 'ListMusicLibrary200Response':
          return ListMusicLibrary200Response.fromJson(value);
        case 'ListMusicLibraryRefs200Response':
          return ListMusicLibraryRefs200Response.fromJson(value);
        case 'ListRecentlyPlayed200Response':
          return ListRecentlyPlayed200Response.fromJson(value);
        case 'ListRecentlyPlayed200ResponseItemsInner':
          return ListRecentlyPlayed200ResponseItemsInner.fromJson(value);
        case 'LoginRequest':
          return LoginRequest.fromJson(value);
        case 'Me':
          return Me.fromJson(value);
        case 'MeCurrentMedicinesInner':
          return MeCurrentMedicinesInner.fromJson(value);
        case 'MeEmergencyContactsInner':
          return MeEmergencyContactsInner.fromJson(value);
        case 'MedicineDailyTimes':
          return MedicineDailyTimes.fromJson(value);
        case 'MedicineLibraryInput':
          return MedicineLibraryInput.fromJson(value);
        case 'MedicineLibraryItem':
          return MedicineLibraryItem.fromJson(value);
        case 'MedicineMealOffsets':
          return MedicineMealOffsets.fromJson(value);
        case 'MedicinePrompt':
          return MedicinePrompt.fromJson(value);
        case 'MedicineSchedule':
          return MedicineSchedule.fromJson(value);
        case 'MedicineSettings':
          return MedicineSettings.fromJson(value);
        case 'MedicineSettingsInput':
          return MedicineSettingsInput.fromJson(value);
        case 'MedicineSuggestion':
          return MedicineSuggestion.fromJson(value);
        case 'MedicineToday':
          return MedicineToday.fromJson(value);
        case 'ModelReport':
          return ModelReport.fromJson(value);
        case 'ModelReports':
          return ModelReports.fromJson(value);
        case 'ModelReportsUsageInner':
          return ModelReportsUsageInner.fromJson(value);
        case 'ModerationFlag':
          return ModerationFlag.fromJson(value);
        case 'MoodCanvasAdminDesign':
          return MoodCanvasAdminDesign.fromJson(value);
        case 'MoodCanvasArtwork':
          return MoodCanvasArtwork.fromJson(value);
        case 'MoodCanvasArtworkInput':
          return MoodCanvasArtworkInput.fromJson(value);
        case 'MoodCanvasArtworkMeta':
          return MoodCanvasArtworkMeta.fromJson(value);
        case 'MoodCanvasCategory':
          return MoodCanvasCategoryTypeTransformer().decode(value);
        case 'MoodCanvasDesign':
          return MoodCanvasDesign.fromJson(value);
        case 'MoodCanvasDesignInput':
          return MoodCanvasDesignInput.fromJson(value);
        case 'MoodCanvasDifficulty':
          return MoodCanvasDifficultyTypeTransformer().decode(value);
        case 'MoodCanvasSaved':
          return MoodCanvasSaved.fromJson(value);
        case 'MoodCanvasSvgCheck':
          return MoodCanvasSvgCheck.fromJson(value);
        case 'MovePlaylistItemRequest':
          return MovePlaylistItemRequest.fromJson(value);
        case 'MusicBlockedTrack':
          return MusicBlockedTrack.fromJson(value);
        case 'MusicCatalogueTrack':
          return MusicCatalogueTrack.fromJson(value);
        case 'MusicCategoryConfig':
          return MusicCategoryConfig.fromJson(value);
        case 'MusicCategoryConfigAudius':
          return MusicCategoryConfigAudius.fromJson(value);
        case 'MusicCategoryConfigJamendo':
          return MusicCategoryConfigJamendo.fromJson(value);
        case 'MusicCategoryId':
          return MusicCategoryIdTypeTransformer().decode(value);
        case 'MusicCategorySetting':
          return MusicCategorySetting.fromJson(value);
        case 'MusicCategorySettingPinnedTracksInner':
          return MusicCategorySettingPinnedTracksInner.fromJson(value);
        case 'MusicInsights':
          return MusicInsights.fromJson(value);
        case 'MusicInsightsInsight':
          return MusicInsightsInsight.fromJson(value);
        case 'MusicLicence':
          return MusicLicence.fromJson(value);
        case 'MusicMix':
          return MusicMix.fromJson(value);
        case 'MusicMixSupport':
          return MusicMixSupport.fromJson(value);
        case 'MusicMood':
          return MusicMoodTypeTransformer().decode(value);
        case 'MusicMoods':
          return MusicMoods.fromJson(value);
        case 'MusicMoodsMoodsInner':
          return MusicMoodsMoodsInner.fromJson(value);
        case 'MusicPickedTrack':
          return MusicPickedTrack.fromJson(value);
        case 'MusicPlayback':
          return MusicPlayback.fromJson(value);
        case 'MusicSearch':
          return MusicSearch.fromJson(value);
        case 'MusicTrack':
          return MusicTrack.fromJson(value);
        case 'MusicTrackPage':
          return MusicTrackPage.fromJson(value);
        case 'MusicUsage':
          return MusicUsage.fromJson(value);
        case 'MusicUsageMoodsInner':
          return MusicUsageMoodsInner.fromJson(value);
        case 'OnboardingRequest':
          return OnboardingRequest.fromJson(value);
        case 'OnboardingRequestBaseline':
          return OnboardingRequestBaseline.fromJson(value);
        case 'OnboardingRequestBaselineAnswersInner':
          return OnboardingRequestBaselineAnswersInner.fromJson(value);
        case 'PatientProfile':
          return PatientProfile.fromJson(value);
        case 'PlaylistDetail':
          return PlaylistDetail.fromJson(value);
        case 'PlaylistInput':
          return PlaylistInput.fromJson(value);
        case 'PlaylistList':
          return PlaylistList.fromJson(value);
        case 'PlaylistPatch':
          return PlaylistPatch.fromJson(value);
        case 'PlaylistSummary':
          return PlaylistSummary.fromJson(value);
        case 'Prescription':
          return Prescription.fromJson(value);
        case 'PrescriptionInput':
          return PrescriptionInput.fromJson(value);
        case 'PrescriptionReview':
          return PrescriptionReview.fromJson(value);
        case 'PrescriptionReviewPatient':
          return PrescriptionReviewPatient.fromJson(value);
        case 'PrescriptionReviewPatientRemindersInner':
          return PrescriptionReviewPatientRemindersInner.fromJson(value);
        case 'PrescriptionScan':
          return PrescriptionScan.fromJson(value);
        case 'PrescriptionScanConfirm':
          return PrescriptionScanConfirm.fromJson(value);
        case 'PrescriptionScanConfirmed':
          return PrescriptionScanConfirmed.fromJson(value);
        case 'PrescriptionScanConfirmedMedicinesInner':
          return PrescriptionScanConfirmedMedicinesInner.fromJson(value);
        case 'PrescriptionUpload':
          return PrescriptionUpload.fromJson(value);
        case 'ProfileUpdate':
          return ProfileUpdate.fromJson(value);
        case 'Question':
          return Question.fromJson(value);
        case 'QuestionSet':
          return QuestionSet.fromJson(value);
        case 'QuestionSetVersionRequest':
          return QuestionSetVersionRequest.fromJson(value);
        case 'QuestionSetVersionRequestQuestionsInner':
          return QuestionSetVersionRequestQuestionsInner.fromJson(value);
        case 'QuestionSetVersionRequestQuestionsInnerOptionsInner':
          return QuestionSetVersionRequestQuestionsInnerOptionsInner.fromJson(value);
        case 'RecordRecentlyPlayed201Response':
          return RecordRecentlyPlayed201Response.fromJson(value);
        case 'Refresh200Response':
          return Refresh200Response.fromJson(value);
        case 'RefreshRequest':
          return RefreshRequest.fromJson(value);
        case 'RegisterDeviceRequest':
          return RegisterDeviceRequest.fromJson(value);
        case 'ReorderPlaylistRequest':
          return ReorderPlaylistRequest.fromJson(value);
        case 'ReportSummary':
          return ReportSummary.fromJson(value);
        case 'ReportSummaryDayLabels':
          return ReportSummaryDayLabels.fromJson(value);
        case 'ReportSummaryEarlier':
          return ReportSummaryEarlier.fromJson(value);
        case 'ReportSummaryGames':
          return ReportSummaryGames.fromJson(value);
        case 'ReportSummaryJournal':
          return ReportSummaryJournal.fromJson(value);
        case 'ReportSummaryMedicine':
          return ReportSummaryMedicine.fromJson(value);
        case 'ReportSummaryMonthlyCheck':
          return ReportSummaryMonthlyCheck.fromJson(value);
        case 'ReportSummaryWeeklyProgress':
          return ReportSummaryWeeklyProgress.fromJson(value);
        case 'ReportSummaryWeeklyProgressLatest':
          return ReportSummaryWeeklyProgressLatest.fromJson(value);
        case 'ReportSummaryWeeklyProgressWeeksInner':
          return ReportSummaryWeeklyProgressWeeksInner.fromJson(value);
        case 'ResolveMusicTracks200Response':
          return ResolveMusicTracks200Response.fromJson(value);
        case 'ResolveMusicTracksRequest':
          return ResolveMusicTracksRequest.fromJson(value);
        case 'RespondReminderRequest':
          return RespondReminderRequest.fromJson(value);
        case 'ReturnMedicineRequest':
          return ReturnMedicineRequest.fromJson(value);
        case 'ReviewPrescription200Response':
          return ReviewPrescription200Response.fromJson(value);
        case 'ReviewPrescriptionRequest':
          return ReviewPrescriptionRequest.fromJson(value);
        case 'RiskBandCounts':
          return RiskBandCounts.fromJson(value);
        case 'RiskDay':
          return RiskDay.fromJson(value);
        case 'RiskToday':
          return RiskToday.fromJson(value);
        case 'RxConfirmedMedicine':
          return RxConfirmedMedicine.fromJson(value);
        case 'RxDraft':
          return RxDraft.fromJson(value);
        case 'RxDraftMedicine':
          return RxDraftMedicine.fromJson(value);
        case 'RxDraftMedicineConfidence':
          return RxDraftMedicineConfidence.fromJson(value);
        case 'RxDraftMedicineRegion':
          return RxDraftMedicineRegion.fromJson(value);
        case 'RxDuration':
          return RxDuration.fromJson(value);
        case 'RxField':
          return RxFieldTypeTransformer().decode(value);
        case 'RxForm':
          return RxFormTypeTransformer().decode(value);
        case 'RxMeal':
          return RxMealTypeTransformer().decode(value);
        case 'RxPhase':
          return RxPhase.fromJson(value);
        case 'RxSlotTimes':
          return RxSlotTimes.fromJson(value);
        case 'RxSlots':
          return RxSlots.fromJson(value);
        case 'RxStatus':
          return RxStatusTypeTransformer().decode(value);
        case 'SafeboxContent':
          return SafeboxContent.fromJson(value);
        case 'SafeboxContentInput':
          return SafeboxContentInput.fromJson(value);
        case 'SafeboxContentPage':
          return SafeboxContentPage.fromJson(value);
        case 'SafeboxItem':
          return SafeboxItem.fromJson(value);
        case 'SafeboxItemInput':
          return SafeboxItemInput.fromJson(value);
        case 'SafeboxSuggestion':
          return SafeboxSuggestion.fromJson(value);
        case 'ScheduledDose':
          return ScheduledDose.fromJson(value);
        case 'SendChatMessageRequest':
          return SendChatMessageRequest.fromJson(value);
        case 'SetPrescriptionStatusRequest':
          return SetPrescriptionStatusRequest.fromJson(value);
        case 'SetTrackOpinionRequest':
          return SetTrackOpinionRequest.fromJson(value);
        case 'SignupRequest':
          return SignupRequest.fromJson(value);
        case 'StartListenSession201Response':
          return StartListenSession201Response.fromJson(value);
        case 'StartListenSessionRequest':
          return StartListenSessionRequest.fromJson(value);
        case 'StarterPlaylist':
          return StarterPlaylist.fromJson(value);
        case 'SubmitOnboarding201Response':
          return SubmitOnboarding201Response.fromJson(value);
        case 'SubmitOnboarding201ResponseAssessment':
          return SubmitOnboarding201ResponseAssessment.fromJson(value);
        case 'SupportEvent':
          return SupportEvent.fromJson(value);
        case 'TrackRef':
          return TrackRef.fromJson(value);
        case 'UpdateJournalEntryRequest':
          return UpdateJournalEntryRequest.fromJson(value);
        case 'UpdateListenSessionRequest':
          return UpdateListenSessionRequest.fromJson(value);
        case 'UpdateWeeklyReminderRequest':
          return UpdateWeeklyReminderRequest.fromJson(value);
        case 'UploadGameSessionsRequest':
          return UploadGameSessionsRequest.fromJson(value);
        case 'WeeklyProgressHistory':
          return WeeklyProgressHistory.fromJson(value);
        case 'WeeklyProgressHistoryBands':
          return WeeklyProgressHistoryBands.fromJson(value);
        case 'WeeklyProgressHistoryWeeksInner':
          return WeeklyProgressHistoryWeeksInner.fromJson(value);
        case 'WeeklyProgressQuestions':
          return WeeklyProgressQuestions.fromJson(value);
        case 'WeeklyProgressQuestionsIntro':
          return WeeklyProgressQuestionsIntro.fromJson(value);
        case 'WeeklyProgressRecord':
          return WeeklyProgressRecord.fromJson(value);
        case 'WeeklyProgressResult':
          return WeeklyProgressResult.fromJson(value);
        case 'WeeklyProgressResultAreas':
          return WeeklyProgressResultAreas.fromJson(value);
        case 'WeeklyProgressResultPrevious':
          return WeeklyProgressResultPrevious.fromJson(value);
        case 'WeeklyProgressStatus':
          return WeeklyProgressStatus.fromJson(value);
        case 'WeeklyProgressSubmit':
          return WeeklyProgressSubmit.fromJson(value);
        case 'WeeklyReminder':
          return WeeklyReminder.fromJson(value);
        case 'WpQuestion':
          return WpQuestion.fromJson(value);
        case 'WpScores':
          return WpScores.fromJson(value);
        default:
          dynamic match;
          if (value is List && (match = _regList.firstMatch(targetType)?.group(1)) != null) {
            return value
              .map<dynamic>((dynamic v) => fromJson(v, match, growable: growable,))
              .toList(growable: growable);
          }
          if (value is Set && (match = _regSet.firstMatch(targetType)?.group(1)) != null) {
            return value
              .map<dynamic>((dynamic v) => fromJson(v, match, growable: growable,))
              .toSet();
          }
          if (value is Map && (match = _regMap.firstMatch(targetType)?.group(1)) != null) {
            return Map<String, dynamic>.fromIterables(
              value.keys.cast<String>(),
              value.values.map<dynamic>((dynamic v) => fromJson(v, match, growable: growable,)),
            );
          }
      }
    } on Exception catch (error, trace) {
      throw ApiException.withInner(HttpStatus.internalServerError, 'Exception during deserialization.', error, trace,);
    }
    throw ApiException(HttpStatus.internalServerError, 'Could not find a suitable class for deserialization',);
  }
}

/// Primarily intended for use in an isolate.
class DeserializationMessage {
  const DeserializationMessage({
    required this.json,
    required this.targetType,
    this.growable = false,
  });

  /// The JSON value to deserialize.
  final String json;

  /// Target type to deserialize to.
  final String targetType;

  /// Whether to make deserialized lists or maps growable.
  final bool growable;
}

/// Primarily intended for use in an isolate.
Future<dynamic> decodeAsync(DeserializationMessage message) async {
  // Remove all spaces. Necessary for regular expressions as well.
  final targetType = message.targetType.replaceAll(' ', '');

  // If the expected target type is String, nothing to do...
  return targetType == 'String'
    ? message.json
    : json.decode(message.json);
}

/// Primarily intended for use in an isolate.
Future<dynamic> deserializeAsync(DeserializationMessage message) async {
  // Remove all spaces. Necessary for regular expressions as well.
  final targetType = message.targetType.replaceAll(' ', '');

  // If the expected target type is String, nothing to do...
  return targetType == 'String'
    ? message.json
    : ApiClient.fromJson(
        json.decode(message.json),
        targetType,
        growable: message.growable,
      );
}

/// Primarily intended for use in an isolate.
Future<String> serializeAsync(Object? value) async => value == null ? '' : json.encode(value);
