// Cross-platform test (spec §11): data written through the MOBILE API client is returned by the
// endpoints the WEB portal reads. Runs against a real API, so it is skipped unless one is given:
//
//   flutter test test/cross_platform_test.dart --dart-define=CROSS_PLATFORM_API=http://localhost:4000/api/v1
//
// It signs up a fresh test patient, and answers one Weekly Progress as the seeded demo patient.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mindpulse/core/session.dart';
import 'package:mindpulse/features/weekly_progress/wp_api.dart';
import 'package:mindpulse_api/api.dart';
import 'package:shared_preferences/shared_preferences.dart';

const base = String.fromEnvironment('CROSS_PLATFORM_API');

class _Tokens implements TokenStore {
  String? v;
  @override
  Future<String?> read() async => v;
  @override
  Future<void> write(String token) async => v = token;
  @override
  Future<void> clear() async => v = null;
}

/// What the web portal does: plain fetch with the bearer token.
Future<dynamic> webGet(String path, String token) async {
  final res = await http.get(Uri.parse('$base$path'), headers: {'authorization': 'Bearer $token'});
  expect(res.statusCode, 200, reason: '$path → ${res.body}');
  return jsonDecode(res.body);
}

/// A patient signed in through the MOBILE client.
Future<(Api, String)> signIn(String email, String password) async {
  final res = await http.post(Uri.parse('$base/auth/login'), headers: {'content-type': 'application/json'}, body: jsonEncode({'email': email, 'password': password}));
  expect(res.statusCode, 200, reason: res.body);
  final tokens = jsonDecode(res.body) as Map<String, dynamic>;
  final api = Api(basePath: base, store: _Tokens());
  await api.setTokens(tokens['accessToken'] as String, tokens['refreshToken'] as String);
  return (api, (await api.accessToken())!);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  final skip = base.isEmpty ? 'set --dart-define=CROSS_PLATFORM_API=<api base url> to run against a live API' : false;

  test('Weekly Progress settings made on the phone show up on the web endpoints; the daily check-in is gone (410)', () async {
    // Sign up + screening (setup only).
    final email = 'xplat-${DateTime.now().millisecondsSinceEpoch}@test.dev';
    final reg = await http.post(Uri.parse('$base/auth/register'), headers: {'content-type': 'application/json'}, body: jsonEncode({
      'email': email, 'password': 'Passw0rd!x', 'fullName': 'Cross Platform', 'age': 22,
      'emergencyContacts': [{'name': 'Sister', 'relation': 'Sister', 'phone': '+8801711111111'}], 'acceptedDisclaimer': true,
    }));
    expect(reg.statusCode, 201, reason: reg.body);
    final (api, access) = await signIn(email, 'Passw0rd!x');
    final baseline = (await api.checkins.getActiveQuestionSet('baseline'))!;
    await api.client.invokeAPI('/me/onboarding', 'POST', const [], {
      'source': 'mobile', 'baseline': {'setId': baseline.id, 'answers': [for (final q in baseline.questions) {'questionId': q.id, 'value': 0}]},
    }, {}, {}, 'application/json');
    final repo = WpRepo(api, await SharedPreferences.getInstance());

    // 1. The daily check-in was removed: the endpoint answers 410 Gone.
    final daily = await api.client.invokeAPI('/checkins/next', 'GET', [QueryParam('kind', 'daily')], null, {}, {}, null);
    expect(daily.statusCode, 410);

    // 2. A new person isn't due until a week after sign-up — the phone and the web agree.
    final status = await repo.status();
    expect(status.due, isFalse);
    final webStatus = await webGet('/weekly-progress/status', access) as Map<String, dynamic>;
    expect(DateTime.parse(webStatus['nextDueAt'] as String), status.nextDueAt);

    // 3. The reminder chosen on the phone is what the web reads.
    await repo.saveReminder(day: 3, time: '19:30', pushEnabled: false);
    expect(await webGet('/me/reminders/weekly', access), containsPair('day', 3));
    expect(await webGet('/me/reminders/weekly', access), containsPair('time', '19:30'));
    expect(await webGet('/me/reminders/weekly', access), containsPair('pushEnabled', false));
  }, skip: skip);

  test('"Yes" to the Weekly Progress safety question on the phone reaches the web as an emergency at once', () async {
    // The seeded demo patient was onboarded weeks ago, so Weekly Progress is due on a fresh database (as in CI).
    final (api, access) = await signIn('nadia@demo.mindpulse.dev', 'MindPulse!2026');
    final repo = WpRepo(api, await SharedPreferences.getInstance());
    if (!(await repo.status()).due) {
      markTestSkipped("nadia already did this week's Weekly Progress on this database; run against a freshly seeded API");
      return;
    }
    final q = await repo.questions();
    final res = await repo.submit(WpSubmission(
      setId: q.setId, answers: {'wp_overall': 2, 'wp_sleep': 1, 'wp_interest': 2, 'wp_energy': 1, 'wp_mood': 2}, safety: 'yes', answeredAt: DateTime.now(),
    ));
    expect(res.supportLevel, 'emergency');
    final support = await webGet('/support/emergency', access) as Map<String, dynamic>;
    expect((support['pendingEvents'] as List).map((e) => e['id']), contains(res.supportEventId));
    // …and the week is in the history the web draws its chart from.
    final history = await webGet('/weekly-progress/history?weeks=2', access) as Map<String, dynamic>;
    expect((history['weeks'] as List).last['record']['id'], res.record.id);
  }, skip: skip);
}
