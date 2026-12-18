import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mindpulse/core/support_button.dart';
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/core/session.dart';
import 'package:mindpulse/features/journal/journal_screen.dart';
import 'package:mindpulse/features/journal/voice_queue.dart';
import 'package:mindpulse/features/journal/voice_recorder.dart';
import 'package:mindpulse_api/api.dart';

import 'phase4_test.dart' as h;

/// The phone's queue, in memory (widget tests can't wait on real file I/O).
class MemoryVoiceStore extends VoiceNoteStore {
  final files = <String, List<int>>{};
  final notes = <String, PendingVoiceNote>{};
  bool full = false; // the phone's storage
  final _c = StreamController<void>.broadcast();
  @override
  Stream<void> get changes => _c.stream;
  @override
  Future<String> newRecordingPath(String id) async => '/mem/$id.m4a';
  @override
  Future<void> save(PendingVoiceNote n) async {
    if (full) throw const FileSystemException('No space left on device');
    notes[n.clientEntryId] = n;
    _c.add(null);
  }

  @override
  Future<List<PendingVoiceNote>> list(String? userId) async =>
      notes.values.where((n) => n.userId == userId && files.containsKey(n.path)).toList()..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
  @override
  Future<void> remove(String id) async {
    files.remove(notes.remove(id)?.path);
    _c.add(null);
  }

  @override
  Future<List<int>> readBytes(String path) async => files[path]!;
  @override
  Future<void> discardFile(String path) async => files.remove(path);
}

/// Writes a small "recording" when stopped, like the real recorder writes its .m4a.
class FakeRecorder implements VoiceRecorderBackend {
  FakeRecorder(this.store, {this.allowed = true});
  final MemoryVoiceStore store;
  final bool allowed;
  final _levels = StreamController<double>.broadcast();
  String? _path;
  @override
  Future<bool> hasPermission() async => allowed;
  @override
  Future<void> start(String path) async => _path = path;
  @override
  Future<void> pause() async {}
  @override
  Future<void> resume() async {}
  @override
  Future<void> stop() async => store.files[_path!] = [0, 0, 0, 0x18, ...utf8.encode('ftypM4A '), ...List.filled(64, 7)];
  @override
  Future<void> cancel() async => store.files.remove(_path);
  @override
  Stream<double> get levels => _levels.stream;
  void level(double v) => _levels.add(v);
  @override
  void dispose() {}
}

class FakePlayer implements LocalPlayer {
  final played = <String>[];
  @override
  Stream<bool> get playing => const Stream.empty();
  @override
  Stream<Duration> get position => const Stream.empty();
  @override
  Future<void> play(String path) async => played.add(path);
  @override
  Future<void> pause() async {}
  @override
  void dispose() {}
}

class _SignedIn extends SessionNotifier {
  @override
  Future<Me?> build() async => Me(id: 'u1', email: 'p@test.dev', role: 'patient', onboarded: true);
}

Map<String, dynamic> _entry(Map<String, String> f) => {
      'id': '00000000-0000-4000-8000-000000000001', 'type': 'voice', 'text': '', 'title': f['title'], 'mood': 'calm', 'feeling': int.tryParse(f['mood'] ?? ''),
      'hasAudio': true, 'audioStatus': 'ready', 'audioMime': 'audio/mp4', 'durationMs': int.parse(f['durationMs']!), 'waveform': null,
      'recordedAt': f['recordedAt'], 'clientEntryId': f['clientEntryId'], 'crisisFlag': false, 'createdAt': DateTime.now().toUtc().toIso8601String(),
    };

/// The text fields of a multipart upload.
Map<String, String> fields(http.Request r) {
  final body = latin1.decode(r.bodyBytes);
  return {for (final m in RegExp(r'name="([^"]+)"\r\n\r\n([^\r]*)\r\n').allMatches(body)) m[1]!: m[2]!};
}

