// Schedules on the phone: the same timing rules as the server (apps/api/src/lib/rxReminders.ts) and the web
// (apps/web/src/pages/patient/rx/schedule.ts), used to show the patient a preview in plain words before they
// save. The server makes the real reminders. Timing only: doses are text as written and are never computed here.
//
// Phases are kept as plain Dart objects (not the generated RxPhase) so a request carries exactly the parts of the
// day that are set: the generated client would send the unset ones as null.

import 'package:mindpulse_api/api.dart';

const rxSlots = ['morning', 'noon', 'evening', 'night', 'bedtime'];
const rxMeals = ['none', 'before', 'after', 'with', 'empty'];
const rxForms = ['tablet', 'capsule', 'syrup', 'drops', 'injection', 'cream', 'other'];
const rxRepeats = ['daily', 'alternate', 'weekly'];
const rxUnits = ['day', 'week', 'month'];

class DailyTimes {
  const DailyTimes({required this.wake, required this.breakfast, required this.lunch, required this.dinner, required this.bedtime});
  final String wake, breakfast, lunch, dinner, bedtime;

  static const defaults = DailyTimes(wake: '07:30', breakfast: '08:00', lunch: '14:00', dinner: '21:00', bedtime: '23:00');
  static const keys = ['wake', 'breakfast', 'lunch', 'dinner', 'bedtime'];

  factory DailyTimes.fromApi(MedicineDailyTimes d) => DailyTimes(wake: d.wake, breakfast: d.breakfast, lunch: d.lunch, dinner: d.dinner, bedtime: d.bedtime);
  String operator [](String k) => switch (k) { 'wake' => wake, 'breakfast' => breakfast, 'lunch' => lunch, 'dinner' => dinner, _ => bedtime };
  DailyTimes copyWithKey(String k, String v) => DailyTimes(
        wake: k == 'wake' ? v : wake,
        breakfast: k == 'breakfast' ? v : breakfast,
        lunch: k == 'lunch' ? v : lunch,
        dinner: k == 'dinner' ? v : dinner,
        bedtime: k == 'bedtime' ? v : bedtime,
      );
  Map<String, String> toJson() => {for (final k in keys) k: this[k]};
}

class MealOffsets {
  const MealOffsets({required this.before, required this.after});
  final int before, after;
  static const defaults = MealOffsets(before: 30, after: 15);
  factory MealOffsets.fromApi(MedicineMealOffsets m) => MealOffsets(before: m.before, after: m.after);
  Map<String, int> toJson() => {'before': before, 'after': after};
}

class RxLength {
  const RxLength(this.n, this.unit);
  final int n;
  final String unit; // day | week | month
  Map<String, Object> toJson() => {'n': n, 'unit': unit};
  @override
  bool operator ==(Object other) => other is RxLength && other.n == n && other.unit == unit;
  @override
  int get hashCode => Object.hash(n, unit);
}

const _keep = Object();

/// One part of a schedule ("then …" makes a taper). Slots map a part of the day to its dose as written ('' = the
/// medicine's dose); slotTimes override a part's time; times (clock times) are used instead of slots when set.
class Phase {
  const Phase({
    this.slots = const {},
    this.slotTimes = const {},
    this.times = const [],
    this.meal = 'none',
    this.repeat = 'daily',
    this.weekday,
    this.duration,
    this.asNeeded = false,
  });
  final Map<String, String> slots;
  final Map<String, String> slotTimes;
  final List<String> times;
  final String meal;
  final String repeat;
  final int? weekday; // 0 = Sunday … 6 = Saturday; weekly only
  final RxLength? duration; // null = continue (last part only)
  final bool asNeeded;

  Phase copyWith({
    Map<String, String>? slots,
    Map<String, String>? slotTimes,
    List<String>? times,
    String? meal,
    String? repeat,
    Object? weekday = _keep,
    Object? duration = _keep,
    bool? asNeeded,
  }) =>
      Phase(
        slots: slots ?? this.slots,
        slotTimes: slotTimes ?? this.slotTimes,
        times: times ?? this.times,
        meal: meal ?? this.meal,
        repeat: repeat ?? this.repeat,
        weekday: identical(weekday, _keep) ? this.weekday : weekday as int?,
        duration: identical(duration, _keep) ? this.duration : duration as RxLength?,
        asNeeded: asNeeded ?? this.asNeeded,
      );

  /// From the API (a scan's draft or a saved medicine). A part of the day is set when it is present.
  factory Phase.fromApi(RxPhase p) {
    Map<String, String> parts(Map<String, dynamic> j) => {for (final s in rxSlots) if (j[s] is String) s: j[s] as String};
    return Phase(
      slots: p.slots == null ? const {} : parts(p.slots!.toJson()),
      slotTimes: p.slotTimes == null ? const {} : parts(p.slotTimes!.toJson()),
      times: [...p.times],
      meal: p.meal?.toJson() ?? 'none',
      repeat: p.repeat?.toJson() ?? 'daily',
      weekday: p.weekday,
      duration: p.duration == null ? null : RxLength(p.duration!.n, p.duration!.unit.toJson()),
      asNeeded: p.asNeeded ?? false,
    );
  }

