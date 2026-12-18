// Weekly Progress on the phone: the 5-question flow (one per screen, Back, optional sleep detail), the
// safety follow-up exactly when the server's rules say, Emergency Support on "Yes", gentle support on
// "I'd rather not say", offline answers, the result and Progress views (disclaimer always shown), the
// Home card, the one-time intro sheet, Settings, and reminders scheduled on the phone.
import 'dart:convert';
import 'dart:math';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/features/medicine/dose_notifications.dart';
import 'package:mindpulse/core/widgets.dart';
import 'package:mindpulse/features/weekly_progress/wp_api.dart';
import 'package:mindpulse/features/weekly_progress/wp_flow.dart';
import 'package:mindpulse/features/weekly_progress/wp_logic.dart';
import 'package:mindpulse/features/weekly_progress/wp_progress.dart';
import 'package:mindpulse/features/weekly_progress/wp_thank_you.dart';
import 'package:mindpulse/features/weekly_progress/wp_widgets.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'phase4_test.dart' as h;

const _freq = [
  {'value': 0, 'label': 'Not at all', 'labelBn': 'একদম না'}, {'value': 1, 'label': 'Several days', 'labelBn': 'কয়েক দিন'},
  {'value': 2, 'label': 'More than half the days', 'labelBn': 'অর্ধেকের বেশি দিন'}, {'value': 3, 'label': 'Nearly every day', 'labelBn': 'প্রায় প্রতিদিন'},
];
Map<String, dynamic> _q(String key, String text, Object options, {Object? showWhen}) =>
    {'id': 'id-$key', 'key': key, 'order': 1, 'text': text, 'textBn': 'বাংলা $key', 'answerType': 'choice', 'options': options, if (showWhen != null) 'showWhen': showWhen};

Map<String, dynamic> questionsJson() => {
      'setId': 'set-1', 'version': 1, 'scoringKey': 'wp-v1',
      'intro': {'en': 'Take a minute to look back on the past 7 days. There are no right or wrong answers.', 'bn': 'গত ৭ দিনের কথা ভাবুন।'},
      'questions': [
        _q('wp_overall', 'Overall mental and emotional health?', [
          {'value': 0, 'label': 'Good'}, {'value': 1, 'label': 'Okay'}, {'value': 2, 'label': 'Not so good'}, {'value': 3, 'label': 'Poor'},
        ]),
        _q('wp_sleep', 'Trouble with sleep?', _freq),
        _q('wp_interest', 'Little interest or pleasure?', _freq),
        _q('wp_energy', 'Tired or low on energy?', _freq),
        _q('wp_mood', 'Down, sad, or hopeless?', _freq),
      ],
      'sleepDetail': _q('wp_sleep_detail', 'Mostly:', [
        {'value': 'too_little', 'label': 'Sleeping too little'}, {'value': 'too_much', 'label': 'Sleeping too much'}, {'value': 'broken', 'label': 'Broken sleep'},
      ], showWhen: {'item': 'wp_sleep', 'min': 1}),
      'safety': _q('wp_safety', "Thoughts that you'd be better off dead, or of hurting yourself?", [
        {'value': 'no', 'label': 'No'}, {'value': 'yes', 'label': 'Yes'}, {'value': 'declined', 'label': "I'd rather not say"},
      ], showWhen: {'anyOf': [{'item': 'wp_mood', 'min': 2}, {'item': 'wp_overall', 'equals': 3}, {'totalMin': 10}]}),
      'disclaimer': {'en': 'x', 'bn': 'x'},
    };

Map<String, dynamic> record({int total = 3, String band = 'low', Map<String, int>? scores, String? trend, List<String> flags = const [], String nextStep = 'encourage', String? sleepChip, String at = '2026-12-13T10:00:00.000Z'}) => {
      'id': 'r-$at', 'submittedAt': at, 'total': total, 'band': band, 'trend': trend, 'flags': flags, 'sleepChip': sleepChip, 'nextStep': nextStep,
      'scores': scores ?? {'wp_overall': 1, 'wp_sleep': 1, 'wp_interest': 0, 'wp_energy': 1, 'wp_mood': 0},
    };

Map<String, dynamic> resultJson({Map<String, dynamic>? rec, String nextStep = 'encourage', Map<String, dynamic>? event, bool phq9Early = false}) =>
    {'record': rec ?? record(trend: 'first_week'), 'previous': null, 'areas': {}, 'nextStep': nextStep, 'phq9Early': phq9Early, 'supportEvent': event, 'disclaimer': {}};

