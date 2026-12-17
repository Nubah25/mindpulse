// Music: the play queue, the mood mix, favourites, the support-first gate, playlists (reorder / remove /
// undo), the mini-player and "how do you feel now?". Audio is a fake — no platform player in tests.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/features/music/music_api.dart';
import 'package:mindpulse/features/music/music_screen.dart';
import 'package:mindpulse/features/music/player.dart';

import 'phase4_test.dart' as h;

class FakeAudio implements AudioBackend {
  final played = <String>[];
  final _pos = StreamController<Duration>.broadcast();
  final _dur = StreamController<Duration>.broadcast();
  final _done = StreamController<void>.broadcast();
  final _err = StreamController<String>.broadcast();
  bool paused = false;
  double volume = 1;
  @override
  Future<void> playAsset(String path) async => played.add('asset:$path');
  @override
  Future<void> playUrl(String url, {Duration? at}) async => played.add(at == null ? url : '$url@${at.inSeconds}');
  @override
  Future<void> pause() async => paused = true;
  @override
  Future<void> resume() async => paused = false;
  @override
  Future<void> stop() async => played.add('stop');
  @override
  Future<void> seek(Duration d) async {}
  @override
  Future<void> setVolume(double v) async => volume = v;
  @override
  Stream<Duration> get position => _pos.stream;
  @override
  Stream<Duration> get duration => _dur.stream;
  @override
  Stream<void> get completed => _done.stream;
  @override
  Stream<String> get errors => _err.stream;
  final _playing = StreamController<bool>.broadcast();
  final _noisy = StreamController<void>.broadcast();
  @override
  Stream<bool> get playingChanges => _playing.stream;
  @override
  Stream<void> get becomingNoisy => _noisy.stream;
  void at(Duration d) => _pos.add(d);
  void phonePaused() => _playing.add(false);
  void unplugged() => _noisy.add(null);
  void finish() => _done.add(null);
  void fail() => _err.add('boom');
}

class _Bangla extends LocaleNotifier {
  @override
  String build() => 'bn';
}

Map<String, dynamic> track(String id, {String source = 'bundled', int energy = 1, bool favourite = false, String? title}) => {
      'id': id, 'source': source, 'externalId': source == 'youtube' ? 'abcdefghijk' : id, 'title': title ?? 'Song $id', 'artist': 'MindPulse',
      'durationSec': 80, 'artworkUrl': null, 'streamUrl': source == 'youtube' ? null : '/music/$id.mp3', 'licence': 'CC0 1.0 (public domain)',
      'pageUrl': null, 'moodTags': ['low'], 'energy': energy, 'instrumental': true, 'favourite': favourite, 'opinion': null,
    };