  Map<String, Object?> toJson() => {
        'slots': slots,
        'slotTimes': slotTimes,
        'times': times,
        'meal': meal,
        'repeat': repeat,
        'weekday': weekday,
        'duration': duration?.toJson(),
        'asNeeded': asNeeded,
      };
}

int _mins(String t) => int.parse(t.substring(0, 2)) * 60 + int.parse(t.substring(3, 5));
String _hhmm(num m) {
  final c = m.round().clamp(0, 23 * 60 + 59);
  return '${(c ~/ 60).toString().padLeft(2, '0')}:${(c % 60).toString().padLeft(2, '0')}';
}

/// The clock time of a part of the day from the patient's daily times (same rule as the server).
String slotTime(String slot, String meal, DailyTimes daily, MealOffsets offsets) {
  if (slot == 'bedtime') return daily.bedtime;
  if (slot == 'evening') return _hhmm(((_mins(daily.lunch) + _mins(daily.dinner)) / 2 / 5).round() * 5);
  final at = _mins(slot == 'morning' ? daily.breakfast : slot == 'noon' ? daily.lunch : daily.dinner);
  if (meal == 'before') return _hhmm(at - offsets.before);
  if (meal == 'after') return _hhmm(at + offsets.after);
  if (meal == 'empty') return slot == 'morning' ? daily.wake : _hhmm(at - offsets.before);
  return _hhmm(at);
}

/// The clock times of one phase on a day it applies (sorted, unique).
List<String> phaseTimes(Phase p, DailyTimes daily, MealOffsets offsets) {
  if (p.asNeeded) return const [];
  if (p.times.isNotEmpty) return (p.times.toSet().toList()..sort());
  final out = {for (final s in rxSlots) if (p.slots.containsKey(s)) p.slotTimes[s] ?? slotTime(s, p.meal, daily, offsets)};
  return out.toList()..sort();
}

DateTime _d(String ymd) => DateTime.utc(int.parse(ymd.substring(0, 4)), int.parse(ymd.substring(5, 7)), int.parse(ymd.substring(8, 10)));
String ymdOf(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String addDays(String ymd, int n) => ymdOf(_d(ymd).add(Duration(days: n)));
int daysBetween(String a, String b) => _d(b).difference(_d(a)).inHours ~/ 24;
int weekdayOf(String ymd) => _d(ymd).weekday % 7; // 0 = Sunday

/// The local date today (YYYY-MM-DD) on the phone.
String todayYmd([DateTime? now]) => ymdOf(now ?? DateTime.now());

/// The last day of a phase that starts on `start` (calendar arithmetic, months clamped; same as the server).
String phaseEnd(String start, RxLength d) {
  if (d.unit == 'day') return addDays(start, d.n - 1);
  if (d.unit == 'week') return addDays(start, d.n * 7 - 1);
  final s = _d(start);
  final m = s.month + d.n;
  final last = DateTime.utc(s.year, m + 1, 0).day;
  return addDays(ymdOf(DateTime.utc(s.year, m, s.day > last ? last : s.day)), -1);
}

class PhaseRange {
  const PhaseRange(this.phase, this.start, this.end);
  final Phase phase;
  final String start;
  final String? end; // null = continues
}

List<PhaseRange> phaseRanges(List<Phase> phases, String start) {
  final out = <PhaseRange>[];
  var from = start;
  for (final p in phases) {
    final end = p.duration == null ? null : phaseEnd(from, p.duration!);
    out.add(PhaseRange(p, from, end));
    if (end == null) break;
    from = addDays(end, 1);
  }
  return out;
}

/// How many reminders a schedule sets, or null when it continues.
int? reminderCount(List<Phase> phases, String start, DailyTimes daily, MealOffsets offsets) {
  final ranges = phaseRanges(phases, start);
  if (ranges.any((r) => r.end == null)) return null;
  var n = 0;
  for (final r in ranges) {
    final per = phaseTimes(r.phase, daily, offsets).length;
    final days = daysBetween(r.start, r.end!) + 1;
    if (r.phase.repeat == 'daily') {
      n += per * days;
    } else if (r.phase.repeat == 'alternate') {
      n += per * ((days + 1) ~/ 2);
    } else {
      for (var i = 0; i < days; i++) {
        if (weekdayOf(addDays(r.start, i)) == r.phase.weekday) n += per;
      }
    }
  }
  return n;
}

/// The last day of the whole schedule, or null when it continues.
String? endOf(List<Phase> phases, String start) {
  final r = phaseRanges(phases, start);
  return r.length == phases.length && r.isNotEmpty ? r.last.end : null;
}

/// Does every scheduled time have a dose (on the part of the day or on the medicine)? Copied, never filled in.
bool doseMissing(String doseText, List<Phase> phases) =>
    doseText.trim().isEmpty && phases.any((p) => p.asNeeded || (p.times.isEmpty && p.slots.values.any((d) => d.trim().isEmpty)));

/// Is a phase complete enough to save?
bool phaseReady(Phase p) {
  if (p.asNeeded) return true;
  if (p.times.isEmpty && p.slots.isEmpty) return false;
  return p.repeat != 'weekly' || p.weekday != null;
}

bool phasesReady(List<Phase>? ps) =>
    ps != null && ps.isNotEmpty && ps.every(phaseReady) && ps.sublist(0, ps.length - 1).every((p) => p.duration != null);

// ───────────── words ─────────────

String bnDigits(String s) => s.replaceAllMapped(RegExp('[0-9]'), (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m[0]!)]);
String _num(String s, String lang) => lang == 'bn' ? bnDigits(s) : s;

