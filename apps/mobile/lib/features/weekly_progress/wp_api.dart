import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindpulse_api/api.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/i18n.dart';
import '../../core/realtime.dart';
import '../../core/session.dart';
import '../medicine/dose_notifications.dart' show onNotificationRoute;

class WpReminder {
  WpReminder({required this.day, required this.time, required this.pushEnabled, required this.timezone});
  final int day;
  final String time;
  final bool pushEnabled;
  final String timezone;
  factory WpReminder.fromJson(Map<String, dynamic> j) =>
      WpReminder(day: (j['day'] as num).toInt(), time: j['time'] as String, pushEnabled: j['pushEnabled'] == true, timezone: j['timezone'] as String);
}

class WpStatus {
  WpStatus({required this.due, this.dueSince, required this.nextDueAt, this.lastCompletedAt, required this.showIntro, required this.reminder});
  final bool due;
  final DateTime? dueSince;
  final DateTime nextDueAt;
  final DateTime? lastCompletedAt;
  final bool showIntro;
  final WpReminder reminder;
  factory WpStatus.fromJson(Map<String, dynamic> j) => WpStatus(
        due: j['due'] == true,
        dueSince: j['dueSince'] == null ? null : DateTime.parse(j['dueSince'] as String),
        nextDueAt: DateTime.parse(j['nextDueAt'] as String),
        lastCompletedAt: j['lastCompletedAt'] == null ? null : DateTime.parse(j['lastCompletedAt'] as String),
        showIntro: j['showIntro'] == true,
        reminder: WpReminder.fromJson(j['reminder'] as Map<String, dynamic>),
      );
}

class WpOption {
  WpOption(this.value, this.label, this.labelBn);
  final Object value;
  final String label;
  final String? labelBn;
  String text(String lang) => lang == 'bn' && (labelBn ?? '').isNotEmpty ? labelBn! : label;
}

class WpQuestion {
  WpQuestion({required this.key, required this.text, this.textBn, required this.options, this.showWhen});
  final String key, text;
  final String? textBn;
  final List<WpOption> options;
  final Object? showWhen;
  String label(String lang) => lang == 'bn' && (textBn ?? '').isNotEmpty ? textBn! : text;
  factory WpQuestion.fromJson(Map<String, dynamic> j) => WpQuestion(
        key: j['key'] as String,
        text: j['text'] as String,
        textBn: j['textBn'] as String?,
        options: [for (final o in (j['options'] as List? ?? const [])) WpOption((o as Map)['value'] as Object, o['label'] as String, o['labelBn'] as String?)],
        showWhen: j['showWhen'],
      );
}

class WpQuestions {
  WpQuestions({required this.setId, required this.intro, required this.questions, this.sleepDetail, required this.safety});
  final String setId;
  final Map<String, String> intro;
  final List<WpQuestion> questions;
  final WpQuestion? sleepDetail;
  final WpQuestion safety;
  factory WpQuestions.fromJson(Map<String, dynamic> j) => WpQuestions(
        setId: j['setId'] as String,
        intro: (j['intro'] as Map).map((k, v) => MapEntry(k as String, v as String)),
        questions: [for (final q in j['questions'] as List) WpQuestion.fromJson(q as Map<String, dynamic>)],
        sleepDetail: j['sleepDetail'] == null ? null : WpQuestion.fromJson(j['sleepDetail'] as Map<String, dynamic>),
        safety: WpQuestion.fromJson(j['safety'] as Map<String, dynamic>),
      );
}

Map<String, int> _scores(Object? o) => {for (final e in ((o as Map?) ?? const {}).entries) e.key as String: (e.value as num).toInt()};

