// Music phase 3 on the phone: songs play from a short-lived link (asked for each time), a failing song is
// skipped and three in a row stop with Retry, a busy server is retried, a link that dies mid-song is renewed
// at the same spot, long lists keep going, Up next / ♥ in the player, the lock-screen controls, unplugged
// headphones and phone calls pause, signing out forgets the queue.
import 'dart:convert';
import 'dart:io';

import 'package:audio_service/audio_service.dart' show AudioProcessingState;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/features/music/media_session.dart';
import 'package:mindpulse/features/music/music_api.dart';
import 'package:mindpulse/features/music/player.dart';

import 'music_test.dart' as m;
import 'phase4_test.dart' as h;

Track song(String id) => Track.fromJson({...m.track(id, source: 'audius'), 'streamUrl': null, 'title': 'Song $id'});
List<Track> songs(int n, [int from = 0]) => [for (var i = from; i < from + n; i++) song('a$i')];

/// Each song's link; [broken] songs answer 410 (gone), [busyOnce] answers 429 the first time.
h.FakeApi playerApi({Set<String> broken = const {}, Set<String> busyOnce = const {}}) {
  final f = m.musicApi();
  final busy = {...busyOnce};
  var n = 0;
  for (var i = 0; i < 20; i++) {
    final id = 'a$i';
    f.routes['POST /music/tracks/audius%3A$id/playback'] = (_) {
      if (broken.contains(id)) return http.Response('{"error":{"code":"TRACK_UNAVAILABLE","message":"x"}}', 410);
      if (busy.remove(id)) return http.Response('{"error":{"code":"RATE_LIMITED","message":"x"}}', 429);
      n++;
      return {'url': 'https://audio.example/$id-$n.mp3', 'expiresAt': null};
    };
  }
  return f;
}

Future<(m.FakeAudio, ProviderContainer)> pumpPlayer(WidgetTester tester, h.FakeApi api, {MusicMediaHandler? media}) async {
  final audio = m.FakeAudio();
  await h.pumpScreen(tester, api, const Column(children: [Expanded(child: SizedBox()), MiniPlayer()]), size: const Size(420, 900), overrides: [
    audioBackendProvider.overrideWithValue(audio),
    if (media != null) musicMediaProvider.overrideWithValue(() => media),
  ]);
  return (audio, ProviderScope.containerOf(tester.element(find.byType(MiniPlayer))));
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump();
  }
}