/// 12-hour clock with AM/PM, in the patient's language ("8:05 AM", "৮:০৫ AM", as the web shows it).
String clock12(String t, String lang) {
  final h = int.parse(t.substring(0, 2)), m = t.substring(3, 5);
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '${_num('$h12:$m', lang)} ${h < 12 ? 'AM' : 'PM'}';
}

const _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _monthsBn = ['জানু', 'ফেব্রু', 'মার্চ', 'এপ্রি', 'মে', 'জুন', 'জুলা', 'আগ', 'সেপ্টে', 'অক্টো', 'নভে', 'ডিসে'];
const _daysEn = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const _daysBn = ['রবি', 'সোম', 'মঙ্গল', 'বুধ', 'বৃহস্পতি', 'শুক্র', 'শনি'];
const _daysLongEn = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
const _daysLongBn = ['রবিবার', 'সোমবার', 'মঙ্গলবার', 'বুধবার', 'বৃহস্পতিবার', 'শুক্রবার', 'শনিবার'];

/// "Sun, Dec 20" / "রবি ২০ ডিসে" (as the web shows it); without the weekday: "Dec 20" / "২০ ডিসে".
String dayLabel(String ymd, String lang, {bool withWeekday = true}) {
  final d = _d(ymd), wd = d.weekday % 7;
  if (lang == 'bn') return [if (withWeekday) _daysBn[wd], bnDigits('${d.day}'), _monthsBn[d.month - 1]].join(' ');
  return '${withWeekday ? '${_daysEn[wd]}, ' : ''}${_monthsEn[d.month - 1]} ${d.day}';
}

String weekdayName(int day, String lang) => (lang == 'bn' ? _daysLongBn : _daysLongEn)[day % 7];

/// "a and b", "a, b, and c" / "a ও b", "a, b ও c".
String listWords(List<String> xs, String lang) {
  if (xs.length <= 1) return xs.join();
  final and = lang == 'bn' ? ' ও ' : (xs.length > 2 ? ', and ' : ' and ');
  return '${xs.sublist(0, xs.length - 1).join(', ')}$and${xs.last}';
}

/// The day an unchecked scan's photo is deleted, when that is 3 days away or less (null otherwise).
DateTime? photoExpiresSoon(DateTime? at, [DateTime? now]) =>
    at != null && at.difference(now ?? DateTime.now()) <= const Duration(days: 3) ? at : null;

// ───────────── one medicine being checked or typed in ─────────────

class EditableMed {
  const EditableMed({this.name = '', this.form, this.strengthText = '', this.doseText = '', this.instructionsText = '', this.phases});
  final String name;
  final String? form;
  final String strengthText;
  final String doseText;
  final String instructionsText;

  /// Null: the schedule couldn't be read; the patient sets it.
  final List<Phase>? phases;

  static EditableMed empty([String name = '']) => EditableMed(name: name, phases: const [Phase(slots: {'morning': ''})]);

  factory EditableMed.fromRx(Prescription r) => EditableMed(
        name: r.name,
        form: r.form?.toJson(),
        strengthText: r.strengthText ?? '',
        doseText: r.doseText,
        instructionsText: r.instructionsText ?? '',
        phases: r.phases.isNotEmpty
            ? r.phases.map(Phase.fromApi).toList()
            : r.times.isNotEmpty
                ? [Phase(times: [...r.times])] // an older medicine: its clock times, every day, no end
                : null,
      );

  factory EditableMed.fromDraft(RxDraftMedicine d) => EditableMed(
        name: d.name,
        form: d.form?.toJson(),
        strengthText: d.strengthText,
        doseText: d.doseText,
        instructionsText: d.instructionsText,
        phases: d.phases?.map(Phase.fromApi).toList(),
      );

  EditableMed copyWith({String? name, Object? form = _keep, String? strengthText, String? doseText, String? instructionsText, Object? phases = _keep}) => EditableMed(
        name: name ?? this.name,
        form: identical(form, _keep) ? this.form : form as String?,
        strengthText: strengthText ?? this.strengthText,
        doseText: doseText ?? this.doseText,
        instructionsText: instructionsText ?? this.instructionsText,
        phases: identical(phases, _keep) ? this.phases : phases as List<Phase>?,
      );

  bool get ready => name.trim().isNotEmpty && phasesReady(phases) && !doseMissing(doseText, phases ?? const []);
}
