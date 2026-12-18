// Music phase 2 on the phone: home rows (each loads and fails on its own), See all (endless, no repeats),
// search (debounced, settled on Enter, filter chips, empty state), playing a catalogue song and ♡.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/features/music/catalogue.dart';
import 'package:mindpulse/features/music/music_api.dart' show musicCategories;
import 'package:mindpulse/features/music/music_screen.dart';
import 'package:mindpulse/features/music/player.dart';

import 'music_test.dart' as m;
import 'phase4_test.dart' as h;

Map<String, dynamic> item(String ref, {String? title, bool inLibrary = false}) => {
      'ref': ref, 'title': title ?? 'Song $ref', 'artist': 'Artist $ref', 'artworkUrl': null, 'artworkUrlLarge': null, 'durationSec': 200,
      'genre': null, 'mood': null, 'providerName': 'Audius', 'providerUrl': 'https://audius.co/x/$ref',
      'licence': {'label': 'Audius terms', 'url': null}, 'inLibrary': inLibrary,
    };

/// A category of [total] songs, 20 a page, with the cursor being the next offset.
Map<String, dynamic> page(http.Request r, String prefix, {int total = 55}) {
  final off = int.tryParse(r.url.queryParameters['cursor'] ?? '') ?? 0;
  final lim = int.tryParse(r.url.queryParameters['limit'] ?? '20') ?? 20;
  final end = (off + lim).clamp(0, total);
  return {'items': [for (var i = off; i < end; i++) item('audius:$prefix$i')], 'nextCursor': end < total ? '$end' : null, 'partial': false};
}

h.FakeApi catalogueApi({Set<String> failing = const {}}) {
  final f = m.musicApi();
  for (final c in musicCategories) {
    f.routes['GET /music/categories/$c/tracks'] = (r) => failing.contains(c) ? http.Response('{"error":{"code":"x","message":"x"}}', 500) : page(r, c);
  }
  f.routes['GET /music/trending'] = (r) => page(r, 'trend');
  f.routes['GET /music/search'] = (r) {
    final q = r.url.queryParameters['q']!;
    if (q == 'zzzz') return {'items': [], 'nextCursor': null, 'partial': false, 'support': false};
    return {'items': [item('audius:s1', title: 'Rain Piano'), item('audius:s2', title: 'Piano in the Rain')], 'nextCursor': null, 'partial': false, 'support': false};
  };
  f.routes['POST /music/tracks/resolve'] = (r) {
    final refs = (jsonDecode(r.body) as Map)['refs'] as List;
    return {'tracks': [for (final x in refs) {...m.track('${x}'.split(':').last, source: 'audius'), 'streamUrl': 'https://audio.example/${'$x'.split(':').last}.mp3'}]};
  };
  for (final id in ['s1', 's2']) {
    f.routes['POST /music/tracks/audius%3A$id/playback'] = (_) => {'url': 'https://audio.example/$id.mp3', 'expiresAt': null};
  }
  f.routes['PUT /music/library/audius%3As1'] = (_) => {'ref': 'audius:s1', 'trackId': 'x', 'inLibrary': true};
  return f;
}

final catRoute = GoRoute(path: '/music/category/:id', builder: (_, s) => Scaffold(body: CategoryScreen(id: s.pathParameters['id']!)));

Future<m.FakeAudio> pumpCatalogue(WidgetTester tester, h.FakeApi api, {Size size = const Size(420, 900)}) async {
  final audio = m.FakeAudio();
  await h.pumpScreen(tester, api, Column(children: [const Expanded(child: MusicScreen()), const MiniPlayer()]),
      size: size, routes: [catRoute], overrides: [audioBackendProvider.overrideWithValue(audio)]);
  return audio;
}

Iterable<http.Request> calls(h.FakeApi api, String path) => api.requests.where((r) => r.url.path.endsWith(path));