/// One scored week (from a submission or the history).
class WpRecord {
  WpRecord({required this.id, required this.submittedAt, required this.total, required this.band, required this.scores, this.trend, required this.flags, this.sleepChip, this.nextStep});
  final String id;
  final DateTime submittedAt;
  final int total;
  final String band;
  final Map<String, int> scores;
  final String? trend;
  final List<String> flags;
  final String? sleepChip;
  final String? nextStep;
  factory WpRecord.fromJson(Map<String, dynamic> j) => WpRecord(
        id: j['id'] as String,
        submittedAt: DateTime.parse(j['submittedAt'] as String),
        total: (j['total'] as num).round(),
        band: j['band'] as String,
        scores: _scores(j['scores']),
        trend: j['trend'] as String?,
        flags: [for (final f in (j['flags'] as List? ?? const [])) f as String],
        sleepChip: j['sleepChip'] as String?,
        nextStep: j['nextStep'] as String?,
      );
}

class WpResult {
  WpResult({required this.record, this.previous, required this.nextStep, required this.phq9Early, this.supportEventId, this.supportLevel});
  final WpRecord record;
  final Map<String, int>? previous;
  final String nextStep;
  final bool phq9Early;
  final String? supportEventId, supportLevel;
  factory WpResult.fromJson(Map<String, dynamic> j) {
    final ev = j['supportEvent'] as Map<String, dynamic>?;
    final rec = Map<String, dynamic>.from(j['record'] as Map)..['nextStep'] = j['nextStep'];
    return WpResult(
      record: WpRecord.fromJson(rec),
      previous: j['previous'] == null ? null : _scores((j['previous'] as Map)['scores']),
      nextStep: j['nextStep'] as String,
      phq9Early: j['phq9Early'] == true,
      supportEventId: ev?['id'] as String?,
      supportLevel: ev?['level'] as String?,
    );
  }
}

class WpWeek {
  WpWeek(this.weekStart, this.record);
  final DateTime weekStart;
  final WpRecord? record;
}

/// The answers to send. Scores are never computed here — the server scores them.
class WpSubmission {
  WpSubmission({required this.setId, required this.answers, this.sleepDetail, this.safety, required this.answeredAt});
  final String setId;
  final Map<String, int> answers;
  final String? sleepDetail, safety;
  final DateTime answeredAt;
  Map<String, dynamic> toJson() => {
        'setId': setId, 'answers': answers, 'source': 'mobile', 'answeredAt': answeredAt.toUtc().toIso8601String(),
        if (sleepDetail != null) 'sleepDetail': sleepDetail,
        if (safety != null) 'safety': safety,
      };
  static WpSubmission fromJson(Map<String, dynamic> j) => WpSubmission(
        setId: j['setId'] as String,
        answers: _scores(j['answers']),
        sleepDetail: j['sleepDetail'] as String?,
        safety: j['safety'] as String?,
        answeredAt: DateTime.parse(j['answeredAt'] as String),
      );
}

/// Thrown when the phone couldn't reach the server: the answers were saved to send later.
class WpSavedOffline implements Exception {}

class WpRepo {
  WpRepo(this._api, this._prefs, {this.userId}) {
    // Answers kept by an earlier version didn't say whose they were: they go to the first account seen.
    final old = userId == null ? null : _prefs.getString(pendingKey);
    if (old != null) {
      if (!hasPending) _prefs.setString(_key, old);
      _prefs.remove(pendingKey);
    }
  }
  final Api _api;
  final SharedPreferences _prefs;

  /// Whose answers these are: another account on this phone never sees or sends them.
  final String? userId;
  static const pendingKey = 'wp.pending';
  String get _key => userId == null ? pendingKey : '$pendingKey.$userId';