Map<String, dynamic> statusJson({bool due = true, bool showIntro = false, bool push = true}) => {
      'due': due, 'dueSince': due ? '2026-12-06T10:00:00.000Z' : null, 'nextDueAt': '2026-12-06T10:00:00.000Z', 'lastCompletedAt': null, 'showIntro': showIntro,
      'reminder': {'day': 0, 'time': '20:00', 'pushEnabled': push, 'timezone': 'Asia/Dhaka'},
    };

h.FakeApi wpApi() {
  final f = h.FakeApi();
  f.routes['GET /weekly-progress/questions'] = (_) => questionsJson();
  f.routes['GET /weekly-progress/status'] = (_) => statusJson();
  f.routes['POST /weekly-progress'] = (_) => resultJson();
  f.routes['GET /me/reminders/weekly'] = (_) => statusJson()['reminder'];
  f.routes['PUT /me/reminders/weekly'] = (r) => {...(statusJson()['reminder'] as Map<String, dynamic>), ...(jsonDecode(r.body) as Map<String, dynamic>)};
  return f;
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).first);
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

/// Answer the five questions by option label (one tap each).
Future<void> answerFive(WidgetTester tester, List<String> labels) async {
  for (final l in labels) {
    await tester.pump(const Duration(milliseconds: 400)); // a person reads the question first (see TapBurst)
    await tester.ensureVisible(find.bySemanticsLabel(l).first);
    await tester.tap(find.bySemanticsLabel(l).first);
    await tester.pumpAndSettle();
  }
}

/// Only the page itself, not the app bar (which always holds the Get Support button).
Finder _inPage(Finder f) => find.byElementPredicate((e) {
      if (!f.evaluate().contains(e)) return false;
      var inBar = false;
      e.visitAncestorElements((a) {
        inBar = a.widget is AppBar;
        return !inBar;
      });
      return !inBar;
    });