void main() {
  setUpAll(() {
    final tables = <String, Map<String, dynamic>>{};
    for (final l in ['en', 'bn']) {
      tables[l] = jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>;
    }
    h.i18n = I18n.fromTables(tables);
  });

  testWidgets('home: search bar, Home tab, category chips and rows; a failing row offers Try again, the others still load', (tester) async {
    final api = catalogueApi(failing: {'focus'});
    await pumpCatalogue(tester, api, size: const Size(420, 4000));
    expect(find.text('Search music'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Browse'), findsOneWidget);
    for (final chip in ['Calm & Relax', 'Sleep', 'Focus', 'Happy / Positive', 'Meditation', 'Stress Relief']) {
      expect(find.widgetWithText(ActionChip, chip), findsOneWidget);
    }
    expect(find.text('Song audius:calm0'), findsOneWidget);
    expect(find.text('Song audius:sleep0'), findsOneWidget);
    expect(find.text("These songs didn't load."), findsOneWidget); // only Focus
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Song audius:trend0'), findsOneWidget);
    // A row asks for about 10 songs.
    expect(calls(api, '/music/categories/calm/tracks').first.url.queryParameters['limit'], '10');
    expect(find.widgetWithText(Tab, 'My Library'), findsOneWidget);
  });

  testWidgets('See all: the category keeps loading as you scroll, with no song twice', (tester) async {
    final api = catalogueApi();
    await pumpCatalogue(tester, api, size: const Size(420, 4000));
    await tester.tap(find.bySemanticsLabel('See all: Sleep'));
    await tester.pumpAndSettle();
    expect(find.text('Sleep'), findsWidgets);
    expect(find.text('Song audius:sleep0'), findsOneWidget);
    for (var i = 0; i < 12; i++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
      await tester.pumpAndSettle();
    }
    final pages = calls(api, '/music/categories/sleep/tracks').where((r) => r.url.queryParameters['limit'] == '20').toList();
    expect(pages.map((r) => r.url.queryParameters['cursor']), [null, '20', '40']);
    expect(find.text('Song audius:sleep54'), findsOneWidget);
  });

  testWidgets('search: waits for 2 letters and a pause, Enter settles it, a filter chip adds its category, play and ♡ work', (tester) async {
    final api = catalogueApi();
    final audio = await pumpCatalogue(tester, api);
    await tester.enterText(find.byType(TextField).first, 'r');
    await tester.pump(const Duration(milliseconds: 500));
    expect(calls(api, '/music/search'), isEmpty);

    await tester.enterText(find.byType(TextField).first, 'rain piano');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(calls(api, '/music/search').last.url.queryParameters, containsPair('settled', 'false'));
    expect(find.text('Rain Piano'), findsOneWidget);

    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.pump();
    expect(calls(api, '/music/search').last.url.queryParameters, containsPair('settled', 'true'));

    await tester.tap(find.widgetWithText(ChoiceChip, 'Sleep'));
    await tester.pump();
    await tester.pump();
    expect(calls(api, '/music/search').last.url.queryParameters, containsPair('category', 'sleep'));

    await tester.tap(find.byTooltip('Play Rain Piano'));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
    expect(jsonDecode(calls(api, '/music/tracks/resolve').last.body), {'refs': ['audius:s1', 'audius:s2']});
    // The audio link is asked for when the song starts (never kept in the list).
    expect(calls(api, '/playback').single.url.path, endsWith('/music/tracks/audius%3As1/playback'));
    expect(audio.played.first, 'https://audio.example/s1.mp3');
    audio.at(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add Rain Piano to My Library'));
    await tester.pumpAndSettle();
    expect(api.requests.any((r) => r.method == 'PUT' && r.url.path.endsWith('/music/library/audius%3As1')), isTrue);
    expect(find.byTooltip('Rain Piano is in My Library. Remove it'), findsOneWidget);
  });

  testWidgets('search with no results: a kind message and the category chips', (tester) async {
    final api = catalogueApi();
    await pumpCatalogue(tester, api);
    await tester.enterText(find.byType(TextField).first, 'zzzz');
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.text('No songs found for “zzzz”. Try another word or pick a mood.'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Sleep'), findsOneWidget);
  });
  testWidgets('a song saved or removed on another device: the heart on a search result follows, and lists reload only then', (tester) async {
    final api = catalogueApi();
    var library = <String>[];
    api.routes['GET /music/library/refs'] = (_) => {'refs': library};
    await pumpCatalogue(tester, api);
    await tester.enterText(find.byType(TextField).first, 'rain piano');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.byTooltip('Add Rain Piano to My Library'), findsOneWidget);
    final playlistsBefore = calls(api, '/music/playlists').length;

    // Nothing changed: the check costs two small requests and reloads nothing.
    await tester.pump(const Duration(seconds: 21));
    await tester.pump();
    expect(calls(api, '/music/playlists').length, playlistsBefore + 1, reason: 'only the check itself');

    // Saved on the web.
    library = ['audius:s1'];
    await tester.pump(const Duration(seconds: 21));
    await tester.pump();
    await tester.pump();
    expect(find.byTooltip('Rain Piano is in My Library. Remove it'), findsOneWidget);
    expect(find.byTooltip('Add Piano in the Rain to My Library'), findsOneWidget);
    // (The hearts change only through the reload: the check itself never touches them.)

    // Removed on the web again.
    library = [];
    await tester.pump(const Duration(seconds: 21));
    await tester.pump();
    await tester.pump();
    expect(find.byTooltip('Add Rain Piano to My Library'), findsOneWidget);
  });
}
