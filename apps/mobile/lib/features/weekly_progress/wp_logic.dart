import 'dart:math';

import 'package:clock/clock.dart';
import 'package:timezone/timezone.dart' as tz;

/// The five scored items, in order (same keys as the API's wp-v1 set).
const wpItems = ['wp_overall', 'wp_sleep', 'wp_interest', 'wp_energy', 'wp_mood'];

/// Does a follow-up question apply? `rule` is the server's `showWhen`:
/// `{item, min}`, `{item, equals}`, `{totalMin}`, or `{anyOf: [...]}` of those.
bool ruleApplies(Object? rule, Map<String, int> answers) {
  if (rule is! Map) return false;
  if (rule['anyOf'] is List) return (rule['anyOf'] as List).any((r) => ruleApplies(r, answers));
  if (rule['totalMin'] is num) return answers.values.fold<int>(0, (s, v) => s + v) >= (rule['totalMin'] as num);
  final v = answers[rule['item']];
  if (v == null) return false;
  if (rule['min'] is num) return v >= (rule['min'] as num);
  if (rule['equals'] is num) return v == (rule['equals'] as num);
  return false;
}

/// The hardest area this week, and the one that improved most vs last week (same rule as the API).
({String? hardest, String? improved}) areasOf(Map<String, int> scores, Map<String, int>? prev) {
  String? hardest;
  for (final k in wpItems) {
    if ((scores[k] ?? 0) > 0 && (hardest == null || scores[k]! > scores[hardest]!)) hardest = k;
  }
  if (prev == null) return (hardest: hardest, improved: null);
  String? improved;
  for (final k in wpItems) {
    final d = (prev[k] ?? 0) - (scores[k] ?? 0);
    if (d > 0 && (improved == null || d > (prev[improved] ?? 0) - (scores[improved] ?? 0))) improved = k;
  }
  return (hardest: hardest, improved: improved);
}

/// A stored week has a trend only when it was compared; otherwise it was a first week or a return.
String trendLabel(String? storedTrend, {required bool hadEarlierWeek}) => storedTrend ?? (hadEarlierWeek ? 'welcome_back' : 'first_week');

/// 0 = Sunday … 6 = Saturday (API) → Dart's DateTime.weekday (Monday = 1 … Sunday = 7).
int dartWeekday(int day) => day == 0 ? DateTime.sunday : day;

/// The person's chosen weekly moment (day, "HH:mm", their time zone) at or after `from`.
tz.TZDateTime reminderAt(DateTime from, tz.Location loc, int day, String time) {
  final hm = time.split(':').map(int.parse).toList();
  final start = tz.TZDateTime.from(from, loc);
  for (var i = 0; i <= 7; i++) {
    final d = tz.TZDateTime(loc, start.year, start.month, start.day + i, hm[0], hm[1]);
    if (d.weekday == dartWeekday(day) && !d.isBefore(start)) return d;
  }
  return tz.TZDateTime(loc, start.year, start.month, start.day + 7, hm[0], hm[1]);
}

/// The one gentle nudge: 24 h after the reminder, moved out of quiet hours (22:00–08:00) to 08:00.
tz.TZDateTime nudgeAt(tz.TZDateTime reminder) {
  final n = reminder.add(const Duration(hours: 24));
  if (n.hour >= 22) return tz.TZDateTime(n.location, n.year, n.month, n.day + 1, 8);
  if (n.hour < 8) return tz.TZDateTime(n.location, n.year, n.month, n.day, 8);
  return n;
}

/// What to schedule on the phone for this cycle: the reminder (if still ahead) and the nudge (if still ahead).
({tz.TZDateTime? reminder, tz.TZDateTime? nudge}) phoneSchedule({
  required DateTime dueSince,
  required DateTime now,
  required tz.Location loc,
  required int day,
  required String time,
}) {
  final r = reminderAt(dueSince, loc, day, time);
  final n = nudgeAt(r);
  return (reminder: r.isAfter(now) ? r : null, nudge: n.isAfter(now) ? n : null);
}

/// Taps closer together than [window] are one burst (a double or triple tap). On one-question-per-screen
/// flows the next question appears under the finger, so a stray second tap would answer something the
/// person never read — even the safety question. A burst belongs to the question it started on; taps in
/// it that land on a later question are ignored. A deliberate tap after a short pause always counts.
class TapBurst {
  TapBurst({this.window = const Duration(milliseconds: 350)});
  final Duration window;
  DateTime? _at;
  Object? _key;

  /// Call first in a tap handler; stop if it returns false.
  bool accept(Object key) {
    final now = clock.now();
    final inBurst = _at != null && now.difference(_at!) < window;
    final ok = !inBurst || _key == key;
    _at = now;
    if (!inBurst) _key = key;
    return ok;
  }
}

/// How many Thank You messages each set has (strings: weeklyProgress.thankYou.messages.<set>.<n>).
const thankYouCounts = {'low': 3, 'moderate': 2, 'high': 2};

/// Which Thank You message to show after a Weekly Progress.
class ThankYouPick {
  const ThankYouPick(this.set, this.index, {required this.improving, required this.supportLine});
  final String set;
  final int index;
  /// "You're doing a little better than last week…" (an Improving trend, never with a "Yes" safety answer).
  final bool improving;
  /// "If you'd like to talk to someone…" with the quiet "Get support" link ("Yes" / "I'd rather not say").
  final bool supportLine;
  String get key => '$set.$index';
}

/// The message set follows the band; "Yes" / "I'd rather not say" always use the hard-time set. Saved
/// offline (no band yet — the server scores) uses the middle set. One message at random, never the same as
/// last time ([lastKey]).
ThankYouPick pickThankYou({String? band, String? trend, String? safety, String? lastKey, Random? random}) {
  final sensitive = safety == 'yes' || safety == 'declined';
  final set = sensitive ? 'high' : (thankYouCounts.containsKey(band) ? band! : 'moderate');
  final n = thankYouCounts[set]!;
  final choices = [for (var i = 0; i < n; i++) if (n == 1 || '$set.$i' != lastKey) i];
  final index = choices[(random ?? Random()).nextInt(choices.length)];
  return ThankYouPick(set, index, improving: trend == 'improving' && safety != 'yes', supportLine: sensitive);
}
