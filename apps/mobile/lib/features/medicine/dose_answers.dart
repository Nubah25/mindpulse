import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindpulse_api/api.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/i18n.dart' show prefsProvider;
import '../../core/realtime.dart' show dataVersionProvider;
import '../../core/session.dart';
import 'dose_notifications.dart';

/// Taken / Skipped tapped in a reminder. The answer is kept on the phone first (per account) and removed once the
/// server has it, so a tap without a connection isn't lost. An answer only ever counts for its own day.
class DoseAnswers {
  DoseAnswers(this._api, this._prefs, {required this.userId, required this.timezone, DateTime Function()? now}) : _now = now ?? DateTime.now;
  final Api _api;
  final SharedPreferences _prefs;
  final String userId, timezone;
  final DateTime Function() _now;

  String get _key => 'medicine.answers.$userId';

  List<Map<String, dynamic>> get waiting => (jsonDecode(_prefs.getString(_key) ?? '[]') as List).cast<Map<String, dynamic>>();

  Future<void> _set(List<Map<String, dynamic>> list) => list.isEmpty ? _prefs.remove(_key) : _prefs.setString(_key, jsonEncode(list));

  /// Keeps the tap; the last one for a dose wins.
  Future<void> add(String prescriptionId, String time, String status) async {
    final now = _now();
    await _set([
      ...waiting.where((a) => a['rx'] != prescriptionId || a['time'] != time),
      {'rx': prescriptionId, 'time': time, 'status': status, 'at': now.toUtc().toIso8601String()},
    ]);
  }

  Future<int>? _sending;

  /// Sends what is waiting. Returns how many answers the server took. Asked again while it is busy, it doesn't
  /// send anything twice.
  Future<int> send() => _sending ??= _send().whenComplete(() => _sending = null);

  Future<int> _send() async {
    if (waiting.isEmpty) return 0;
    var sent = 0;
    try {
      final today = await _api.medicine.getTodayDoses();
      final day = dayIn(timezone, _now());
      for (final a in waiting) {
        final at = DateTime.parse(a['at'] as String);
        final dose = today?.doses.where((d) => d.prescriptionId == a['rx'] && d.time == a['time']).firstOrNull;
        // Yesterday's tap, a medicine that was removed, or an answer changed in the app since: nothing to send.
        final stale = dose == null || dayIn(timezone, at) != day || (dose.respondedAt?.isAfter(at) ?? false);
        if (!stale) {
          await _api.medicine.respondReminder(dose.id, RespondReminderRequest(status: RespondReminderRequestStatusEnum.fromJson(a['status'])!, source_: RespondReminderRequestSource_Enum.mobile));
          sent++;
        }
        await _set([for (final w in waiting) if (w['at'] != a['at'] || w['rx'] != a['rx'] || w['time'] != a['time']) w]);
      }
    } catch (e) {
      debugPrint('MindPulse: a dose answer is still waiting (${isOffline(e) ? 'offline' : e is ApiException ? e.code : e.runtimeType})');
    }
    return sent;
  }
}

/// The signed-in person's waiting answers (null when signed out).
final doseAnswersProvider = Provider<DoseAnswers?>((ref) {
  final me = ref.watch(sessionProvider).valueOrNull;
  if (me == null) return null;
  return DoseAnswers(ref.read(apiProvider), ref.read(prefsProvider), userId: me.id, timezone: me.profile?.timezone ?? 'Asia/Dhaka');
});

/// Sends the answers tapped without a connection while the app is open: every 15 seconds while some are waiting,
/// and when the app comes back. Doses on screen are then loaded again.
final doseAnswersLoopProvider = Provider.autoDispose<void>((ref) {
  final answers = ref.watch(doseAnswersProvider);
  if (answers == null) return;
  var open = true;
  Future<void> run() async {
    if (answers.waiting.isEmpty) return;
    if (await answers.send() > 0 && open) ref.read(dataVersionProvider.notifier).state++;
  }

  unawaited(run());
  final timer = Timer.periodic(const Duration(seconds: 15), (_) => unawaited(run()));
  final life = AppLifecycleListener(onResume: () => unawaited(run()));
  ref.onDispose(() {
    open = false;
    timer.cancel();
    life.dispose();
  });
});