void main() {
  setUpAll(() {
    final tables = <String, Map<String, dynamic>>{};
    for (final l in ['en', 'bn']) {
      tables[l] = jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>;
    }
    h.i18n = I18n.fromTables(tables);
  });

  Future<(MemoryVoiceStore, FakeRecorder, FakePlayer)> open(WidgetTester tester, h.FakeApi fake, {bool allowed = true, ThemeMode? themeMode}) async {
    final store = MemoryVoiceStore();
    final rec = FakeRecorder(store, allowed: allowed);
    final player = FakePlayer();
    fake.routes['GET /journal/settings'] = (_) => {'maxSeconds': 60};
    fake.routes['GET /journal'] ??= (_) => [];
    await h.pumpScreen(tester, fake, const JournalScreen(), themeMode: themeMode, overrides: [
      sessionProvider.overrideWith(_SignedIn.new),
      voiceNoteStoreProvider.overrideWithValue(store),
      voiceDepsProvider.overrideWithValue(VoiceDeps(recorder: () => rec, player: () => player, pauseMusic: (_) {})),
    ]);
    await tester.tap(find.text('Voice').first); // the new-entry choice (the list filter has one too)
    await tester.pumpAndSettle();
    return (store, rec, player);
  }

  Future<void> recordFor(WidgetTester tester, FakeRecorder rec, Duration d) async {
    await tester.tap(find.byIcon(Icons.mic_rounded));
    await tester.pump();
    await tester.pump();
    expect(find.text('Recording'), findsOneWidget);
    rec.level(0.6);
    await tester.pump(d);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(find.text('Listen before you save'), findsOneWidget);
  }

  testWidgets('record → listen → save: the recording is uploaded as a file with its details, never as text', (tester) async {
    final fake = h.FakeApi();
    final saved = <Map<String, dynamic>>[];
    fake.routes['GET /journal'] = (_) => saved;
    fake.routes['POST /journal/voice'] = (r) {
      saved.add(_entry(fields(r)));
      return {'entry': saved.last, 'riskLevel': 'none', 'supportEvent': null, 'support': null};
    };
    final (store, rec, player) = await open(tester, fake);
    expect(find.text("Voice notes are private and aren't checked by anyone. If you need help now, tap Get support at the top."), findsOneWidget);
    expect(find.byType(GetSupportButton), findsNothing); // it lives in the top bar of the screen around the recorder now

    await recordFor(tester, rec, const Duration(seconds: 2));
    await tester.tap(find.byTooltip('Play'));
    await tester.pump();
    expect(player.played, hasLength(1)); // the patient hears it before saving
    await tester.enterText(find.byType(TextField), 'Walk home');
    await tester.tap(find.text('🙂'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final req = fake.requests.lastWhere((r) => r.url.path.endsWith('/journal/voice'));
    expect(req.headers['content-type'], startsWith('multipart/form-data'));
    final f = fields(req);
    expect(f['title'], 'Walk home');
    expect(f['mood'], '4');
    expect(f['source'], 'mobile');
    expect(int.parse(f['durationMs']!), greaterThanOrEqualTo(1800));
    expect(f['sha256'], hasLength(64));
    expect(f.keys, isNot(contains('transcript')));
    expect(latin1.decode(req.bodyBytes), contains('filename="voice-note.m4a"'));

    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('Your voice note is saved. You can come back to it whenever you like.'), findsOneWidget);
    expect(store.notes, isEmpty); // removed from the phone only after the server said yes
    expect(find.text('Walk home'), findsOneWidget);
    expect(find.textContaining(RegExp('heard|transcri', caseSensitive: false)), findsNothing);
  });

  testWidgets('offline: kept on the phone, "Waiting to upload", then Try again uploads it once', (tester) async {
    final fake = h.FakeApi();
    var online = false;
    var uploads = 0;
    final saved = <Map<String, dynamic>>[];
    fake.routes['GET /journal'] = (_) => saved;
    fake.routes['POST /journal/voice'] = (r) {
      if (!online) return http.Response('', 503);
      uploads++;
      saved.add(_entry(fields(r)));
      return {'entry': saved.last, 'riskLevel': 'none', 'supportEvent': null, 'support': null};
    };
    final (store, rec, _) = await open(tester, fake);
    await recordFor(tester, rec, const Duration(seconds: 2));
    await tester.enterText(find.byType(TextField), 'Offline note');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text("Saved on this device, will upload when you're online."), findsOneWidget);
    expect(find.text('Waiting to upload'), findsOneWidget);
    expect(store.notes.values.single.attempts, 1);

    online = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(uploads, 1);
    expect(find.text('Waiting to upload'), findsNothing);
    expect(store.notes, isEmpty);
  });

  testWidgets('the phone is out of space: says so, keeps the recording, and Save works again', (tester) async {
    final fake = h.FakeApi();
    fake.routes['POST /journal/voice'] = (r) => {'entry': _entry(fields(r)), 'riskLevel': 'none', 'supportEvent': null, 'support': null};
    final (store, rec, _) = await open(tester, fake);
    await recordFor(tester, rec, const Duration(seconds: 2));
    store.full = true;
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('out of space'), findsOneWidget);
    expect(find.text('Saved.'), findsNothing);
    store.full = false;
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(fake.requests.where((r) => r.url.path.endsWith('/journal/voice')), hasLength(1));
    expect(find.textContaining('out of space'), findsNothing);
  });

  testWidgets('microphone refused: explains how to allow it and offers Write instead', (tester) async {
    await open(tester, h.FakeApi(), allowed: false);
    await tester.tap(find.byIcon(Icons.mic_rounded));
    await tester.pumpAndSettle();
    expect(find.textContaining("Allow it for MindPulse in your phone's Settings"), findsOneWidget);
    await tester.tap(find.text('Write instead'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text("Voice notes are private and aren't checked by anyone. If you need help now, tap Get support at the top."), findsNothing);
  });

  testWidgets('cancelling after more than 3 seconds asks first', (tester) async {
    final (store, rec, _) = await open(tester, h.FakeApi());
    await tester.tap(find.byIcon(Icons.mic_rounded));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Discard this recording?'), findsOneWidget);
    await tester.tap(find.text('Keep recording'));
    await tester.pumpAndSettle();
    expect(find.text('Recording'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(store.files, hasLength(1));
  });

  testWidgets('a comfort event brings a gentle support card (no redirect) that opens full support', (tester) async {
    final fake = h.FakeApi();
    fake.routes['GET /journal'] = (_) => [];
    fake.routes['POST /journal/text'] = (r) => {
          'entry': {'id': 'j1', 'type': 'text', 'text': 'hard day', 'mood': 'low', 'hasAudio': false, 'crisisFlag': false, 'createdAt': DateTime.now().toUtc().toIso8601String()},
          'riskLevel': 'concern',
          'supportEvent': {'id': 'ev1', 'trigger': 'high_daily_risk', 'level': 'comfort'},
          'support': null,
        };
    await h.pumpScreen(tester, fake, const JournalScreen(), overrides: [sessionProvider.overrideWith(_SignedIn.new)]);
    await tester.enterText(find.byType(TextField), 'hard day');
    await tester.pump();
    await tester.tap(find.text('Save entry'));
    await tester.pumpAndSettle();
    expect(find.text('Thank you for sharing how you feel'), findsOneWidget);
    expect(find.text('Talk to a Helpline'), findsOneWidget);
    expect(find.text('Open My Safe Box'), findsOneWidget);
    expect(find.text('Talk to the Companion'), findsOneWidget);
    await tester.ensureVisible(find.text('Get support now'));
    await tester.tap(find.text('Get support now'));
    await tester.pumpAndSettle();
    expect(find.text('SUPPORT ev1'), findsOneWidget);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('recording and review meet the accessibility guidelines (${mode.name})', (tester) async {
      final semantics = tester.ensureSemantics();
      final fake = h.FakeApi();
      final (_, rec, _) = await open(tester, fake, themeMode: mode);
      Future<void> check() async {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }

      await check(); // ready to record
      await tester.tap(find.byIcon(Icons.mic_rounded));
      await tester.pump();
      await tester.pump();
      rec.level(0.6);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Recording'), findsOneWidget);
      await check(); // recording: state shown as text and an icon
      await tester.tap(find.text('Stop'));
      await tester.pumpAndSettle();
      expect(find.text('Listen before you save'), findsOneWidget);
      await check(); // review
      semantics.dispose();
    });
  }

  group('queue rules', () {
    test('notes belong to the account that recorded them', () async {
      final s = MemoryVoiceStore();
      for (final (id, user) in [('a', 'u1'), ('b', 'u2')]) {
        s.files['/mem/$id.m4a'] = [1];
        await s.save(PendingVoiceNote(clientEntryId: id, userId: user, path: '/mem/$id.m4a', durationMs: 1000, recordedAt: DateTime(2026, 12, 16), sha256: 'x'));
      }
      expect((await s.list('u1')).map((n) => n.clientEntryId), ['a']);
      expect(await s.list(null), isEmpty);
    });

    test('growing waits, and only passing errors are retried', () {
      expect([1, 2, 3].map((a) => backoff(a).inSeconds), [5, 15, 45]);
      expect(backoff(30), const Duration(minutes: 10));
      for (final s in [0, 401, 408, 422, 429, 500]) {
        expect(isRetryable(s), isTrue, reason: '$s');
      }
      for (final s in [400, 410, 413, 415]) {
        expect(isRetryable(s), isFalse, reason: '$s');
      }
    });

    test('a saved note survives a restart of the app (JSON round trip)', () {
      final n = PendingVoiceNote(clientEntryId: 'a', userId: 'u1', path: '/p/a.m4a', durationMs: 4200, recordedAt: DateTime.utc(2026, 12, 16, 10), sha256: 'ab', title: 'T', mood: 2, waveform: const [0.1, 0.5]);
      final back = PendingVoiceNote.fromJson(jsonDecode(jsonEncode(n.toJson())) as Map<String, dynamic>);
      expect(back.toJson(), n.toJson());
    });

    test('the checksum is a plain SHA-256 of the file', () async {
      expect(await sha256Hex(const []), 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855');
    });

    test('about 60 peaks between 0 and 1', () {
      final p = downsamplePeaks(List.generate(600, (i) => (i % 10) / 9));
      expect(p, hasLength(60));
      expect(p.every((x) => x >= 0 && x <= 1), isTrue);
    });
  });
}