/// Music routes on top of the shared fake API.
h.FakeApi musicApi({String? supportEventId, bool emptyLibrary = false, List<Map<String, dynamic>>? recent}) {
  final f = h.FakeApi();
  f.routes['GET /music/moods'] = (_) => {
        'moods': [for (final m in musicMoods) {'key': m, 'emoji': moodEmoji[m], 'instrumental': m == 'anxious' || m == 'tired'}],
        'suggested': 'low', 'suggestedFrom': 'last_pick', 'catalogue': 'bundled',
      };
  f.routes['GET /music/mix'] = (r) => {
        'mood': r.url.queryParameters['mood'], 'instrumental': false, 'source': 'fallback',
        'tracks': supportEventId != null ? [] : [track('t1'), track('t2', energy: 3), track('t3', energy: 3)],
        'support': supportEventId == null ? null : {'supportEventId': supportEventId},
      };
  f.routes['GET /music/favorites'] = (_) => [track('t1', favourite: true), track('yt', source: 'youtube', favourite: true, title: 'A YouTube song')];
  f.routes['POST /music/favorites'] = (_) => {'trackId': 't2', 'favourite': true};
  f.routes['POST /music/sessions'] = (_) => {'id': 's1', 'mood': 'low'};
  f.routes['PATCH /music/sessions/s1'] = (_) => {'id': 's1'};
  f.routes['GET /music/playlists'] = (r) => {
        'playlists': [{'id': 'p1', 'name': 'Evening', 'mood': null, 'coverEmoji': '🌆', 'trackCount': 3, 'hasSong': r.url.queryParameters['ref'] == 'local:t1'}],
        'starters': [{'key': 'calm-down', 'name': 'Calm down', 'nameBn': 'শান্ত হোন', 'coverEmoji': '🌊', 'mood': 'anxious', 'tracks': [track('t1')]}],
      };
  f.routes['GET /music/playlists/p1'] = (_) => {'id': 'p1', 'name': 'Evening', 'mood': null, 'coverEmoji': '🌆', 'trackCount': 3, 'tracks': [track('a', title: 'Alpha'), track('b', title: 'Bravo'), track('c', title: 'Charlie')]};
  f.routes['PUT /music/playlists/p1/order'] = (_) => null;
  f.routes['DELETE /music/playlists/p1/items/b'] = (_) => null;
  f.routes['POST /music/playlists/p1/items'] = (_) => {'trackId': 'b', 'added': true};
  f.routes['GET /music/insights'] = (_) => {'insight': null, 'sessions': 0};
  // Phase 4: My Library, Recently Played, one-row moves, delete with Undo.
  final lib = emptyLibrary ? <Map<String, dynamic>>[] : [track('t1', favourite: true), track('yt', source: 'youtube', favourite: true, title: 'A YouTube song'), {...track('gone', title: 'Old song'), 'available': false}];
  f.routes['GET /music/library'] = (r) {
    final q = (r.url.queryParameters['q'] ?? '').toLowerCase();
    final items = [for (final x in lib) if ((x['title'] as String).toLowerCase().contains(q)) x];
    final limit = int.parse(r.url.queryParameters['limit'] ?? '50');
    return {'items': items.take(limit).toList(), 'nextCursor': null, 'partial': false, 'total': items.length};
  };
  f.routes['PUT /music/library/local%3At1'] = (_) => {'favourite': true};
  f.routes['DELETE /music/library/local%3At1'] = (_) => null;
  f.routes['DELETE /music/library/local%3Agone'] = (_) => null;
  f.routes['GET /music/recent'] = (_) => {'items': recent ?? [], 'nextCursor': null, 'partial': false};
  f.routes['POST /music/recent'] = (_) => {'ref': 'local:t0'};
  f.routes['DELETE /music/recent'] = (_) => null;
  for (final id in ['a', 'b', 'c']) {
    f.routes['PATCH /music/playlists/p1/items/$id/position'] = (_) => null;
  }
  f.routes['DELETE /music/playlists/p1'] = (_) => null;
  f.routes['POST /music/playlists/p1/restore'] = (_) => {'id': 'p1'};
  return f;
}

Future<FakeAudio> pumpMusic(WidgetTester tester, h.FakeApi api, Widget screen, {Size size = const Size(420, 900), ThemeMode? themeMode, List<RouteBase> routes = const [], bool bangla = false}) async {
  final audio = FakeAudio();
  await h.pumpScreen(tester, api, Column(children: [Expanded(child: screen), const MiniPlayer()]),
      size: size, themeMode: themeMode, routes: routes, overrides: [audioBackendProvider.overrideWithValue(audio), if (bangla) localeProvider.overrideWith(_Bangla.new)]);
  return audio;
}

List<Track> tracks(int n) => [for (var i = 0; i < n; i++) Track.fromJson(track('t$i'))];

