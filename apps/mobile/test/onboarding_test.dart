import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/core/router.dart';
import 'package:mindpulse/features/onboarding/onboarding_screen.dart';
import 'package:mindpulse_api/api.dart';

const _likert = [
  {'value': 0, 'label': 'Not at all', 'labelBn': 'একদম না'},
  {'value': 1, 'label': 'Several days', 'labelBn': 'কয়েক দিন'},
  {'value': 2, 'label': 'More than half the days', 'labelBn': 'অর্ধেকের বেশি দিন'},
  {'value': 3, 'label': 'Nearly every day', 'labelBn': 'প্রায় প্রতিদিন'},
];

QuestionSet _set(int n) => QuestionSet(
      id: 'set-1',
      type: 'baseline',
      version: 1,
      questions: [
        for (var i = 1; i <= n; i++)
          Question(id: 'q$i', key: 'phq9_$i', order: i, text: 'Question text $i', answerType: QuestionAnswerTypeEnum.likert03, options: _likert, isSafetyItem: i == 9),
      ],
    );

final _i18n = I18n.fromTables({
  'en': {
    'onboarding': {'baselineIntro': 'Intro', 'baselineProgress': 'Question {{n}} of {{total}}'},
  },
  'bn': {},
});

String _t(String key, [Map<String, Object?> params = const {}]) => _i18n.lookup('en', key, params);

Me _me({String role = 'patient', bool onboarded = true}) => Me(id: 'u1', email: 'a@b.c', role: role, onboarded: onboarded);

void main() {
  group('redirectFor (route guard)', () {
    test('signed-out users go to login', () {
      expect(redirectFor(const AsyncData(null), '/today'), '/login');
      expect(redirectFor(const AsyncData(null), '/login'), isNull);
    });
    test('patients who have not onboarded are held on onboarding', () {
      final s = AsyncData<Me?>(_me(onboarded: false));
      expect(redirectFor(s, '/today'), '/onboarding');
      expect(redirectFor(s, '/support'), '/onboarding');
      expect(redirectFor(s, '/onboarding'), isNull);
    });
    test('an onboarded patient can open Emergency Support directly (safety rule)', () {
      final s = AsyncData<Me?>(_me());
      expect(redirectFor(s, '/support'), isNull);
      expect(redirectFor(s, '/onboarding'), '/today');
    });
    test('staff are sent to the web-portal notice', () {
      expect(redirectFor(AsyncData<Me?>(_me(role: 'admin')), '/today'), '/staff');
    });
  });

  group('BaselineStep', () {
    Future<Map<String, int>> pump(WidgetTester tester, {String lang = 'en', int n = 3}) async {
      final answers = <String, int>{};
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: BaselineStep(set: _set(n), answers: answers, lang: lang, t: _t, onChanged: () {}),
          ),
        ),
      ));
      return answers;
    }

    testWidgets('shows one question at a time and advances on answer', (tester) async {
      final answers = await pump(tester);
      expect(find.text('Question 1 of 3'), findsOneWidget);
      expect(find.text('Question text 1'), findsOneWidget);

      await tester.tap(find.text('Several days'));
      await tester.pumpAndSettle();
      expect(answers, {'q1': 1});
      expect(find.text('Question 2 of 3'), findsOneWidget);

      await tester.tap(find.text('Nearly every day'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not at all'));
      await tester.pumpAndSettle();
      expect(answers, {'q1': 1, 'q2': 3, 'q3': 0});
      // Stays on the last question once everything is answered.
      expect(find.text('Question 3 of 3'), findsOneWidget);
    });

    testWidgets('can go back and change an earlier answer', (tester) async {
      final answers = await pump(tester);
      await tester.tap(find.text('Several days'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of 3'), findsOneWidget);
      await tester.tap(find.text('More than half the days'));
      await tester.pumpAndSettle();
      expect(answers['q1'], 2);
    });

    testWidgets('uses Bangla option labels when the language is bn', (tester) async {
      await pump(tester, lang: 'bn');
      expect(find.text('কয়েক দিন'), findsOneWidget);
    });

    testWidgets('answer options are at least 48dp tall (touch targets)', (tester) async {
      await pump(tester);
      final size = tester.getSize(find.ancestor(of: find.text('Not at all'), matching: find.byType(InkWell)));
      expect(size.height, greaterThanOrEqualTo(48));
    });
  });
}