  Future<dynamic> _call(String method, String path, {Map<String, String> query = const {}, Object? body}) async {
    final res = await _api.client.invokeAPI(path, method, [for (final e in query.entries) QueryParam(e.key, e.value)], body, {}, {}, body == null ? null : 'application/json');
    if (res.statusCode >= 400) throw ApiException(res.statusCode, res.body);
    if (res.statusCode == 204 || res.body.isEmpty) return null;
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  Future<WpStatus> status() async => WpStatus.fromJson(await _call('GET', '/weekly-progress/status') as Map<String, dynamic>);
  Future<WpQuestions> questions() async => WpQuestions.fromJson(await _call('GET', '/weekly-progress/questions') as Map<String, dynamic>);

  Future<List<WpWeek>> history({int weeks = 12}) async {
    final j = await _call('GET', '/weekly-progress/history', query: {'weeks': '$weeks'}) as Map<String, dynamic>;
    return [
      for (final w in j['weeks'] as List)
        WpWeek(DateTime.parse((w as Map)['weekStart'] as String), w['record'] == null ? null : WpRecord.fromJson(w['record'] as Map<String, dynamic>)),
    ];
  }

  Future<WpReminder> reminder() async => WpReminder.fromJson(await _call('GET', '/me/reminders/weekly') as Map<String, dynamic>);
  Future<WpReminder> saveReminder({int? day, String? time, bool? pushEnabled, bool introSeen = false}) async =>
      WpReminder.fromJson(await _call('PUT', '/me/reminders/weekly', body: {
        if (day != null) 'day': day,
        if (time != null) 'time': time,
        if (pushEnabled != null) 'pushEnabled': pushEnabled,
        if (introSeen) 'introSeen': true,
      }) as Map<String, dynamic>);

  /// Send the answers. No connection → keep them on the phone and throw [WpSavedOffline].
  Future<WpResult> submit(WpSubmission s) async {
    try {
      return WpResult.fromJson(await _call('POST', '/weekly-progress', body: s.toJson()) as Map<String, dynamic>);
    } catch (e) {
      if (!isOffline(e)) rethrow;
      await _prefs.setString(_key, jsonEncode(s.toJson()));
      throw WpSavedOffline();
    }
  }

  bool get hasPending => _prefs.getString(_key) != null;

  /// Send answers saved while offline. Returns the result (so support can open if needed), or null.
  Future<WpResult?> flushPending() => _flushing ??= _flush().whenComplete(() => _flushing = null);
  Future<WpResult?>? _flushing;

  Future<WpResult?> _flush() async {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    final s = WpSubmission.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    try {
      final r = WpResult.fromJson(await _call('POST', '/weekly-progress', body: s.toJson()) as Map<String, dynamic>);
      await _prefs.remove(_key);
      return r;
    } catch (e) {
      if (isOffline(e)) return null; // still offline: try again later
      // Already done this week (e.g. answered on the web) or the questions changed: drop the stale copy.
      if (e is ApiException && (e.code == 409 || e.code == 422 || e.code == 400)) await _prefs.remove(_key);
      return null;
    }
  }
}

final wpRepoProvider = Provider<WpRepo>(
  (ref) => WpRepo(ref.watch(apiProvider), ref.watch(prefsProvider), userId: ref.watch(sessionProvider.select((s) => s.valueOrNull?.id))),
);

/// Sends answers saved without a connection while the app is open: at once, every 15 seconds while some are
/// waiting, and when the app comes back. (Before, they only went when the Weekly Progress page was opened.)
final wpPendingSyncProvider = Provider.autoDispose<void>((ref) {
  final repo = ref.watch(wpRepoProvider);
  if (repo.userId == null) return;
  Future<void> run() async {
    if (!repo.hasPending) return;
    final r = await repo.flushPending();
    if (r == null) return;
    ref.read(dataVersionProvider.notifier).state++;
    if (r.supportLevel == 'emergency' && r.supportEventId != null) onNotificationRoute?.call('/support?event=${r.supportEventId}');
  }

  unawaited(run());
  final timer = Timer.periodic(const Duration(seconds: 15), (_) => unawaited(run()));
  final life = AppLifecycleListener(onResume: () => unawaited(run()));
  ref.onDispose(() {
    timer.cancel();
    life.dispose();
  });
});
final wpStatusProvider = FutureProvider.autoDispose<WpStatus>((ref) {
  ref.watch(dataVersionProvider);
  return ref.read(wpRepoProvider).status();
});
final wpQuestionsProvider = FutureProvider.autoDispose<WpQuestions>((ref) => ref.read(wpRepoProvider).questions());
final wpHistoryProvider = FutureProvider.autoDispose<List<WpWeek>>((ref) {
  ref.watch(dataVersionProvider);
  return ref.read(wpRepoProvider).history();
});