void main() {
  setUpAll(() {
    final tables = <String, Map<String, dynamic>>{};
    for (final l in ['en', 'bn']) {
      tables[l] = jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>;
    }
    h.i18n = I18n.fromTables(tables);
  });

  test('queue: more songs join the end without repeats; Up next and jumping', () {
    var q = Queue.create(songs(3))!;
    q = q.append([song('a2'), song('a3'), Track.fromJson(m.track('yt', source: 'youtube'))]);
    expect(q.tracks.map((t) => t.id), ['a0', 'a1', 'a2', 'a3']);
    expect(q.upNext.map((t) => t.id), ['a1', 'a2', 'a3']);
    q = q.jumpTo(2);
    expect(q.current.id, 'a2');
    expect(q.upNext.map((t) => t.id), ['a3']);
    expect(song('a1').ref, 'audius:a1');
    expect(Track.fromJson(m.track('calm')).ref, 'local:calm');
    expect(largeArt('https://x/150x150.jpg'), 'https://x/480x480.jpg');
    expect(largeArt('https://y/a.jpg?width=200&q=1'), 'https://y/a.jpg?width=600&q=1');
  });

  testWidgets('a song plays from a link asked for when it starts; nothing is stored in the track', (tester) async {
    final api = playerApi();
    final (audio, c) = await pumpPlayer(tester, api);
    c.read(musicPlayerProvider.notifier).play(songs(3));
    await settle(tester);
    expect(audio.played, ['https://audio.example/a0-1.mp3']);
    expect(c.read(musicPlayerProvider).buffering, isTrue);
    audio.at(const Duration(seconds: 1));
    await tester.pump();
    expect(c.read(musicPlayerProvider).buffering, isFalse);
    c.read(musicPlayerProvider.notifier).skip();
    await settle(tester);
    expect(audio.played.last, 'https://audio.example/a1-2.mp3');
  });

  testWidgets('an unavailable song is skipped with a message; three in a row stop with Retry', (tester) async {
    final api = playerApi(broken: {'a0', 'a1', 'a2'});
    final (audio, c) = await pumpPlayer(tester, api);
    c.read(musicPlayerProvider.notifier).play(songs(5));
    await settle(tester);
    final s = c.read(musicPlayerProvider);
    expect(s.stalled, isTrue);
    expect(s.playing, isFalse);
    expect(audio.played, ['stop']);
    expect(find.text('This song is currently unavailable.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    // Retry: the same song again (still gone) — then the next ones are tried.
    api.routes['POST /music/tracks/audius%3Aa2/playback'] = (_) => {'url': 'https://audio.example/a2-ok.mp3', 'expiresAt': null};
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(audio.played.last, 'https://audio.example/a2-ok.mp3');
    expect(c.read(musicPlayerProvider).stalled, isFalse);
  });

  testWidgets('a busy server: the same song is asked for again after a moment', (tester) async {
    final api = playerApi(busyOnce: {'a0'});
    final (audio, c) = await pumpPlayer(tester, api);
    c.read(musicPlayerProvider.notifier).play(songs(2));
    await settle(tester);
    expect(c.read(musicPlayerProvider).error, 'music.home.busy');
    expect(audio.played, isEmpty);
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
    expect(audio.played, ['https://audio.example/a0-1.mp3']);
    expect(c.read(musicPlayerProvider).error, isNull);
  });

  testWidgets('a link that stops working mid-song is renewed once, from the same spot', (tester) async {
    final api = playerApi();
    final (audio, c) = await pumpPlayer(tester, api);
    c.read(musicPlayerProvider.notifier).play(songs(3));
    await settle(tester);
    audio.at(const Duration(seconds: 42));
    await tester.pump();
    audio.fail();
    await settle(tester);
    expect(audio.played.last, 'https://audio.example/a0-2.mp3@42');
    expect(c.read(musicPlayerProvider).track!.id, 'a0');
    // A second failure on the same song: skip it.
    audio.fail();
    await settle(tester);
    expect(c.read(musicPlayerProvider).track!.id, 'a1');
  });

  testWidgets('a long list keeps going: near the end, more songs are added to the queue', (tester) async {
    final api = playerApi();
    final (_, c) = await pumpPlayer(tester, api);
    var asked = 0;
    c.read(musicPlayerProvider.notifier).play(songs(2), more: () async {
      asked++;
      return asked == 1 ? songs(3, 2) : const [];
    });
    await settle(tester);
    expect(c.read(musicPlayerProvider).queue!.tracks.length, 5);
    c.read(musicPlayerProvider.notifier).jump(3);
    await settle(tester);
    expect(c.read(musicPlayerProvider).track!.id, 'a3');
    expect(asked, 2); // the second answer was empty: no more asking
    c.read(musicPlayerProvider.notifier).jump(4);
    await settle(tester);
    expect(asked, 2);
  });

  testWidgets('full player: ♥ the playing song, Up next plays the song tapped', (tester) async {
    final api = playerApi();
    final (audio, c) = await pumpPlayer(tester, api);
    c.read(musicPlayerProvider.notifier).play(songs(3));
    await settle(tester);
    audio.at(const Duration(seconds: 1)); // playing (the spinner is gone)
    await tester.pump();
    await tester.tap(find.descendant(of: find.byType(MiniPlayer), matching: find.text('Song a0')));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(FullPlayer), matching: find.byTooltip('Add Song a0 to favourites')));
    await tester.pumpAndSettle();
    expect(api.lastBody('POST', '/music/favorites'), {'trackId': 'a0'});

    await tester.tap(find.text('Up next'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(UpNextSheet), matching: find.text('Song a1')), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(UpNextSheet), matching: find.text('Song a2')));
    await settle(tester);
    expect(c.read(musicPlayerProvider).track!.id, 'a2');
  });

  testWidgets('lock screen: it shows the song, and its buttons drive the player', (tester) async {
    final media = MusicMediaHandler();
    final (audio, c) = await pumpPlayer(tester, playerApi(), media: media);
    c.read(musicPlayerProvider.notifier).play(songs(3));
    await settle(tester);
    expect(media.mediaItem.value!.title, 'Song a0');
    expect(media.playbackState.value.playing, isTrue);
    expect(media.playbackState.value.processingState, AudioProcessingState.buffering);

    await media.pause();
    await settle(tester);
    expect(audio.paused, isTrue);
    expect(media.playbackState.value.playing, isFalse);
    await media.skipToNext();
    await settle(tester);
    expect(media.mediaItem.value!.title, 'Song a1');

    await c.read(musicPlayerProvider.notifier).stop();
    await settle(tester);
    expect(media.mediaItem.value, isNull);
    expect(media.playbackState.value.processingState, AudioProcessingState.idle);
  });

  testWidgets('unplugged headphones and a phone call pause the music', (tester) async {
    final (audio, c) = await pumpPlayer(tester, playerApi());
    c.read(musicPlayerProvider.notifier).play(songs(2));
    await settle(tester);
    audio.at(const Duration(seconds: 2));
    await tester.pump();
    audio.unplugged();
    await settle(tester);
    expect(audio.paused, isTrue);
    expect(c.read(musicPlayerProvider).playing, isFalse);

    await c.read(musicPlayerProvider.notifier).toggle();
    expect(c.read(musicPlayerProvider).playing, isTrue);
    audio.phonePaused();
    await settle(tester);
    expect(c.read(musicPlayerProvider).playing, isFalse);
  });

  testWidgets('signing out stops the music and forgets the queue', (tester) async {
    final (audio, c) = await pumpPlayer(tester, playerApi());
    c.read(musicPlayerProvider.notifier).play(songs(2));
    await settle(tester);
    await c.read(musicPlayerProvider.notifier).signedOut();
    await tester.pumpAndSettle();
    expect(c.read(musicPlayerProvider).queue, isNull);
    expect(audio.played.last, 'stop');
    expect(find.byType(PlayerHeart), findsNothing);
  });
}
