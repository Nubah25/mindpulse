import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/core/realtime.dart';
import 'package:mindpulse/features/progress/monthly_screen.dart';
import 'package:mindpulse/features/progress/progress_screen.dart';

import 'phase4_test.dart' as h;

const _likert = [
  {'value': 0, 'label': 'Not at all'}, {'value': 1, 'label': 'Several days'}, {'value': 2, 'label': 'More than half the days'}, {'value': 3, 'label': 'Nearly every day'},
];

Map<String, dynamic> _set(String type, int n) => {
      'id': 'set-$type',
      'type': type,
      'version': 1,
      'questions': [
        for (var i = 1; i <= n; i++)
          {'id': '$type-$i', 'key': '${type.replaceFirst('monthly_', '')}_$i', 'order': i, 'text': '$type question $i', 'textBn': null, 'answerType': 'likert_0_3', 'options': _likert, 'isSafetyItem': type == 'monthly_phq9' && i == 9},
      ],
    };

Map<String, dynamic> _due({bool due = true}) => {
      'due': due,
      'nextDueAt': '2027-01-07T00:00:00.000Z',
      'lastAt': null,
      'phq9': _set('monthly_phq9', 9),
      'gad7': _set('monthly_gad7', 7),
    };

Map<String, dynamic> _report(String period) => {
      'period': period,
      'from': '2026-12-01',
      'to': '2026-12-08',
      'name': 'Test',
      'weeklyProgress': {
        'latest': {'submittedAt': '2026-12-07T14:00:00.000Z', 'band': 'moderate', 'trend': period == 'week' ? 'improving' : 'stable'},
        'weeksAnswered': 9,
        'weeks': [for (var i = 1; i <= 9; i++) {'date': '2026-10-0$i', 'total': 4 + i % 4, 'band': 'moderate'}],
      },
      'earlier': {'daily': 40, 'weekly': 6, 'from': '2026-09-01', 'to': '2026-12-12', 'mood': 'good', 'sleepHours': 7.5},
      'dayLabels': {'goodStretch': 4, 'steady': 2, 'tougher': 1},
      'journal': {'entries': 3, 'calm': 2, 'okay': 1, 'low': 0},
      'games': {'sessions': 6, 'completed': 5, 'favourite': 'Echoes of Joy'},
      'medicine': null,
      'monthlyCheck': {'lastVerdict': 'improving', 'lastAt': '2026-11-20T00:00:00.000Z', 'nextDueAt': '2026-12-20T00:00:00.000Z'},
    };

void main() {
  setUpAll(() {
    final tables = <String, Map<String, dynamic>>{};
    for (final l in ['en', 'bn']) {
      tables[l] = jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>;
    }
    h.i18n = I18n.fromTables(tables);
  });

  group('Monthly check (mobile)', () {
    testWidgets('16 questions one at a time; sends PHQ-9 + GAD-7 from mobile; shows only a soft verdict', (tester) async {
      final fake = h.FakeApi();
      fake.routes['GET /assessments/due'] = (_) => _due();
      fake.routes['POST /assessments'] = (_) => {
            'assessment': {'id': 'a1', 'kind': 'monthly', 'createdAt': '2026-12-08T10:00:00.000Z', 'verdict': 'stable'},
            'supportEvent': null,
          };
      await h.pumpScreen(tester, fake, const MonthlyScreen());
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      for (var i = 1; i <= 16; i++) {
        expect(find.text('Question $i of 16'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Not at all'));
        await tester.pumpAndSettle(const Duration(milliseconds: 300));
      }
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();

      final body = fake.lastBody('POST', '/assessments');
      expect(body['source'], 'mobile');
      expect((body['phq9'] as Map)['answers'], hasLength(9));
      expect((body['gad7'] as Map)['answers'], hasLength(7));
      expect(find.textContaining('about the same as last month'), findsOneWidget);
      expect(find.textContaining(RegExp(r'\b\d+ ?/ ?27\b|score', caseSensitive: false)), findsNothing);
    });

    testWidgets('a self-harm answer comes back as an emergency event and opens Emergency Support', (tester) async {
      final fake = h.FakeApi();
      fake.routes['GET /assessments/due'] = (_) => _due();
      fake.routes['POST /assessments'] = (_) => {
            'assessment': {'id': 'a2', 'kind': 'monthly', 'createdAt': '2026-12-08T10:00:00.000Z', 'verdict': null},
            'supportEvent': {'id': 'ev9', 'trigger': 'phq9_item9', 'level': 'emergency', 'createdAt': '2026-12-08T10:00:00.000Z'},
          };
      await h.pumpScreen(tester, fake, const MonthlyScreen());
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      for (var i = 1; i <= 16; i++) {
        await tester.tap(find.bySemanticsLabel(i == 9 ? 'Several days' : 'Not at all'));
        await tester.pumpAndSettle(const Duration(milliseconds: 300));
      }
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      expect(find.text('SUPPORT ev9'), findsOneWidget);
    });

    testWidgets('not due yet → says when, no questions', (tester) async {
      final fake = h.FakeApi();
      fake.routes['GET /assessments/due'] = (_) => _due(due: false);
      await h.pumpScreen(tester, fake, const MonthlyScreen());
      expect(find.textContaining('Your next monthly check is on 7/1'), findsOneWidget);
      expect(find.text('Start'), findsNothing);
    });
  });

  group('Progress (mobile)', () {
    testWidgets('everyday words and counts, never a score; month switch asks for the month', (tester) async {
      final fake = h.FakeApi();
      fake.routes['GET /reports/summary'] = (r) => _report(r.url.queryParameters['period'] ?? 'week');
      await h.pumpScreen(tester, fake, const ProgressScreen());

      expect(find.text('Latest week: Some signs to watch'), findsOneWidget);
      expect(find.text('A bit better than last week · 9 of the last 12 weeks answered'), findsOneWidget);
      expect(find.textContaining("isn't a diagnosis"), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Earlier answers (before Weekly Progress)'), 200);
      expect(find.text('46 answers, 1/9 – 12/12'), findsOneWidget); // the old check-ins stay as history
      expect(find.text('Usual mood: good'), findsOneWidget);
      expect(find.text('Last result: improving'), findsOneWidget);
      expect(find.text('Most often: Echoes of Joy'), findsOneWidget);
      expect(find.text('No reminders set'), findsOneWidget);
      expect(find.textContaining(RegExp(r'risk|depress|check-?in|daily|\b\d+ ?/ ?(27|21|100|15)\b', caseSensitive: false)), findsNothing);

      await tester.scrollUntilVisible(find.text('Last 30 days'), -200);
      await tester.tap(find.text('Last 30 days'));
      await tester.pumpAndSettle();
      expect(fake.requests.last.url.queryParameters['period'], 'month');
      expect(find.text('About the same as last week · 9 of the last 12 weeks answered'), findsOneWidget);
    });

    testWidgets('realtime: a data.changed bump refetches what is on screen', (tester) async {
      final fake = h.FakeApi();
      fake.routes['GET /reports/summary'] = (r) => _report('week');
      await h.pumpScreen(tester, fake, const ProgressScreen());
      final before = fake.requests.length;
      final container = ProviderScope.containerOf(tester.element(find.byType(ProgressScreen)));
      container.read(dataVersionProvider.notifier).state++;
      await tester.pumpAndSettle();
      expect(fake.requests.length, before + 1);
      expect(fake.requests.last.url.path, endsWith('/reports/summary'));
    });
  });
}