void main() {
  setUpAll(() {
    final tables = <String, Map<String, dynamic>>{};
    for (final l in ['en', 'bn']) {
      tables[l] = jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>;
    }
    h.i18n = I18n.fromTables(tables);
    tzdata.initializeTimeZones();
  });

  group('rules and timing (pure)', () {
    test('a double tap is one answer: its tail never answers the next question; a deliberate tap after a pause does', () {
      var now = DateTime(2026, 12, 14, 9);
      withClock(Clock(() => now), () {
        final taps = TapBurst();
        expect(taps.accept(5), isTrue); // answers question 5
        now = now.add(const Duration(milliseconds: 120));
        expect(taps.accept(5), isTrue); // same question: changing the answer is fine
        now = now.add(const Duration(milliseconds: 120));
        expect(taps.accept(6), isFalse); // the safety question appeared under the finger: ignored
        now = now.add(const Duration(milliseconds: 200));
        expect(taps.accept(6), isFalse); // still the same burst
        now = now.add(const Duration(milliseconds: 600));
        expect(taps.accept(6), isTrue); // a deliberate tap after a pause
      });
    });

    test('Thank You message: set by band; "Yes" / "rather not say" use the hard-time set with the support line', () {
      final r = Random(1);
      expect(pickThankYou(band: 'low', random: r).set, 'low');
      expect(pickThankYou(band: 'moderate', random: r).set, 'moderate');
      expect(pickThankYou(band: 'high', random: r).set, 'high');
      for (final safety in ['yes', 'declined']) {
        final p = pickThankYou(band: 'low', safety: safety, random: r);
        expect([p.set, p.supportLine], ['high', true]);
      }
      expect(pickThankYou(band: 'low', safety: 'no', random: r).supportLine, isFalse);
      expect(pickThankYou(random: r).set, 'moderate'); // saved offline: no band yet
      // The improving line: only on an Improving trend, and never with a "Yes".
      expect(pickThankYou(band: 'low', trend: 'improving', random: r).improving, isTrue);
      expect(pickThankYou(band: 'low', trend: 'stable', random: r).improving, isFalse);
      expect(pickThankYou(band: 'high', trend: 'improving', safety: 'yes', random: r).improving, isFalse);
      expect(pickThankYou(band: 'high', trend: 'improving', safety: 'declined', random: r).improving, isTrue);
      // Never last week's message again.
      for (var i = 0; i < 30; i++) {
        expect(pickThankYou(band: 'low', lastKey: 'low.1', random: Random(i)).key, isNot('low.1'));
        expect(pickThankYou(band: 'high', lastKey: 'high.0', random: Random(i)).key, 'high.1');
      }
    });

    test('follow-up rules from the server: sleep detail at sleep ≥ 1; safety at mood ≥ 2, overall Poor or total ≥ 10', () {
      final q = WpQuestions.fromJson(questionsJson());
      Map<String, int> a(int o, int s, int i, int e, int m) => {'wp_overall': o, 'wp_sleep': s, 'wp_interest': i, 'wp_energy': e, 'wp_mood': m};
      expect(ruleApplies(q.sleepDetail!.showWhen, a(0, 1, 0, 0, 0)), isTrue);
      expect(ruleApplies(q.sleepDetail!.showWhen, a(0, 0, 0, 0, 0)), isFalse);
      expect(ruleApplies(q.safety.showWhen, a(0, 0, 0, 0, 2)), isTrue);
      expect(ruleApplies(q.safety.showWhen, a(3, 0, 0, 0, 0)), isTrue);
      expect(ruleApplies(q.safety.showWhen, a(2, 3, 2, 2, 1)), isTrue); // total 10
      expect(ruleApplies(q.safety.showWhen, a(2, 2, 2, 2, 1)), isFalse); // total 9
    });

    test('hardest and most improved areas; trend wording for first and returning weeks', () {
      final r = areasOf({'wp_overall': 1, 'wp_sleep': 3, 'wp_interest': 0, 'wp_energy': 1, 'wp_mood': 0}, {'wp_overall': 1, 'wp_sleep': 3, 'wp_interest': 2, 'wp_energy': 1, 'wp_mood': 0});
      expect(r.hardest, 'wp_sleep');
      expect(r.improved, 'wp_interest');
      expect(trendLabel(null, hadEarlierWeek: false), 'first_week');
      expect(trendLabel(null, hadEarlierWeek: true), 'welcome_back');
      expect(trendLabel('improving', hadEarlierWeek: true), 'improving');
    });

    test('the phone schedules the reminder at the chosen day and time, and one nudge 24 h later outside quiet hours', () {
      final dhaka = tz.getLocation('Asia/Dhaka');
      // Due Tue 8 Dec 10:00 UTC → Sunday 13 Dec 20:00 Dhaka; nudge Monday 20:00.
      final plan = phoneSchedule(dueSince: DateTime.utc(2026, 12, 8, 10), now: DateTime.utc(2026, 12, 9), loc: dhaka, day: 0, time: '20:00');
      expect(plan.reminder!.toUtc(), DateTime.utc(2026, 12, 13, 14));
      expect(plan.nudge!.toUtc(), DateTime.utc(2026, 12, 14, 14));
      // A late reminder (22:30): 24 h later is quiet hours, so the nudge waits until 08:00.
      final late = phoneSchedule(dueSince: DateTime.utc(2026, 12, 8, 10), now: DateTime.utc(2026, 12, 9), loc: dhaka, day: 0, time: '22:30');
      expect(late.nudge!.toUtc(), DateTime.utc(2026, 12, 15, 2)); // 08:00 Dhaka on Tuesday
      // Both already past: nothing left to schedule this cycle.
      final past = phoneSchedule(dueSince: DateTime.utc(2026, 12, 8, 10), now: DateTime.utc(2026, 12, 20), loc: dhaka, day: 0, time: '20:00');
      expect(past.reminder, isNull);
      expect(past.nudge, isNull);
    });
  });

  group('the questions', () {
    test('push deep link: a Weekly Progress notification opens question 1; dose notifications do not navigate', () {
      expect(routeForNotification(wpPayload), '/weekly-progress/start');
      expect(routeForNotification('rx-1|2026-12-14T08:00'), isNull);
      expect(routeForNotification(null), isNull);
    });

    testWidgets('push deep link: tapping the reminder (app open or cold start) lands on the Weekly Progress questions', (tester) async {
      final api = wpApi();
      await h.pumpScreen(tester, api, const Text('HOME'), size: const Size(420, 900), routes: [
        GoRoute(path: '/weekly-progress/start', builder: (_, __) => const WpFlowScreen()),
      ]);
      final router = GoRouter.of(tester.element(find.text('HOME')));
      final before = onNotificationRoute;
      onNotificationRoute = router.push;
      addTearDown(() => onNotificationRoute = before);

      openFromNotification('rx-1|2026-12-14T08:00'); // a medicine dose: stays put
      await tester.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);

      openFromNotification(wpPayload);
      await tester.pumpAndSettle();
      expect(find.byType(WpFlowScreen), findsOneWidget);
      expect(find.text('Start'), findsOneWidget); // the intro line, then question 1
    });

    testWidgets('one question per screen with dots and Back; sleep detail is optional; scores are never sent', (tester) async {
      final api = wpApi();
      await h.pumpScreen(tester, api, const WpFlowScreen(), size: const Size(420, 900));
      expect(find.text('Take a minute to look back on the past 7 days. There are no right or wrong answers.'), findsOneWidget);
      await tapText(tester, 'Start');
      expect(find.text('1/5'), findsOneWidget);
      expect(find.text('Overall mental and emotional health?'), findsOneWidget);
      await answerFive(tester, ['Okay']);
      expect(find.text('2/5'), findsOneWidget);
      // Back keeps the earlier answer.
      await tapText(tester, 'Back');
      expect(find.text('1/5'), findsOneWidget);
      await answerFive(tester, ['Okay']);
      // Sleep ≥ 1 → the optional detail appears on the same screen.
      await answerFive(tester, ['Several days']);
      expect(find.text('Mostly:'), findsOneWidget);
      await tester.tap(find.text('Broken sleep'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Next');
      await answerFive(tester, ['Not at all', 'Several days', 'Not at all']);
      // Mood 0, overall Okay, total 3 → no safety question; straight to the result.
      expect(find.text("Thoughts that you'd be better off dead, or of hurting yourself?"), findsNothing);
      final body = api.lastBody('POST', '/weekly-progress');
      expect(body['answers'], {'wp_overall': 1, 'wp_sleep': 1, 'wp_interest': 0, 'wp_energy': 1, 'wp_mood': 0});
      expect(body['sleepDetail'], 'broken');
      expect(body['source'], 'mobile');
      expect(body.containsKey('safety'), isFalse);
      expect(body.keys.any((k) => k == 'total' || k == 'band'), isFalse);
      // Result: friendly band, trend, and the disclaimer — never a diagnostic word.
      expect(find.text('Doing okay'), findsOneWidget);
      expect(find.text('Your first week — this is your starting point'), findsOneWidget);
      expect(find.textContaining("It isn't a diagnosis."), findsOneWidget);
      expect(find.textContaining(RegExp('depress', caseSensitive: false)), findsNothing);
    });

    testWidgets('the safety question appears when mood ≥ 2; "Yes" is sent, and Emergency Support never opens by itself', (tester) async {
      final api = wpApi();
      api.routes['POST /weekly-progress'] = (_) => resultJson(event: {'id': 'ev-7', 'level': 'emergency', 'trigger': 'weekly_progress_safety', 'createdAt': '2026-12-13T10:00:00.000Z'});
      await h.pumpScreen(tester, api, const WpFlowScreen(), size: const Size(420, 900));
      await tapText(tester, 'Start');
      await answerFive(tester, ['Good', 'Not at all', 'Not at all', 'Not at all', 'More than half the days']);
      expect(find.text("Thoughts that you'd be better off dead, or of hurting yourself?"), findsOneWidget);
      expect(find.textContaining('support is here if you need it'), findsOneWidget);
      expect(api.requests.where((r) => r.method == 'POST'), isEmpty); // not sent before the answer
      await tester.tap(find.bySemanticsLabel('Yes'));
      await tester.pumpAndSettle();
      expect(api.lastBody('POST', '/weekly-progress')['safety'], 'yes'); // the server records the support event
      expect(find.textContaining('SUPPORT'), findsNothing); // no pop-up, no navigation
    });

    testWidgets('a slow double tap never answers the next question (which appears under the finger) or skips it', (tester) async {
      final api = wpApi();
      await h.pumpScreen(tester, api, const WpFlowScreen(), size: const Size(420, 900));
      await tapText(tester, 'Start');
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.bySemanticsLabel('Question 1 of 5'), findsOneWidget);
      // A double tap: the first answers question 1; question 2 appears 180 ms later and the tail of
      // the burst (220 ms after the first tap) lands on one of its options.
      await tester.tap(find.bySemanticsLabel('Okay').first);
      await tester.pump(const Duration(milliseconds: 120));
      await tester.tap(find.bySemanticsLabel('Okay').first, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.bySemanticsLabel('Question 2 of 5'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Not at all').first);
      await tester.pump(const Duration(milliseconds: 600)); // past any pending "next question" timer
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Question 2 of 5'), findsOneWidget); // not skipped to 3
    });

    testWidgets('a slow double tap on the last question never answers the safety question by accident', (tester) async {
      final api = wpApi();
      api.routes['POST /weekly-progress'] = (_) => resultJson();
      await h.pumpScreen(tester, api, const WpFlowScreen(), size: const Size(420, 900));
      await tapText(tester, 'Start');
      await answerFive(tester, ['Good', 'Not at all', 'Not at all', 'Not at all']);
      await tester.pump(const Duration(milliseconds: 400));
      // The tail of a double tap on question 5 lands on a safety option right after it appears.
      await tester.tap(find.bySemanticsLabel('More than half the days').first);
      await tester.pump(const Duration(milliseconds: 220));
      expect(find.textContaining('support is here if you need it'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Yes'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.textContaining('support is here if you need it'), findsOneWidget); // still asking
      expect(api.requests.where((r) => r.method == 'POST'), isEmpty); // nothing chosen for them
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.bySemanticsLabel('No'));
      await tester.pumpAndSettle();
      expect(api.lastBody('POST', '/weekly-progress')['safety'], 'no');
    });

    testWidgets("'I'd rather not say' is sent, and no support sheet opens by itself", (tester) async {
      final api = wpApi();
      api.routes['POST /weekly-progress'] = (_) => resultJson(event: {'id': 'ev-8', 'level': 'extra_support', 'trigger': 'weekly_progress_safety', 'createdAt': '2026-12-13T10:00:00.000Z'});
      await h.pumpScreen(tester, api, const WpFlowScreen(), size: const Size(420, 900));
      await tapText(tester, 'Start');
      await answerFive(tester, ['Poor', 'Not at all', 'Not at all', 'Not at all', 'Not at all']); // overall Poor
      await tester.tap(find.bySemanticsLabel("I'd rather not say"));
      await tester.pumpAndSettle();
      expect(api.lastBody('POST', '/weekly-progress')['safety'], 'declined');
      expect(find.text("We're here for you"), findsNothing);
      expect(find.textContaining('SUPPORT'), findsNothing);
    });

    final afterRoutes = [
      GoRoute(path: '/weekly-progress', builder: (_, __) => const Scaffold(body: Text('WEEKLY PROGRESS PAGE'))),
    ];

    testWidgets('Thank You after a normal Weekly Progress: band message, improving line, no support line; See my progress', (tester) async {
      final api = wpApi();
      api.routes['POST /weekly-progress'] = (_) => resultJson(rec: record(band: 'low', trend: 'improving'));
      await h.pumpScreen(tester, api, const WpFlowScreen(), size: const Size(420, 900), routes: afterRoutes);
      await tapText(tester, 'Start');
      await answerFive(tester, ['Good', 'Not at all', 'Not at all', 'Not at all', 'Not at all']);
      final card = find.byType(WeeklyProgressThankYouDialog);
      expect(card, findsOneWidget);
      final lowTitles = ['Thank you for checking in 🌼', 'You showed up for yourself 💛', 'Lovely to see you 🌱'];
      expect(lowTitles.where((x) => find.descendant(of: card, matching: find.text(x)).evaluate().isNotEmpty), hasLength(1));
      expect(find.text("You're doing a little better than last week — that's worth celebrating 🌟"), findsOneWidget);
      expect(_inPage(find.text('Get support')), findsNothing); // the top bar's Get Support is separate
      expect(find.textContaining('SUPPORT'), findsNothing);
      await tester.tap(find.text('See my progress'));
      await tester.pumpAndSettle();
      expect(find.text('WEEKLY PROGRESS PAGE'), findsOneWidget);
      expect(find.byType(WeeklyProgressThankYouDialog), findsNothing);
    });

    testWidgets('"Yes": no Emergency Support pop-up; the hard-time message with a quiet Get support link that opens it only when tapped', (tester) async {
      final api = wpApi();
      api.routes['POST /weekly-progress'] = (_) => resultJson(
          rec: record(band: 'moderate', trend: 'improving'),
          event: {'id': 'ev-7', 'level': 'emergency', 'trigger': 'weekly_progress_safety', 'createdAt': '2026-12-13T10:00:00.000Z'});
      api.routes['GET /support/emergency'] = (_) => {'helplines': [], 'contacts': [], 'pendingEvents': []};
      await h.pumpScreen(tester, api, const WpFlowScreen(), size: const Size(420, 900), routes: afterRoutes);
      await tapText(tester, 'Start');
      await answerFive(tester, ['Good', 'Not at all', 'Not at all', 'Not at all', 'More than half the days']);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.bySemanticsLabel('Yes'));
      await tester.pumpAndSettle();
      expect(find.textContaining('SUPPORT'), findsNothing); // nothing opened by itself
      final hard = ['Thank you for sharing this with us 💛', "You're not alone 🌙"];
      expect(hard.where((x) => find.text(x).evaluate().isNotEmpty), hasLength(1));
      expect(find.text("You're doing a little better than last week — that's worth celebrating 🌟"), findsNothing); // never with "Yes"
      expect(find.text("If you'd like to talk to someone, support is here anytime."), findsOneWidget);
      // The card counts as shown, so Today won't open Emergency Support by itself.
      expect(api.requests.any((r) => r.url.path.endsWith('/support/emergency') && r.url.queryParameters['eventId'] == 'ev-7'), isTrue);
      await tester.tap(_inPage(find.text('Get support')));
      await tester.pumpAndSettle();
      expect(find.text('SUPPORT ev-7'), findsOneWidget);
    });

    testWidgets("'I'd rather not say': the hard-time message and the support line; Close and tapping outside lead to Weekly Progress", (tester) async {
      final api = wpApi();
      api.routes['POST /weekly-progress'] = (_) => resultJson(
          rec: record(band: 'low'), event: {'id': 'ev-8', 'level': 'extra_support', 'trigger': 'weekly_progress_safety', 'createdAt': '2026-12-13T10:00:00.000Z'});
      await h.pumpScreen(tester, api, const WpFlowScreen(), size: const Size(420, 900), routes: afterRoutes);
      await tapText(tester, 'Start');
      await answerFive(tester, ['Poor', 'Not at all', 'Not at all', 'Not at all', 'Not at all']);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.bySemanticsLabel("I'd rather not say"));
      await tester.pumpAndSettle();
      expect(find.text("If you'd like to talk to someone, support is here anytime."), findsOneWidget);
      expect(find.textContaining('SUPPORT'), findsNothing);
      await tester.tapAt(const Offset(5, 5)); // outside the card
      await tester.pumpAndSettle();
      expect(find.text('WEEKLY PROGRESS PAGE'), findsOneWidget);
    });

    testWidgets('Thank You: reduced motion turns the petal burst off; meets tap-target, label and contrast guidelines', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final semantics = tester.ensureSemantics();
      final api = wpApi();
      await h.pumpScreen(tester, api, const WpFlowScreen(), size: const Size(420, 900), routes: afterRoutes);
      await tapText(tester, 'Start');
      await answerFive(tester, ['Good', 'Not at all', 'Not at all', 'Not at all', 'Not at all']);
      expect(find.byType(WeeklyProgressThankYouDialog), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is CustomPaint && '${w.painter.runtimeType}' == '_PetalBurst'), findsNothing);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });

    testWidgets('Thank You: never the same message two weeks running (remembered on the phone)', (tester) async {
      final api = wpApi();
      api.routes['POST /weekly-progress'] = (_) => resultJson(rec: record(band: 'high', total: 11));
      await h.pumpScreen(tester, api, const WpFlowScreen(), size: const Size(420, 900), routes: afterRoutes);
      final prefs = ProviderScope.containerOf(tester.element(find.byType(WpFlowScreen))).read(prefsProvider);
      await prefs.setString(thankYouPrefsKey, 'high.0');
      await tapText(tester, 'Start');
      await answerFive(tester, ['Good', 'Not at all', 'Not at all', 'Not at all', 'Not at all']); // the server says High
      expect(find.text("You're not alone 🌙"), findsOneWidget); // high.1, not last week's high.0
      expect(prefs.getString(thankYouPrefsKey), 'high.1');
    });

    testWidgets('offline: the answers are kept on the phone and sent later', (tester) async {
      final api = wpApi();
      api.routes['POST /weekly-progress'] = (_) => throw const SocketException('no network');
      await h.pumpScreen(tester, api, const WpFlowScreen(), size: const Size(420, 900));
      await tapText(tester, 'Start');
      await answerFive(tester, ['Good', 'Not at all', 'Not at all', 'Not at all', 'Not at all']);
      // The Thank You card says it was saved and will update when online.
      expect(find.descendant(of: find.byType(WeeklyProgressThankYouDialog), matching: find.text("Saved — we'll update your results when you're online.")), findsOneWidget);
      final container = ProviderScope.containerOf(tester.element(find.byType(WpFlowScreen)));
      final repo = container.read(wpRepoProvider);
      expect(repo.hasPending, isTrue);
      // Back online: it goes out once and is cleared.
      api.routes['POST /weekly-progress'] = (_) => resultJson();
      expect(await repo.flushPending(), isNotNull);
      expect(repo.hasPending, isFalse);
    });

    testWidgets('already done this week (e.g. on the web) → a calm note, not an error', (tester) async {
      final api = wpApi();
      api.routes['POST /weekly-progress'] = (_) => http.Response('{"error":{"code":"not_due","message":"done"}}', 409);
      await h.pumpScreen(tester, api, const WpFlowScreen(), size: const Size(420, 900));
      await tapText(tester, 'Start');
      await answerFive(tester, ['Good', 'Not at all', 'Not at all', 'Not at all', 'Not at all']);
      expect(find.text("You've already done this week's Weekly Progress."), findsOneWidget);
    });

    testWidgets('Bangla: questions and options in Bangla', (tester) async {
      final api = wpApi();
      await h.pumpScreen(tester, api, const WpFlowScreen(), size: const Size(420, 900));
      final container = ProviderScope.containerOf(tester.element(find.byType(WpFlowScreen)));
      container.read(localeProvider.notifier).set('bn');
      await tester.pumpAndSettle();
      await tapText(tester, 'শুরু করুন');
      expect(find.text('বাংলা wp_overall'), findsOneWidget);
    });
  });

  group('progress, Home and Settings', () {
    testWidgets('Progress tab: this week, notes, next step, 12-week chart with gaps, disclaimer', (tester) async {
      final api = wpApi();
      api.routes['GET /weekly-progress/status'] = (_) => statusJson(due: false);
      api.routes['GET /weekly-progress/history'] = (_) => {
            'scoringKey': 'wp-v1', 'bands': {},
            'weeks': [
              for (var i = 0; i < 12; i++)
                {
                  'weekStart': '2026-09-${(20 + i % 9).toString().padLeft(2, '0')}T00:00:00.000Z', 'weekEnd': '2026-09-27T00:00:00.000Z',
                  'record': i == 9 ? null : i < 10 ? null : i == 10
                      ? record(total: 8, band: 'moderate', at: '2026-12-06T10:00:00.000Z', scores: {'wp_overall': 2, 'wp_sleep': 2, 'wp_interest': 1, 'wp_energy': 2, 'wp_mood': 1})
                      : record(total: 11, band: 'high', trend: 'worsening', flags: ['sleep_change_pattern', 'sustained_high'], nextStep: 'professional', sleepChip: 'broken',
                          scores: {'wp_overall': 2, 'wp_sleep': 3, 'wp_interest': 2, 'wp_energy': 2, 'wp_mood': 2}),
                },
            ],
          };
      await h.pumpScreen(tester, api, const WeeklyProgressScreen(), size: const Size(420, 2400));
      expect(find.text('Having a hard time'), findsNWidgets(2)); // this week's card, and the chart legend
      expect(find.text('A bit harder than last week'), findsOneWidget);
      expect(find.text('Hardest this week: Sleep'), findsOneWidget);
      expect(find.textContaining('Your sleep has been hard for a few weeks'), findsOneWidget);
      expect(find.text('Mostly broken sleep.'), findsOneWidget);
      expect(find.text('Talk to someone now'), findsOneWidget); // professional next step
      expect(find.text('Share a report with a counselor'), findsOneWidget);
      expect(find.text('Your last 12 weeks'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('No answer')), findsWidgets); // gaps are spoken too
      expect(find.textContaining("It isn't a diagnosis."), findsOneWidget);
    });

    testWidgets('Home card shows when due', (tester) async {
      await h.pumpScreen(tester, wpApi(), const WeeklyProgressCard());
      expect(find.text('Your week in 5 questions'), findsOneWidget);
    });

    testWidgets('Home card stays hidden when not due (no nagging)', (tester) async {
      final notDue = wpApi()..routes['GET /weekly-progress/status'] = (_) => statusJson(due: false);
      await h.pumpScreen(tester, notDue, const WeeklyProgressCard());
      expect(find.text('Your week in 5 questions'), findsNothing);
    });

    testWidgets('the one-time intro sheet saves the reminder and is not shown again', (tester) async {
      final api = wpApi();
      await h.pumpScreen(tester, api, Consumer(builder: (context, ref, _) {
        return FilledButton(
          onPressed: () async => showWeeklyIntroSheet(context, ref, WpStatus.fromJson(statusJson(showIntro: true))),
          child: const Text('open'),
        );
      }));
      await tapText(tester, 'open');
      expect(find.text('Check-ins are now Weekly Progress'), findsOneWidget);
      await tapText(tester, 'Save');
      expect(api.lastBody('PUT', '/me/reminders/weekly'), {'day': 0, 'time': '20:00', 'introSeen': true});
    });

    testWidgets('the intro sheet stays open, with the reason, when the reminder could not be saved', (tester) async {
      var down = true;
      final api = wpApi();
      final save = api.routes['PUT /me/reminders/weekly']!;
      api.routes['PUT /me/reminders/weekly'] = (req) => down ? throw Exception('server down') : save(req);
      await h.pumpScreen(tester, api, Consumer(builder: (context, ref, _) {
        return FilledButton(
          onPressed: () async => showWeeklyIntroSheet(context, ref, WpStatus.fromJson(statusJson(showIntro: true))),
          child: const Text('open'),
        );
      }));
      await tapText(tester, 'open');
      await tapText(tester, 'Save');
      expect(find.text('Check-ins are now Weekly Progress'), findsOneWidget);
      expect(find.byType(ErrorBanner), findsOneWidget);
      down = false;
      await tapText(tester, 'Save');
      expect(find.text('Check-ins are now Weekly Progress'), findsNothing);
    });

    testWidgets('Settings: the reminder day follows a change of language', (tester) async {
      final api = wpApi();
      await h.pumpScreen(tester, api, const SingleChildScrollView(child: WeeklyReminderSettings()));
      expect(tester.widget<TextField>(find.descendant(of: find.byType(DropdownMenu<int>), matching: find.byType(TextField))).controller!.text, 'Sunday');
      final container = ProviderScope.containerOf(tester.element(find.byType(WeeklyReminderSettings)));
      container.read(localeProvider.notifier).set('bn');
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.descendant(of: find.byType(DropdownMenu<int>), matching: find.byType(TextField))).controller!.text, 'রবিবার');
    });

    testWidgets('Settings: turning the reminder push off is saved', (tester) async {
      final api = wpApi();
      await h.pumpScreen(tester, api, const SingleChildScrollView(child: WeeklyReminderSettings()));
      expect(find.text('Weekly Progress reminder'), findsOneWidget);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(api.lastBody('PUT', '/me/reminders/weekly'), {'pushEnabled': false});
      expect(find.text("The Weekly Progress card on Home still shows when it's time."), findsOneWidget);
    });

    test('the reminder and nudge are scheduled on the phone with the right text; push off cancels them', () async {
      final notifier = NoopDoseNotifier();
      String t(String key, [Map<String, Object?> p = const {}]) => h.i18n.lookup('en', key, p);
      final status = WpStatus.fromJson(statusJson()); // due since 6 Dec 10:00 UTC, Sunday 20:00 Dhaka
      await syncWeeklyReminder(notifier, status, t, DateTime.utc(2026, 12, 6, 12));
      final s = notifier.weekly.single;
      expect(s.reminder!.at.toUtc(), DateTime.utc(2026, 12, 6, 14)); // Sunday 6 Dec 20:00 Dhaka
      expect(s.reminder!.title, 'Your Weekly Progress');
      expect(s.reminder!.body, '5 quick questions about your week — under a minute.');
      expect(s.nudge!.at.toUtc(), DateTime.utc(2026, 12, 7, 14));
      expect(s.nudge!.body, "Whenever you're ready — your Weekly Progress is waiting.");
      await syncWeeklyReminder(notifier, WpStatus.fromJson(statusJson(push: false)), t, DateTime.utc(2026, 12, 6, 12));
      expect(notifier.weeklyCancelled, 1);
      expect(notifier.weekly, hasLength(1)); // nothing new scheduled
    });
  });
}
