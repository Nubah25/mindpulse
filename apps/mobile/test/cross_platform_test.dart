// Cross-platform test (spec §11): data written through the MOBILE API client is returned by the
// endpoints the WEB portal reads. Runs against a real API, so it is skipped unless one is given:
//
//   flutter test test/cross_platform_test.dart --dart-define=CROSS_PLATFORM_API=http://localhost:4000/api/v1
//
// It signs up a fresh test patient (nothing else is touched).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mindpulse/core/session.dart';
import 'package:mindpulse_api/api.dart';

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

void main() {
  test('a check-in made with the mobile client shows up on the web endpoints; weekly Q5 > 0 reaches the web as an emergency', () async {
    // Sign up + screening (setup only).
    final email = 'xplat-${DateTime.now().millisecondsSinceEpoch}@test.dev';
    final reg = await http.post(Uri.parse('$base/auth/register'), headers: {'content-type': 'application/json'}, body: jsonEncode({
      'email': email, 'password': 'Passw0rd!x', 'fullName': 'Cross Platform', 'age': 22,
      'emergencyContacts': [{'name': 'Sister', 'relation': 'Sister', 'phone': '+8801711111111'}], 'acceptedDisclaimer': true,
    }));
    expect(reg.statusCode, 201, reason: reg.body);
    final tokens = jsonDecode(reg.body) as Map<String, dynamic>;
    final api = Api(basePath: base, store: _Tokens());
    await api.setTokens(tokens['accessToken'] as String, tokens['refreshToken'] as String);
    final baseline = (await api.checkins.getActiveQuestionSet('baseline'))!;
    await api.client.invokeAPI('/me/onboarding', 'POST', const [], {
      'source': 'mobile', 'baseline': {'setId': baseline.id, 'answers': [for (final q in baseline.questions) {'questionId': q.id, 'value': 0}]},
    }, {}, {}, 'application/json');
    final access = (await api.accessToken())!;

    // 1. Daily check-in through the generated MOBILE client.
    final daily = (await api.checkins.getNextCheckin('daily'))!;
    final values = {'sleep_hours': 7, 'mood': 4, 'meals': 'yes', 'activity': 'some', 'contact': true};
    final saved = (await api.checkins.submitCheckin(CheckinSubmit(
      kind: CheckinSubmitKindEnum.daily,
      setId: daily.set_.id,
      source_: CheckinSubmitSource_Enum.mobile,
      answers: [for (final q in daily.set_.questions) CheckinSubmitAnswersInner(questionId: q.id, value: values[q.key])],
    )))!;

    // …is returned by the endpoint the WEB dashboard reads.
    final webList = await webGet('/checkins?kind=daily&days=7', access) as List;
    final row = webList.firstWhere((c) => c['id'] == saved.checkin.id, orElse: () => null);
    expect(row, isNotNull, reason: 'web list should contain the mobile check-in');
    expect(row['source'], 'mobile');

    // 2. Weekly Q5 > 0 from the phone → emergency event, visible to the web straight away.
    final weekly = (await api.checkins.getNextCheckin('weekly'))!;
    final res = (await api.checkins.submitCheckin(CheckinSubmit(
      kind: CheckinSubmitKindEnum.weekly,
      setId: weekly.set_.id,
      source_: CheckinSubmitSource_Enum.mobile,
      answers: [for (final q in weekly.set_.questions) CheckinSubmitAnswersInner(questionId: q.id, value: q.key == 'weekly_q5' ? 1 : 0)],
    )))!;
    expect(res.supportEvent?.level.toJson(), 'emergency');
    final support = await webGet('/support/emergency', access) as Map<String, dynamic>;
    expect((support['pendingEvents'] as List).map((e) => e['id']), contains(res.supportEvent!.id));
  }, skip: base.isEmpty ? 'set --dart-define=CROSS_PLATFORM_API=<api base url> to run against a live API' : false);
}
