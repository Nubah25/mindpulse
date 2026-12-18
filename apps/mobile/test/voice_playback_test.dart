import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mindpulse/core/support_button.dart';
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/features/journal/journal_audio.dart';
import 'package:mindpulse/features/journal/journal_screen.dart';
import 'package:mindpulse/features/journal/voice_recorder.dart';
import 'package:mindpulse/features/settings/settings_screen.dart' show shareFileProvider;

import 'phase4_test.dart' as h;

class FakeBackend implements JournalAudioBackend {
  final calls = <String>[];
  final _playing = StreamController<bool>.broadcast();
  final _pos = StreamController<Duration>.broadcast();
  final _dur = StreamController<Duration>.broadcast();
  final _done = StreamController<void>.broadcast();
  final _err = StreamController<String>.broadcast();
  @override
  Future<void> playFile(String path) async {
    calls.add('file $path');
    _playing.add(true);
  }

  @override
  Future<void> playUrl(String url) async {
    calls.add('url $url');
    _playing.add(true);
    _dur.add(Duration.zero); // like a browser recording with no duration in its header
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    _playing.add(false);
  }

  @override
  Future<void> resume() async {
    calls.add('resume');
    _playing.add(true);
  }

  @override
  Future<void> seek(Duration d) async => calls.add('seek ${d.inSeconds}');
  @override
  Future<void> setRate(double r) async => calls.add('rate $r');
  @override
  Future<void> stop() async => calls.add('stop');
  void at(Duration d) => _pos.add(d);
  void fail() => _err.add('403');
  @override
  Stream<bool> get playing => _playing.stream;
  @override
  Stream<Duration> get position => _pos.stream;
  @override
  Stream<Duration> get duration => _dur.stream;
  @override
  Stream<void> get completed => _done.stream;
  @override
  Stream<String> get errors => _err.stream;
  @override
  void dispose() => calls.add('dispose');
}

class MemoryCache extends JournalAudioCache {
  final files = <String, String>{};
  final removed = <String>[];
  @override
  Future<String?> pathFor(String entryId) async => files[entryId];
  @override
  Future<void> store(String entryId, String url, String mimeType) async {}
  @override
  Future<void> remove(String entryId) async => removed.add(entryId);
  @override
  Future<void> clear() async => files.clear();
}

Map<String, dynamic> voice(String id, String title, {int? feeling, String status = 'ready'}) => {
      'id': id, 'type': 'voice', 'text': '', 'title': title, 'mood': 'okay', 'feeling': feeling, 'hasAudio': status == 'ready', 'audioStatus': status,
      'audioMime': 'audio/mp4', 'durationMs': 3000, 'waveform': [0.2, 0.8, 0.4], 'recordedAt': DateTime.now().toUtc().toIso8601String(),
      'clientEntryId': null, 'crisisFlag': false, 'createdAt': DateTime.now().toUtc().toIso8601String(),
    };

const a = '00000000-0000-4000-8000-00000000000a';
const b = '00000000-0000-4000-8000-00000000000b';

