// What the phone keeps for later (Weekly Progress answers, game progress and sessions, reminder answers) belongs to
// the account that made it: another account on the same phone never sees or sends it.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mindpulse/core/realtime.dart' show dataVersionProvider;
import 'package:mindpulse/core/session.dart';
import 'package:mindpulse/features/games/artworks.dart';
import 'package:mindpulse/features/games/games_api.dart';
import 'package:mindpulse/features/medicine/dose_answers.dart';
import 'package:mindpulse/features/weekly_progress/wp_api.dart';
import 'package:mindpulse_games/mindpulse_games.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'phase4_test.dart' show FakeApi;

class _NoTokens implements TokenStore {
  @override
  Future<String?> read() async => null;
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> clear() async {}
}

Api _api(http.Client c) => Api(basePath: 'http://test/api/v1', store: _NoTokens(), inner: c);
final _offline = MockClient((_) async => throw http.ClientException('offline'));

void main() {
  group('Weekly Progress answers', () {
    test('kept for the account that gave them', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final ayesha = WpRepo(_api(_offline), prefs, userId: 'ayesha');
      await expectLater(
        ayesha.submit(WpSubmission(setId: 's', answers: const {'wp_mood': 2}, safety: 'yes', answeredAt: DateTime(2026, 12, 18))),
        throwsA(isA<WpSavedOffline>()),
      );
      final online = FakeApi();
      final nadia = WpRepo(_api(online.client), prefs, userId: 'nadia');
      expect(nadia.hasPending, isFalse);
      expect(await nadia.flushPending(), isNull);
      expect(online.requests, isEmpty);
      expect(WpRepo(_api(_offline), prefs, userId: 'ayesha').hasPending, isTrue); // still there for her next sign-in
    });

    test('answers waiting from the previous version are not lost', () async {
      SharedPreferences.setMockInitialValues({WpRepo.pendingKey: '{"setId":"s"}'});
      final prefs = await SharedPreferences.getInstance();
      expect(WpRepo(_api(_offline), prefs, userId: 'ayesha').hasPending, isTrue);
      expect(WpRepo(_api(_offline), prefs, userId: 'nadia').hasPending, isFalse);
    });
  });

  group('games', () {
    test('sessions and progress stay with their account', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final ayesha = GamesRepo(_api(_offline), prefs, userId: 'ayesha');
      await ayesha.record('mindword', DateTime.now(), const GameResult(completed: true, metrics: {}, freeText: 'private words'));
      await ayesha.saveProgress('mindword', {'level': 7});
      final online = FakeApi();
      final nadia = GamesRepo(_api(online.client), prefs, userId: 'nadia');
      expect(nadia.pending, isEmpty);
      await nadia.flush();
      expect(await nadia.progress('mindword'), isNull);
      expect(nadia.localProgressAll(), isEmpty);
      expect(online.requests.where((r) => r.method != 'GET'), isEmpty);
      final again = GamesRepo(_api(_offline), prefs, userId: 'ayesha');
      expect(again.pending, hasLength(1));
      expect(await again.progress('mindword'), {'level': 7});
      expect(again.localProgressAll().map((p) => p.gameId), ['mindword']);
    });

    test('what the previous version kept goes to the first account, once', () async {
      SharedPreferences.setMockInitialValues({
        GamesRepo.progressKey('candy_bloom'): jsonEncode({'state': {'level': 3}, 'at': '2026-12-01T00:00:00.000Z'}),
        GamesRepo.pendingKey: jsonEncode([{'clientId': 'c1'}]),
      });
      final prefs = await SharedPreferences.getInstance();
      final first = GamesRepo(_api(_offline), prefs, userId: 'ayesha');
      expect(await first.progress('candy_bloom'), {'level': 3});
      expect(first.pending, hasLength(1));
      final second = GamesRepo(_api(_offline), prefs, userId: 'nadia');
      expect(await second.progress('candy_bloom'), isNull);
      expect(second.pending, isEmpty);
    });

    test('each account has its own MoodCanvas gallery; old pictures are moved, never deleted', () async {
      final dir = await Directory.systemTemp.createTemp('mp_gallery');
      addTearDown(() => dir.delete(recursive: true));
      PhoneArtworkStore store(String? id) => PhoneArtworkStore(_api(_offline).client, userId: id, syncOn: () => false, folder: () async => dir);
      final now = DateTime.utc(2026, 12, 1);
      final art = Artwork(meta: ArtworkMeta(id: 'a1', mode: 'free', title: 'Sea', completed: true, progress: 1, createdAt: now, updatedAt: now), png: base64Decode('iVBORw0KGgo='), state: const {});
      await store(null).save(art); // as the previous version kept it
      expect((await store('ayesha').list()).map((m) => m.title), ['Sea']);
      expect(await store('ayesha').load('a1'), isNotNull);
      expect(await store('nadia').list(), isEmpty);
      expect(await store('nadia').load('a1'), isNull);
    });
  });

  group('Taken / Skipped in a reminder', () {
    Map<String, dynamic> dose({String? respondedAt}) => {
          'id': 'd1', 'prescriptionId': 'rx1', 'name': 'Sertraline', 'doseText': '50 mg', 'note': null,
          'time': '08:00', 'scheduledFor': '2026-12-18T02:00:00.000Z', 'status': 'pending', 'respondedAt': respondedAt,
        };
    final now = DateTime.utc(2026, 12, 18, 2, 5); // 08:05 in Dhaka

    test('without a connection it waits, then goes up once', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final offline = DoseAnswers(_api(_offline), prefs, userId: 'u1', timezone: 'Asia/Dhaka', now: () => now);
      await offline.add('rx1', '08:00', 'taken');
      expect(await offline.send(), 0);
      expect(offline.waiting, hasLength(1));

      final api = FakeApi();
      api.routes['GET /medicine/today'] = (_) => {'date': '2026-12-18', 'doses': [dose()]};
      api.routes['POST /medicine/reminders/d1'] = (_) => dose();
      expect(DoseAnswers(_api(api.client), prefs, userId: 'u2', timezone: 'Asia/Dhaka', now: () => now).waiting, isEmpty);
      final online = DoseAnswers(_api(api.client), prefs, userId: 'u1', timezone: 'Asia/Dhaka', now: () => now.add(const Duration(hours: 1)));
      expect(await online.send(), 1);
      expect(await online.send(), 0);
      expect(api.requests.where((r) => r.method == 'POST'), hasLength(1));
      expect(api.lastBody('POST', '/medicine/reminders/d1'), {'status': 'taken', 'source': 'mobile'});
    });

    testWidgets('waiting while the app stays open: sent soon after the connection is back, and only once', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fake = FakeApi();
      fake.routes['GET /medicine/today'] = (_) => {'date': '2026-12-18', 'doses': [dose()]};
      fake.routes['POST /medicine/reminders/d1'] = (_) => dose();
      var online = false;
      final api = _api(MockClient((r) async {
        if (!online) throw http.ClientException('offline');
        final copy = http.Request(r.method, r.url)..headers.addAll(r.headers)..bodyBytes = r.bodyBytes; // r was already sent
        return http.Response.fromStream(await fake.client.send(copy));
      }));
      final answers = DoseAnswers(api, prefs, userId: 'u1', timezone: 'Asia/Dhaka', now: () => now);
      await answers.add('rx1', '08:00', 'taken');
      final c = ProviderContainer(overrides: [doseAnswersProvider.overrideWithValue(answers)]);
      c.listen(doseAnswersLoopProvider, (_, __) {});
      await tester.pump(const Duration(seconds: 40));
      expect(answers.waiting, hasLength(1));
      online = true;
      await tester.pump(const Duration(seconds: 16));
      await tester.pump();
      expect(answers.waiting, isEmpty);
      expect(c.read(dataVersionProvider), 1); // the doses on screen load again
      await tester.pump(const Duration(seconds: 40));
      expect(fake.requests.where((r) => r.method == 'POST'), hasLength(1));
      c.dispose();
    });

    test('yesterday’s tap, or one changed in the app since, is never sent for today’s dose', () async {
      for (final (later, respondedAt) in [(const Duration(days: 1), null), (const Duration(hours: 1), '2026-12-18T02:30:00.000Z')]) {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        await DoseAnswers(_api(_offline), prefs, userId: 'u1', timezone: 'Asia/Dhaka', now: () => now).add('rx1', '08:00', 'taken');
        final api = FakeApi();
        api.routes['GET /medicine/today'] = (_) => {'date': '2026-12-19', 'doses': [dose(respondedAt: respondedAt)]};
        final next = DoseAnswers(_api(api.client), prefs, userId: 'u1', timezone: 'Asia/Dhaka', now: () => now.add(later));
        expect(await next.send(), 0);
        expect(next.waiting, isEmpty);
        expect(api.requests.where((r) => r.method == 'POST'), isEmpty);
      }
    });
  });
}
