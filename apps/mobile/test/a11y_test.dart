// Accessibility (spec §11: large touch targets, calm colours, dark mode, screen-reader labels).
// Every main screen is rendered with the app's real light and dark themes and checked against
// Flutter's guidelines: Android 48×48 dp and iOS 44×44 pt tap targets, every tappable thing has a
// screen-reader label, and text contrast meets WCAG AA.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/features/weekly_progress/wp_flow.dart';
import 'package:mindpulse/features/weekly_progress/wp_progress.dart';

import 'weekly_progress_test.dart' as wp;
import 'package:mindpulse/features/journal/journal_screen.dart';
import 'package:mindpulse/features/medicine/medicine_screen.dart';
import 'package:mindpulse/features/progress/monthly_screen.dart';
import 'package:mindpulse/features/progress/progress_screen.dart';
import 'package:mindpulse/features/safebox/safebox_screen.dart';
import 'package:mindpulse/features/safebox/safebox_store.dart';
import 'package:mindpulse/features/settings/settings_screen.dart';

import 'phase4_test.dart' as h;

const _likert = [
  {'value': 0, 'label': 'Not at all'}, {'value': 1, 'label': 'Several days'}, {'value': 2, 'label': 'More than half the days'}, {'value': 3, 'label': 'Nearly every day'},
];

Map<String, dynamic> _q(String id, String key, String type, int order, {Object? options, bool safety = false}) =>
    {'id': id, 'key': key, 'order': order, 'text': 'How was $key today?', 'textBn': null, 'answerType': type, 'options': options, 'isSafetyItem': safety};

Map<String, dynamic> _set(String type, List<Map<String, dynamic>> qs) => {'id': 'set-$type', 'type': type, 'version': 1, 'questions': qs};