void main() {
  setUpAll(() {
    final tables = <String, Map<String, dynamic>>{};
    for (final l in ['en', 'bn']) {
      tables[l] = jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>;
    }
    h.i18n = I18n.fromTables(tables);
  });

  group('queue', () {
    test('only playable tracks are queued; next / previous; end stops unless repeat', () {
      final list = [...tracks(3), Track.fromJson(track('yt', source: 'youtube'))];
      var q = Queue.create(list, startId: 't1')!;
      expect(q.tracks.map((t) => t.id), ['t0', 't1', 't2']);
      expect(q.current.id, 't1');
      q = q.next()!;
      expect(q.current.id, 't2');
      expect(q.next(), isNull);
      expect(q.copy(repeat: Repeat.all).next()!.current.id, 't0');
      expect(q.prev().current.id, 't1');
      expect(Queue.create([Track.fromJson(track('yt', source: 'youtube'))]), isNull);
    });

    test('repeat one replays on end but a skip moves on; shuffle keeps the current track', () {
      final q = Queue.create(tracks(3))!.copy(repeat: Repeat.one);
      expect(q.next(auto: true)!.current.id, 't0');
      expect(q.next()!.current.id, 't1');
      final s = Queue.create(tracks(5), startId: 't2')!.toggleShuffle(Random(1));
      expect(s.current.id, 't2');
      expect(s.order.toSet().length, 5);
      expect(s.toggleShuffle().order, [0, 1, 2, 3, 4]);
    });

    test('a failed track is skipped; all failing stops', () {
      final q = Queue.create(tracks(3))!;
      expect(q.skipFailed({'t1'})!.current.id, 't2');
      expect(q.copy(repeat: Repeat.all).skipFailed({'t0', 't1', 't2'}), isNull);
    });

    test('bundled tracks play from the app (offline); others stream', () {
      expect(Track.fromJson(track('soft-morning')).assetPath, 'music/soft-morning.mp3');
      expect(Track.fromJson({...track('j'), 'source': 'jamendo', 'streamUrl': 'https://x/y.mp3'}).assetPath, isNull);
    });
  });

  testWidgets('?mood=tired (a Weekly Progress next step) opens the wind-down mix instead of the last pick', (tester) async {
    final api = musicApi();
    await pumpMusic(tester, api, const MusicScreen(initialMood: 'tired'));
    expect(find.text('Your last pick'), findsNothing);
    expect(api.requests.any((r) => r.url.path.endsWith('/music/mix') && r.url.queryParameters['mood'] == 'tired'), isTrue);
  });

  testWidgets('For you: suggested mood from the last pick, play all starts a session, the mini-player follows the queue', (tester) async {
    final api = musicApi();
    final audio = await pumpMusic(tester, api, const MusicScreen());
    expect(find.text('Your last pick'), findsOneWidget);
    expect(find.text('Song t1'), findsOneWidget);
    expect(api.requests.any((r) => r.url.path.endsWith('/music/mix') && r.url.queryParameters['mood'] == 'low'), isTrue);

    await tester.tap(find.text('Play all'));
    await tester.pumpAndSettle();
    expect(audio.played, ['asset:music/t1.mp3']);
    expect(api.lastBody('POST', '/music/sessions'), {'mood': 'low', 'fallback': true});
    expect(find.bySemanticsLabel(RegExp('Open the player')), findsOneWidget);

    await tester.tap(find.byTooltip('Next song'));
    await tester.pump();
    expect(audio.played.last, 'asset:music/t2.mp3');
    // A track that can't load is skipped, with a gentle note.
    audio.fail();
    await tester.pump();
    expect(audio.played.last, 'asset:music/t3.mp3');
    expect(find.text('This song is currently unavailable.'), findsOneWidget);
  });

  testWidgets('the queue ending asks "how do you feel now?" and saves the answer', (tester) async {
    final api = musicApi();
    final audio = await pumpMusic(tester, api, const MusicScreen());
    await tester.tap(find.text('Play all'));
    await tester.pumpAndSettle();
    // Pretend they listened for a minute (the position stream drives the listening clock).
    final c = tester.element(find.byType(MiniPlayer));
    final container = ProviderScope.containerOf(c);
    for (var i = 0; i < 3; i++) {
      audio.finish();
      await tester.pump();
    }
    // Under 20 s of listening: no question.
    expect(find.text('How do you feel now?'), findsNothing);

    container.read(musicPlayerProvider.notifier).play(tracks(1), mood: 'anxious');
    await tester.pump();
    for (var s = 0; s <= 25; s++) {
      audio._pos.add(Duration(seconds: s));
      await tester.pump();
    }
    audio.finish();
    await tester.pumpAndSettle();
    expect(find.text('How do you feel now?'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(FeelNowCard), matching: find.textContaining('Okay')));
    await tester.pumpAndSettle();
    expect(api.lastBody('PATCH', '/music/sessions/s1'), {'moodAfter': 'neutral'});
    expect(find.text('How do you feel now?'), findsNothing);
  });

  testWidgets('favourite a song sends it to the server', (tester) async {
    final api = musicApi();
    await pumpMusic(tester, api, const MusicScreen());
    await tester.ensureVisible(find.byTooltip('Add Song t2 to favourites'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add Song t2 to favourites'));
    await tester.pumpAndSettle();
    expect(api.lastBody('POST', '/music/favorites'), {'trackId': 't2'});
  });

  testWidgets('safety first: with an emergency pending, the mix shows support instead of music', (tester) async {
    await pumpMusic(tester, musicApi(supportEventId: 'ev1'), const MusicScreen());
    expect(find.text("Let's make sure you're safe first"), findsOneWidget);
    expect(find.text('Play all'), findsNothing);
    await tester.tap(find.text('Open support'));
    await tester.pumpAndSettle();
    expect(find.text('SUPPORT ev1'), findsOneWidget);
  });

  testWidgets('My Library songs: YouTube songs are labelled and kept out of the queue; gone songs are greyed', (tester) async {
    final api = musicApi();
    final audio = await pumpMusic(tester, api, const MusicScreen(initialTab: 1));
    expect(find.text('A YouTube song'), findsOneWidget);
    expect(find.textContaining('Plays on YouTube'), findsOneWidget);
    expect(find.text('Old song'), findsOneWidget);
    expect(find.textContaining('Unavailable'), findsOneWidget);
    await tester.tap(find.text('Play all'));
    await tester.pumpAndSettle();
    expect(audio.played, ['asset:music/t1.mp3']);
  });

  testWidgets('My Library: removing a song gives a 10-second Undo that saves it again', (tester) async {
    final api = musicApi();
    await pumpMusic(tester, api, const MusicScreen(initialTab: 1));
    await tester.tap(find.byTooltip('Remove Song t1 from favourites'));
    await tester.pumpAndSettle();
    expect(api.requests.any((r) => r.method == 'DELETE' && r.url.path.endsWith('/music/library/local%3At1')), isTrue);
    expect(find.text('Song t1'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(api.requests.any((r) => r.method == 'PUT' && r.url.path.endsWith('/music/library/local%3At1')), isTrue);
    expect(find.text('Song t1'), findsOneWidget);
    // Unavailable songs are only removed when asked.
    await tester.tap(find.bySemanticsLabel(RegExp('Remove.*Old song')));
    await tester.pumpAndSettle();
    expect(api.requests.any((r) => r.method == 'DELETE' && r.url.path.endsWith('/music/library/local%3Agone')), isTrue);
  });

  testWidgets('My Library: the filter and A–Z sort go to the server', (tester) async {
    final api = musicApi();
    await pumpMusic(tester, api, const MusicScreen(initialTab: 1));
    await tester.enterText(find.widgetWithText(TextField, 'Filter your songs'), 'youtube');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(api.requests.last.url.queryParameters['q'], 'youtube');
    expect(find.text('Song t1'), findsNothing);
    expect(find.text('A YouTube song'), findsOneWidget);
    await tester.tap(find.text('A–Z'));
    await tester.pumpAndSettle();
    expect(api.requests.lastWhere((r) => r.url.path.endsWith('/music/library')).url.queryParameters['sort'], 'az');
  });

  testWidgets('My Library: empty, with a Find music button back to Home', (tester) async {
    await pumpMusic(tester, musicApi(emptyLibrary: true), const MusicScreen(initialTab: 1));
    expect(find.text('Songs you save will appear here.'), findsOneWidget);
    await tester.tap(find.text('Find music'));
    await tester.pumpAndSettle();
    expect(find.text('Your last pick'), findsOneWidget);
  });

  testWidgets('Recently Played: shown on Home with Continue listening, and cleared after a confirm', (tester) async {
    final api = musicApi(recent: [{...track('r1', title: 'Rain walk'), 'playedAt': '2026-12-17T10:00:00Z'}]);
    await pumpMusic(tester, api, const MusicScreen());
    expect(find.text('Continue listening'), findsOneWidget);
    expect(find.text('Rain walk'), findsWidgets);
    await pumpMusic(tester, api, const MusicScreen(initialTab: 3));
    await tester.tap(find.text('Clear history').first);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Clear history')));
    await tester.pumpAndSettle();
    expect(api.requests.any((r) => r.method == 'DELETE' && r.url.path.endsWith('/music/recent')), isTrue);
  });

  testWidgets('a song counts as played after 30 seconds (half of a short song), once', (tester) async {
    final api = musicApi();
    final audio = await pumpMusic(tester, api, const MusicScreen());
    final container = ProviderScope.containerOf(tester.element(find.byType(MiniPlayer)));
    container.read(musicPlayerProvider.notifier).play(tracks(1)); // 80 s long → needs 30 s
    await tester.pump();
    for (var s = 0; s <= 29; s++) {
      audio._pos.add(Duration(seconds: s));
      await tester.pump();
    }
    expect(api.requests.where((r) => r.method == 'POST' && r.url.path.endsWith('/music/recent')), isEmpty);
    for (var s = 30; s <= 40; s++) {
      audio._pos.add(Duration(seconds: s));
      await tester.pump();
    }
    expect(api.requests.where((r) => r.method == 'POST' && r.url.path.endsWith('/music/recent')).length, 1);
    expect(api.lastBody('POST', '/music/recent'), {'ref': 'local:t0'});
  });

  testWidgets('add to playlist: New playlist first, suggestions, and ✓ on playlists that have the song', (tester) async {
    final api = musicApi();
    await pumpMusic(tester, api, Material(child: TrackMenu(track: Track.fromJson(track('t1')))));
    await tester.pumpAndSettle();
    expect(find.text('My Favorites'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Evening, already has this song')), findsOneWidget);
    await tester.tap(find.textContaining('Evening'));
    await tester.pumpAndSettle();
    expect(find.text('Already in Evening.'), findsOneWidget);
    expect(api.requests.where((r) => r.method == 'POST' && r.url.path.endsWith('/items')), isEmpty);
  });

  testWidgets('playlist: reorder with ↑, remove with Undo — each saved on the server', (tester) async {
    final api = musicApi();
    await pumpMusic(tester, api, const PlaylistScreen(id: 'p1'));
    expect(find.text('Alpha'), findsOneWidget);
    await tester.tap(find.text('Reorder'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Move Bravo up'));
    await tester.pumpAndSettle();
    // One move changes one row.
    expect(api.lastBody('PATCH', '/music/playlists/p1/items/b/position'), {'index': 0});
    expect(api.requests.where((r) => r.method == 'PUT'), isEmpty);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Remove Bravo'));
    await tester.pumpAndSettle();
    expect(api.requests.any((r) => r.method == 'DELETE' && r.url.path.endsWith('/music/playlists/p1/items/b')), isTrue);
    expect(find.text('Bravo'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(api.lastBody('POST', '/music/playlists/p1/items'), {'trackId': 'b'});
    expect(api.lastBody('PATCH', '/music/playlists/p1/items/b/position'), {'index': 0});
  });

  testWidgets('playlist: delete asks first and offers Undo', (tester) async {
    final api = musicApi();
    await pumpMusic(tester, api, const PlaylistScreen(id: 'p1'), routes: [GoRoute(path: '/music', builder: (_, __) => const Scaffold(body: Text('MUSIC')))]);
    await tester.tap(find.text('Delete playlist'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Its songs stay in My Library'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Delete')));
    await tester.pumpAndSettle();
    expect(api.requests.any((r) => r.method == 'DELETE' && r.url.path.endsWith('/music/playlists/p1')), isTrue);
    expect(find.text('MUSIC'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(api.requests.any((r) => r.method == 'POST' && r.url.path.endsWith('/music/playlists/p1/restore')), isTrue);
  });

  for (final size in const [Size(320, 568), Size(360, 740)]) {
    for (final scale in const [1.0, 1.3, 2.0]) {
      for (final tab in const [0, 1, 2, 3]) {
        testWidgets('music tab $tab fits ${size.width.toInt()} px at ${(scale * 100).round()}% text', (tester) async {
          final audio = await pumpMusic(tester, musicApi(), MediaQuery.withClampedTextScaling(minScaleFactor: scale, maxScaleFactor: scale, child: MusicScreen(initialTab: tab)), size: size);
          expect(tester.takeException(), isNull);
          expect(audio.played, isEmpty);
        });
      }
      testWidgets('playlist + mini-player fit ${size.width.toInt()} px at ${(scale * 100).round()}% text', (tester) async {
        await pumpMusic(tester, musicApi(), MediaQuery.withClampedTextScaling(minScaleFactor: scale, maxScaleFactor: scale, child: const PlaylistScreen(id: 'p1')), size: size);
        await tester.tap(find.text('Play all'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  // Phase 5: long lists, unavailable songs in a playlist, screen readers, Bangla.
  testWidgets('a playlist of 500 songs builds only the rows near the screen, and scrolls to the end', (tester) async {
    final api = musicApi();
    api.routes['GET /music/playlists/p1'] = (_) => {'id': 'p1', 'name': 'Evening', 'mood': null, 'coverEmoji': null, 'trackCount': 500, 'tracks': [for (var i = 0; i < 500; i++) track('s$i')]};
    await pumpMusic(tester, api, const PlaylistScreen(id: 'p1'));
    expect(find.byType(TrackRow, skipOffstage: false).evaluate().length, lessThan(40));
    await tester.scrollUntilVisible(find.text('Song s499'), 4000, scrollable: find.byType(Scrollable).first, maxScrolls: 100);
    expect(find.text('Song s499'), findsOneWidget);
    expect(find.byType(TrackRow, skipOffstage: false).evaluate().length, lessThan(40));
  });

  testWidgets('My Library loads 50 at a time and keeps going without repeats', (tester) async {
    final api = musicApi();
    api.routes['GET /music/library'] = (r) {
      final from = int.parse(r.url.queryParameters['cursor'] ?? '0');
      final limit = int.parse(r.url.queryParameters['limit'] ?? '50');
      return {'items': [for (var i = from; i < min(from + limit, 120); i++) track('s$i', favourite: true)], 'nextCursor': from + limit < 120 ? '${from + limit}' : null, 'partial': false, 'total': 120};
    };
    await pumpMusic(tester, api, const MusicScreen(initialTab: 1));
    List<String?> cursors() => [for (final r in api.requests) if (r.url.path.endsWith('/music/library') && r.url.queryParameters['limit'] == '50') r.url.queryParameters['cursor']];
    expect(cursors().length, 1);
    final list = find.descendant(of: find.byType(SongsView), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('Song s119'), 1500, scrollable: list, maxScrolls: 60);
    expect(cursors(), [null, '50', '100']);
    expect(find.byType(TrackRow, skipOffstage: false).evaluate().length, lessThan(40));
  });

  testWidgets('a song that is gone is greyed out in its playlist, skipped by Play all, and can be removed', (tester) async {
    final api = musicApi();
    api.routes['GET /music/playlists/p1'] = (_) => {'id': 'p1', 'name': 'Evening', 'mood': null, 'coverEmoji': null, 'trackCount': 2, 'tracks': [{...track('b', title: 'Bravo'), 'available': false}, track('a', title: 'Alpha')]};
    final audio = await pumpMusic(tester, api, const PlaylistScreen(id: 'p1'));
    expect(find.byType(UnavailableRow), findsOneWidget);
    expect(find.textContaining('Unavailable'), findsOneWidget);
    await tester.tap(find.text('Play all'));
    await tester.pumpAndSettle();
    expect(audio.played, ['asset:music/a.mp3']);
    await tester.tap(find.byTooltip('Remove Bravo'));
    await tester.pumpAndSettle();
    expect(api.requests.any((r) => r.method == 'DELETE' && r.url.path.endsWith('/music/playlists/p1/items/b')), isTrue);
  });

  testWidgets('a screen reader can start a song from the Recently Played row', (tester) async {
    final semantics = tester.ensureSemantics();
    final audio = await pumpMusic(tester, musicApi(recent: [track('r1', title: 'Rain walk')]), const MusicScreen(), size: const Size(420, 3000));
    tester.semantics.tap(find.semantics.byLabel('Play Rain walk').last);
    await tester.pumpAndSettle();
    expect(audio.played, ['asset:music/r1.mp3']);
    semantics.dispose();
  });

  for (final entry in <String, Widget>{
    'Home': const MusicScreen(), 'Songs': const MusicScreen(initialTab: 1), 'Playlists': const MusicScreen(initialTab: 2),
    'Recently Played': const MusicScreen(initialTab: 3), 'Playlist': const PlaylistScreen(id: 'p1'),
  }.entries) {
    testWidgets('Bangla: ${entry.key} fits a 320 px phone at 200% text, with nothing left untranslated', (tester) async {
      await pumpMusic(tester, musicApi(recent: [track('r1')]), MediaQuery.withClampedTextScaling(minScaleFactor: 2, maxScaleFactor: 2, child: entry.value), size: const Size(320, 568), bangla: true);
      expect(tester.takeException(), isNull);
      final shown = [for (final w in tester.widgetList<Text>(find.byType(Text, skipOffstage: false))) w.data ?? ''];
      expect(shown.where((s) => s.contains(RegExp('[\u0980-\u09ff]'))), isNotEmpty);
      expect(shown.where((s) => s.contains('music.') || s.contains('{{')), isEmpty);
    });
  }

  testWidgets('search suggestions fit a 320 px phone at 200% text with the keyboard open, and the songs keep most of the screen', (tester) async {
    await pumpMusic(tester, musicApi(), MediaQuery.withClampedTextScaling(minScaleFactor: 2, maxScaleFactor: 2, child: const MusicScreen(initialTab: 1)), size: const Size(320, 568), bangla: true);
    expect(tester.getSize(find.byType(SongsView)).height, greaterThan(200));
    await tester.tap(find.byType(TextField).first);
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ActionChip), findsWidgets);
  });

  // Same checks as a11y_test.dart: 48 dp / 44 pt tap targets, labelled controls, WCAG AA text contrast.
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final entry in <String, Widget>{
      'For you': const MusicScreen(),
      'Songs': const MusicScreen(initialTab: 1),
      'Playlists': const MusicScreen(initialTab: 2),
      'Recently Played': const MusicScreen(initialTab: 3),
      'Playlist': const PlaylistScreen(id: 'p1'),
    }.entries) {
      testWidgets('music ${entry.key} meets the accessibility guidelines (${mode.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpMusic(tester, musicApi(), entry.value, themeMode: mode);
        if (entry.key == 'Playlist') {
          await tester.tap(find.text('Play all'));
          await tester.pumpAndSettle(); // the mini-player is checked too
        }
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  }
}
