//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

library openapi.api;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:http/http.dart';
import 'package:intl/intl.dart';
import 'package:meta/meta.dart';

part 'api_client.dart';
part 'api_helper.dart';
part 'api_exception.dart';
part 'auth/authentication.dart';
part 'auth/api_key_auth.dart';
part 'auth/oauth.dart';
part 'auth/http_basic_auth.dart';
part 'auth/http_bearer_auth.dart';

part 'api/admin_api.dart';
part 'api/assessments_api.dart';
part 'api/auth_api.dart';
part 'api/chat_api.dart';
part 'api/checkins_api.dart';
part 'api/games_api.dart';
part 'api/journal_api.dart';
part 'api/medicine_api.dart';
part 'api/music_api.dart';
part 'api/profile_api.dart';
part 'api/realtime_api.dart';
part 'api/risk_api.dart';
part 'api/safebox_api.dart';
part 'api/support_api.dart';
part 'api/weekly_progress_api.dart';

part 'model/add_playlist_item201_response.dart';
part 'model/add_youtube_favorite_request.dart';
part 'model/adherence.dart';
part 'model/adherence_days_inner.dart';
part 'model/admin_create_question_set_version201_response.dart';
part 'model/admin_question.dart';
part 'model/admin_question_set.dart';
part 'model/admin_resolve_flag_request.dart';
part 'model/admin_reveal_flag200_response.dart';
part 'model/admin_reveal_flag_request.dart';
part 'model/admin_update_game_config_request.dart';
part 'model/analytics.dart';
part 'model/analytics_period.dart';
part 'model/analytics_week.dart';
part 'model/assessment_part.dart';
part 'model/assessment_result.dart';
part 'model/assessment_submit.dart';
part 'model/assessment_summary.dart';
part 'model/assessments_due.dart';
part 'model/audit_log_entry.dart';
part 'model/audit_log_page.dart';
part 'model/auth_response.dart';
part 'model/auth_response_user.dart';
part 'model/chat_message.dart';
part 'model/chat_reply.dart';
part 'model/chatbot_volume.dart';
part 'model/checkin_next.dart';
part 'model/checkin_result.dart';
part 'model/checkin_result_checkin.dart';
part 'model/checkin_submit.dart';
part 'model/checkin_submit_answers_inner.dart';
part 'model/checkin_summary.dart';
part 'model/companion_memory.dart';
part 'model/conversation.dart';
part 'model/conversation_summary.dart';
part 'model/create_conversation_request.dart';
part 'model/create_text_journal_request.dart';
part 'model/create_voice_journal_request.dart';
part 'model/crisis_keyword.dart';
part 'model/crisis_keyword_input.dart';
part 'model/delete_my_account_request.dart';
part 'model/dose.dart';
part 'model/emergency_contact_input.dart';
part 'model/emergency_support.dart';
part 'model/emergency_support_emergency_contacts_inner.dart';
part 'model/emergency_support_helplines_inner.dart';
part 'model/game.dart';
part 'model/game_session.dart';
part 'model/game_session_input.dart';
part 'model/game_session_result.dart';
part 'model/game_session_result_session.dart';
part 'model/game_usage.dart';
part 'model/get_realtime_info200_response.dart';
part 'model/helpline.dart';
part 'model/helpline_input.dart';
part 'model/inline_object.dart';
part 'model/inline_object_error.dart';
part 'model/journal_entry.dart';
part 'model/journal_result.dart';
part 'model/login_request.dart';
part 'model/me.dart';
part 'model/me_current_medicines_inner.dart';
part 'model/me_emergency_contacts_inner.dart';
part 'model/medicine_library_input.dart';
part 'model/medicine_library_item.dart';
part 'model/medicine_suggestion.dart';
part 'model/medicine_today.dart';
part 'model/model_report.dart';
part 'model/model_reports.dart';
part 'model/model_reports_usage_inner.dart';
part 'model/moderation_flag.dart';
part 'model/music_insights.dart';
part 'model/music_insights_insight.dart';
part 'model/music_mix.dart';
part 'model/music_mix_support.dart';
part 'model/music_mood.dart';
part 'model/music_moods.dart';
part 'model/music_moods_moods_inner.dart';
part 'model/music_search.dart';
part 'model/music_track.dart';
part 'model/music_usage.dart';
part 'model/music_usage_moods_inner.dart';
part 'model/onboarding_request.dart';
part 'model/onboarding_request_baseline.dart';
part 'model/onboarding_request_baseline_answers_inner.dart';
part 'model/patient_profile.dart';
part 'model/playlist_detail.dart';
part 'model/playlist_input.dart';
part 'model/playlist_list.dart';
part 'model/playlist_patch.dart';
part 'model/playlist_summary.dart';
part 'model/prescription.dart';
part 'model/prescription_input.dart';
part 'model/prescription_review.dart';
part 'model/prescription_review_patient.dart';
part 'model/prescription_review_patient_reminders_inner.dart';
part 'model/prescription_upload.dart';
part 'model/profile_update.dart';
part 'model/question.dart';
part 'model/question_set.dart';
part 'model/question_set_version_request.dart';
part 'model/question_set_version_request_questions_inner.dart';
part 'model/question_set_version_request_questions_inner_options_inner.dart';
part 'model/refresh200_response.dart';
part 'model/refresh_request.dart';
part 'model/register_device_request.dart';
part 'model/reorder_playlist_request.dart';
part 'model/report_summary.dart';
part 'model/report_summary_day_labels.dart';
part 'model/report_summary_earlier.dart';
part 'model/report_summary_games.dart';
part 'model/report_summary_journal.dart';
part 'model/report_summary_medicine.dart';
part 'model/report_summary_monthly_check.dart';
part 'model/report_summary_weekly_progress.dart';
part 'model/report_summary_weekly_progress_latest.dart';
part 'model/report_summary_weekly_progress_weeks_inner.dart';
part 'model/respond_reminder_request.dart';
part 'model/return_medicine_request.dart';
part 'model/review_prescription200_response.dart';
part 'model/review_prescription_request.dart';
part 'model/risk_band_counts.dart';
part 'model/risk_day.dart';
part 'model/risk_today.dart';
part 'model/safebox_item.dart';
part 'model/safebox_item_input.dart';
part 'model/safebox_suggestion.dart';
part 'model/send_chat_message_request.dart';
part 'model/set_track_opinion_request.dart';
part 'model/signup_request.dart';
part 'model/start_listen_session201_response.dart';
part 'model/start_listen_session_request.dart';
part 'model/starter_playlist.dart';
part 'model/submit_onboarding201_response.dart';
part 'model/submit_onboarding201_response_assessment.dart';
part 'model/support_event.dart';
part 'model/track_ref.dart';
part 'model/update_listen_session_request.dart';
part 'model/update_weekly_reminder_request.dart';
part 'model/weekly_progress_history.dart';
part 'model/weekly_progress_history_bands.dart';
part 'model/weekly_progress_history_weeks_inner.dart';
part 'model/weekly_progress_questions.dart';
part 'model/weekly_progress_questions_intro.dart';
part 'model/weekly_progress_record.dart';
part 'model/weekly_progress_result.dart';
part 'model/weekly_progress_result_areas.dart';
part 'model/weekly_progress_result_previous.dart';
part 'model/weekly_progress_status.dart';
part 'model/weekly_progress_submit.dart';
part 'model/weekly_reminder.dart';
part 'model/wp_question.dart';
part 'model/wp_scores.dart';


/// An [ApiClient] instance that uses the default values obtained from
/// the OpenAPI specification file.
var defaultApiClient = ApiClient();

const _delimiters = {'csv': ',', 'ssv': ' ', 'tsv': '\t', 'pipes': '|'};
const _dateEpochMarker = 'epoch';
const _deepEquality = DeepCollectionEquality();
final _dateFormatter = DateFormat('yyyy-MM-dd');
final _regList = RegExp(r'^List<(.*)>$');
final _regSet = RegExp(r'^Set<(.*)>$');
final _regMap = RegExp(r'^Map<String,(.*)>$');

bool _isEpochMarker(String? pattern) => pattern == _dateEpochMarker || pattern == '/$_dateEpochMarker/';