/// A fake API with realistic data for every main screen (shared with small_screen_test.dart).
h.FakeApi fakeApi() {
  final f = h.FakeApi();
  // Weekly Progress: due, with a hard recent week (patterns, next steps) and gaps in the chart.
  f.routes['GET /weekly-progress/status'] = (_) => wp.statusJson();
  f.routes['GET /weekly-progress/questions'] = (_) => wp.questionsJson();
  f.routes['GET /me/reminders/weekly'] = (_) => wp.statusJson()['reminder'];
  f.routes['GET /weekly-progress/history'] = (_) => {
        'scoringKey': 'wp-v1', 'bands': {},
        'weeks': [
          for (var i = 0; i < 12; i++)
            {
              'weekStart': '2026-09-${(14 + i).toString().padLeft(2, '0')}T00:00:00.000Z', 'weekEnd': '2026-09-21T00:00:00.000Z',
              'record': i % 4 == 1 ? null : wp.record(total: 3 + i % 9, band: i % 9 >= 7 ? 'high' : i % 9 >= 2 ? 'moderate' : 'low',
                  trend: i == 11 ? 'worsening' : null, flags: i == 11 ? ['sleep_change_pattern', 'persistent_low_mood'] : const [],
                  nextStep: i == 11 ? 'professional' : 'encourage', sleepChip: i == 11 ? 'too_little' : null, at: '2026-12-${(i + 1).toString().padLeft(2, '0')}T10:00:00.000Z'),
            },
        ],
      };
  f.routes['GET /journal'] = (_) => [
        {'id': 'j1', 'type': 'text', 'text': 'A calm walk after class.', 'transcript': null, 'mood': 'calm', 'crisisFlag': false, 'hasAudio': false, 'createdAt': '2026-12-08T10:00:00.000Z'},
      ];
  f.routes['GET /safebox/meta'] = (_) => [];
  f.routes['GET /safebox/items'] = (_) => {'items': [], 'serverTime': '2026-12-18T10:00:00.000Z'};
  f.routes['GET /assessments/due'] = (_) => {
        'due': true, 'nextDueAt': '2026-12-09T00:00:00.000Z', 'lastAt': null,
        'phq9': _set('monthly_phq9', [for (var i = 1; i <= 9; i++) _q('p$i', 'phq9_$i', 'likert_0_3', i, options: _likert, safety: i == 9)]),
        'gad7': _set('monthly_gad7', [for (var i = 1; i <= 7; i++) _q('g$i', 'gad7_$i', 'likert_0_3', i, options: _likert)]),
      };
  f.routes['GET /reports/summary'] = (r) => {
        'period': r.url.queryParameters['period'] ?? 'week', 'from': '2026-12-01', 'to': '2026-12-08', 'name': 'Ayesha',
        'weeklyProgress': {
          'latest': {'submittedAt': '2026-12-07T14:00:00.000Z', 'band': 'low', 'trend': 'improving'},
          'weeksAnswered': 3,
          'weeks': [for (var i = 1; i <= 3; i++) {'date': '2026-11-2$i', 'total': 3, 'band': 'low'}],
        },
        'earlier': {'daily': 40, 'weekly': 6, 'from': '2026-09-01', 'to': '2026-12-12', 'mood': 'good', 'sleepHours': 7.5},
        'dayLabels': {'goodStretch': 4, 'steady': 2, 'tougher': 1},
        'journal': {'entries': 3, 'calm': 2, 'okay': 1, 'low': 0},
        'games': {'sessions': 6, 'completed': 5, 'favourite': 'Echoes of Joy'},
        'medicine': {'daysWithDoses': 5, 'daysAllTaken': 4},
        'monthlyCheck': {'lastVerdict': 'improving', 'lastAt': '2026-11-20T00:00:00.000Z', 'nextDueAt': '2026-12-20T00:00:00.000Z'},
      };
  Map<String, dynamic> dose(String id, String time, String status) =>
      {'id': id, 'prescriptionId': 'rx1', 'name': 'Sertraline', 'doseText': '50 mg', 'note': 'After breakfast', 'time': time, 'scheduledFor': '2026-12-09T02:00:00.000Z', 'status': status, 'respondedAt': null};
  f.routes['GET /medicine/today'] = (_) => {'date': '2026-12-09', 'doses': [dose('d1', '08:00', 'taken'), dose('d2', '20:00', 'pending')]};
  f.routes['GET /medicine/adherence'] = (_) => {
        'weekStart': '2026-12-07',
        'days': [for (var i = 0; i < 7; i++) {'date': '2026-12-${(7 + i).toString().padLeft(2, '0')}', 'status': i < 2 ? 'taken' : 'none', 'total': 2, 'taken': i < 2 ? 2 : 0}],
        'daysTaken': 2, 'daysWithDoses': 2, 'lastMissed': null,
      };
  f.routes['GET /medicine/prescriptions'] = (_) => [
        {'id': 'rx1', 'name': 'Sertraline', 'doseText': '50 mg', 'times': ['08:00', '20:00'], 'note': 'After breakfast', 'prescribedByNote': null, 'active': true, 'createdAt': '2026-12-01T00:00:00.000Z'},
      ];
  f.routes['GET /medicine/prescription-scans'] = (_) => [];
  f.routes['GET /me/medicine-settings'] = (_) => {
        'dailyTimes': {'wake': '07:30', 'breakfast': '08:00', 'lunch': '14:00', 'dinner': '21:00', 'bedtime': '23:00'},
        'mealOffsets': {'before': 30, 'after': 15},
        'keepPrescriptionPhotos': true, 'scanConsentAt': null, 'timesCheckedAt': null,
      };
  f.routes['GET /medicine/suggestions'] = (_) => [
        {'id': 'm1', 'name': 'Chamomile tea', 'category': 'herbal', 'description': 'A caffeine-free tea some people find calming.', 'disclaimer': 'Check with a pharmacist or doctor first.'},
      ];
  f.routes['GET /medicine/uploads'] = (_) => [];
  return f;
}

final _screens = <String, Widget Function()>{
  'Weekly Progress': () => const WeeklyProgressScreen(),
  'Weekly Progress questions': () => const WpFlowScreen(),
  'Journal': () => const JournalScreen(),
  'Safe Box': () => const SafeBoxScreen(),
  'Monthly check': () => const MonthlyScreen(),
  'Progress': () => const ProgressScreen(),
  'Medicines': () => const MedicineScreen(),
  'Settings': () => const SettingsScreen(),
};

void main() {
  setUpAll(() {
    final tables = <String, Map<String, dynamic>>{};
    for (final l in ['en', 'bn']) {
      tables[l] = jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>;
    }
    h.i18n = I18n.fromTables(tables);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final entry in _screens.entries) {
      testWidgets('${entry.key} meets the accessibility guidelines (${mode.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        await h.pumpScreen(tester, fakeApi(), entry.value(), store: MemorySafeboxStore(), themeMode: mode);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  }
}