void main() {
  setUpAll(() {
    final tables = <String, Map<String, dynamic>>{};
    for (final l in ['en', 'bn']) {
      tables[l] = jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>;
    }
    h.i18n = I18n.fromTables(tables);
  });

  Future<(FakeBackend, MemoryCache, List<String>)> open(WidgetTester tester, h.FakeApi fake, {List<Map<String, dynamic>>? entries, ThemeMode? themeMode}) async {
    final backend = FakeBackend();
    final cache = MemoryCache();
    final shared = <String>[];
    var links = 0;
    final list = entries ?? [voice(a, 'Morning walk'), voice(b, 'After class', feeling: 2)];
    fake.routes['GET /journal'] = (_) => list;
    fake.routes['GET /journal/$a/audio-url'] = (r) => {'url': 'https://x/api/v1/journal-audio/tok${++links}', 'mimeType': 'audio/mp4', 'expiresAt': '2026-12-16T12:00:00Z'};
    fake.routes['GET /journal/$b/audio-url'] = (r) => {'url': 'https://x/api/v1/journal-audio/b${++links}', 'mimeType': 'audio/mp4', 'expiresAt': '2026-12-16T12:00:00Z'};
    await h.pumpScreen(tester, fake, const JournalScreen(), themeMode: themeMode, overrides: [
      journalAudioBackendProvider.overrideWithValue(() => backend),
      journalAudioCacheProvider.overrideWithValue(cache),
      voiceDepsProvider.overrideWithValue(VoiceDeps(recorder: () => throw UnimplementedError(), player: () => throw UnimplementedError(), pauseMusic: (_) {})),
      shareFileProvider.overrideWithValue((bytes, name, mime) async => shared.add('$name $mime')),
    ]);
    return (backend, cache, shared);
  }

  testWidgets('voice notes play in the list, one at a time; the link is asked for only when play is pressed', (tester) async {
    final fake = h.FakeApi();
    final (backend, _, _) = await open(tester, fake);
    expect(fake.requests.where((r) => r.url.path.contains('audio-url')), isEmpty);
    expect(find.text('Morning walk'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget); // grouped by day

    await tester.tap(find.byTooltip('Play Morning walk'));
    await tester.pumpAndSettle();
    expect(backend.calls, contains('url https://x/api/v1/journal-audio/tok1'));
    expect(find.byTooltip('Pause Morning walk'), findsOneWidget);

    await tester.tap(find.byTooltip('Play After class'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Pause After class'), findsOneWidget);
    expect(find.byTooltip('Play Morning walk'), findsOneWidget); // the first stopped
    expect(backend.calls.where((c) => c == 'rate 1.0'), hasLength(2)); // each new note starts at 1×
  });

  testWidgets('an expired link is renewed and playback continues from the same place; the saved length is used', (tester) async {
    final fake = h.FakeApi();
    final (backend, _, _) = await open(tester, fake);
    await tester.tap(find.byTooltip('Play Morning walk'));
    await tester.pumpAndSettle();
    expect(find.textContaining('0:03'), findsWidgets); // the player said 0, the saved 3 s shows
    backend.at(const Duration(seconds: 2));
    await tester.pump();
    backend.fail();
    await tester.pumpAndSettle();
    expect(backend.calls, containsAllInOrder(['url https://x/api/v1/journal-audio/tok1', 'url https://x/api/v1/journal-audio/tok2', 'seek 2']));
    expect(find.text("This recording couldn't play right now."), findsNothing);
  });

  testWidgets('a played note replays from the phone without asking the server', (tester) async {
    final fake = h.FakeApi();
    final (backend, cache, _) = await open(tester, fake);
    cache.files[a] = '/cache/$a.m4a';
    await tester.tap(find.byTooltip('Play Morning walk'));
    await tester.pumpAndSettle();
    expect(backend.calls, contains('file /cache/$a.m4a'));
    expect(fake.requests.where((r) => r.url.path.contains('audio-url')), isEmpty);
  });

  testWidgets('when a note can\'t play: a clear message and Try again', (tester) async {
    final fake = h.FakeApi();
    final (_, _, _) = await open(tester, fake);
    fake.routes['GET /journal/$a/audio-url'] = (_) => http.Response('{"error":{"code":"no_audio","message":"gone"}}', 404);
    await tester.tap(find.byTooltip('Play Morning walk'));
    await tester.pumpAndSettle();
    expect(find.text("This recording couldn't play right now."), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('filters and Show more ask the server for the right page', (tester) async {
    final fake = h.FakeApi();
    final many = [for (var i = 0; i < 20; i++) voice('00000000-0000-4000-8000-0000000001${i.toString().padLeft(2, '0')}', 'Note $i')];
    await open(tester, fake, entries: many);
    await tester.tap(find.text('Voice').last); // the list filter
    await tester.pumpAndSettle();
    expect(fake.requests.last.url.queryParameters['type'], 'voice');
    await tester.ensureVisible(find.text('Show more'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show more'));
    await tester.pumpAndSettle();
    expect(fake.requests.last.url.queryParameters['cursor'], many.last['id']);
  });

  testWidgets('the opened note: full player, speed, rename and mood change only what was changed, download, delete', (tester) async {
    final fake = h.FakeApi();
    final (backend, cache, shared) = await open(tester, fake);
    final patches = <Map<String, dynamic>>[];
    fake.routes['PATCH /journal/$a'] = (r) {
      final body = jsonDecode(r.body) as Map<String, dynamic>;
      patches.add(body);
      return {...voice(a, body['title'] as String? ?? 'Morning walk'), if (body.containsKey('mood')) 'feeling': body['mood']};
    };
    var deleted = false;
    fake.routes['DELETE /journal/$a'] = (_) {
      deleted = true;
      return http.Response('', 204);
    };

    await tester.tap(find.text('Morning walk'));
    await tester.pumpAndSettle();
    expect(find.byType(Slider), findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.byType(GetSupportButton)), findsOneWidget);
    await tester.tap(find.byTooltip('Play Morning walk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1.5×'));
    await tester.pumpAndSettle();
    expect(backend.calls.last, 'rate 1.5');
    backend.at(const Duration(seconds: 2));
    await tester.pump();
    await tester.tap(find.byTooltip('Back 10 seconds'));
    await tester.pump();
    expect(backend.calls.last, 'seek 0');

    await tester.enterText(find.byType(TextField), 'Evening walk');
    await tester.tap(find.text('Save title'));
    await tester.pumpAndSettle();
    expect(patches.last, {'title': 'Evening walk'}); // the mood is left alone
    await tester.tap(find.text('😊'));
    await tester.pumpAndSettle();
    expect(patches.last, {'mood': 5});

    fake.routes['GET /journal/$a/audio-url'] = (_) => {'url': 'http://test/api/v1/journal-audio/orig?download=1', 'mimeType': 'audio/mp4', 'expiresAt': '2026-12-16T12:00:00Z'};
    fake.routes['GET /journal-audio/orig'] = (_) => http.Response.bytes([0, 0, 0, 24], 200, headers: {'content-disposition': 'attachment; filename="voice-note-2026-12-16.m4a"'});
    await tester.tap(find.text('Download original'));
    await tester.pumpAndSettle();
    expect(fake.requests.any((r) => r.url.queryParameters['variant'] == 'original'), isTrue);
    expect(shared, ['voice-note-2026-12-16.m4a audio/mp4']); // the original, to save or send

    await tester.tap(find.text('Delete recording'));
    await tester.pumpAndSettle();
    expect(find.text("Delete this recording? This can't be undone."), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(deleted, isTrue);
    expect(cache.removed, [a]); // its cached copy goes too
    expect(find.byType(Slider), findsNothing); // back to the list
  });

  testWidgets('an older entry without audio shows its words and says why', (tester) async {
    final old = voice(a, 'Old one', status: 'missing')..['text'] = 'words from before';
    await open(tester, h.FakeApi(), entries: [old]);
    expect(find.text("Audio wasn't kept for this older entry"), findsOneWidget);
    expect(find.text('“words from before”'), findsOneWidget);
    expect(find.byTooltip('Play Old one'), findsNothing);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('the voice list and the opened note meet the accessibility guidelines (${mode.name})', (tester) async {
      final semantics = tester.ensureSemantics();
      final fake = h.FakeApi();
      await open(tester, fake, themeMode: mode);
      Future<void> check() async {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }

      await check();
      await tester.tap(find.text('Morning walk'));
      await tester.pumpAndSettle();
      expect(find.byType(Slider), findsOneWidget);
      await check();
      semantics.dispose();
    });
  }
}
