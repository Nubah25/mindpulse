// The Games hub on the phone: the current games, and old links to retired games.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:mindpulse/core/i18n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindpulse/features/games/games_api.dart';
import 'package:mindpulse/features/games/games_screen.dart';
import 'package:mindpulse_games/mindpulse_games.dart';

import 'package:mindpulse/features/music/player.dart';

import 'music_test.dart' show FakeAudio, tracks;
import 'phase4_test.dart' as h;

h.FakeApi gamesApi() {
  final f = h.FakeApi();
  // Settings are remembered, like the server does (one sound setting for the hub and every game).
  final settings = <String, dynamic>{'soundOn': true, 'volume': 0.6, 'hapticsOn': true, 'options': {'tapToSlice': false, 'canvasSync': false}, 'feelingPromptsLeftToday': 2};
  f.routes['GET /games/settings'] = (_) => settings;
  f.routes['PUT /games/settings'] = (r) => settings..addAll(jsonDecode(r.body) as Map<String, dynamic>);
  f.routes['GET /games/progress'] = (_) => [];
  f.routes['POST /games/sessions'] = (r) {
    final items = (jsonDecode(r.body) as Map<String, dynamic>)['sessions'] as List;
    return {'results': [for (final i in items) {'clientId': i['clientId'], 'status': 'created', 'riskLevel': 'none', 'supportEvent': null}], 'support': null};
  };
  f.routes['GET /games'] = (_) => [
        {
          'id': 'echoes_of_joy', 'title': 'Echoes of Joy', 'titleBn': 'আনন্দের প্রতিধ্বনি', 'config': {'cards': ['sunrise', 'tea']},
          'updatedAt': '2026-12-14T00:00:00.000Z', 'sortOrder': 1, 'colorTokens': {'from': '#F9BE9E', 'to': '#EC8EA8', 'ink': '#3A2A2E'},
          'thumbnailKey': 'echoes_of_joy', 'modes': ['classic'], 'goodFor': 'memory',
        },
      ];
  return f;
}

void main() {
  setUpAll(() {
    final tables = <String, Map<String, dynamic>>{};
    for (final l in ['en', 'bn']) {
      tables[l] = jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>;
    }
    h.i18n = I18n.fromTables(tables);
  });

  final routes = [
    // Inside a Scaffold, as in the app's tab shell (the note is a SnackBar).
    GoRoute(path: '/games', builder: (_, s) => Scaffold(body: GamesScreen(key: ValueKey(s.uri.query), retired: s.uri.queryParameters['retired'] == '1', intro: s.uri.queryParameters['intro']))),
    // As in lib/core/router.dart: the intro sheet's mode comes as ?mode=.
    GoRoute(
      path: '/games/:id',
      redirect: (_, s) => retiredModeRedirect(s.pathParameters['id']!, s.uri.queryParameters['mode']),
      builder: (_, s) => PlayGameScreen(gameId: s.pathParameters['id']!, mode: s.uri.queryParameters['mode']),
    ),
    // Games never send the person here on their own (there's no support pop-up in games any more).
    GoRoute(path: '/chat', builder: (_, __) => const Scaffold(body: Text('The chat'))),
  ];

  /// The catalogue with a second game, to check the mood suggestions pick among what's available.
  h.FakeApi twoGames() {
    final f = gamesApi();
    final echoes = (f.routes['GET /games']!(http.Request('GET', Uri())) as List).single as Map<String, dynamic>;
    f.routes['GET /games'] = (_) => [
          echoes,
          {
            'id': 'mindword', 'title': 'MindWord', 'titleBn': 'মাইন্ডওয়ার্ড', 'config': <String, dynamic>{'words': [], 'hide': []}, 'updatedAt': '2026-12-14T00:00:00.000Z', 'sortOrder': 2,
            'colorTokens': {'from': '#AEDABF', 'to': '#5DAA98', 'ink': '#1F3C3A'}, 'thumbnailKey': 'mindword', 'modes': ['clue', 'relax'], 'goodFor': 'focus',
          },
        ];
    return f;
  }

  testWidgets('the hub: title, sound switch, mood row and a card for Echoes of Joy with its line and tag', (tester) async {
    await h.pumpScreen(tester, gamesApi(), const GamesScreen(), size: const Size(420, 900));
    expect(find.text('Games'), findsOneWidget);
    expect(find.text('Play, relax and refresh your mind'), findsOneWidget);
    expect(find.text('How are you feeling?'), findsOneWidget);
    for (final m in ['Stressed', 'Angry', 'Low', 'Bored', 'Want to focus', 'Just relaxing']) {
      expect(find.text(m), findsOneWidget);
    }
    expect(find.bySemanticsLabel(RegExp('^Echoes of Joy. Match warm, happy moments. Memory')), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is GameLogo && w.id == 'echoes_of_joy' && w.size == 64), findsOneWidget); // the logo leads the card
    expect(find.byTooltip('Sound on — turn off'), findsOneWidget);
  });

  testWidgets('the sound switch mutes every game and saves it', (tester) async {
    final api = gamesApi();
    await h.pumpScreen(tester, api, const GamesScreen(), size: const Size(420, 900));
    await tester.tap(find.byTooltip('Sound on — turn off'));
    await tester.pumpAndSettle();
    expect(api.lastBody('PUT', '/games/settings'), containsPair('soundOn', false));
  });

  testWidgets('the hub sound switch and a game top bar switch are the same setting', (tester) async {
    GameSound.enabled = false;
    await h.pumpScreen(tester, gamesApi(), const SizedBox(), size: const Size(420, 900), routes: routes);
    GoRouter.of(tester.element(find.byType(SizedBox).first)).go('/games');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sound on — turn off'));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.text('Echoes of Joy'))).push('/games/echoes_of_joy');
    await tester.pumpAndSettle();
    await tester.tap(find.text("Let's play"));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Sound off — turn on'), findsOneWidget); // muted in the game too
    await tester.tap(find.byTooltip('Sound off — turn on'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exit'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Sound on — turn off'), findsOneWidget); // and back on in the hub
  });

  testWidgets('a mood suggests the best available game, shown first with the reason', (tester) async {
    await h.pumpScreen(tester, twoGames(), const GamesScreen(), size: const Size(420, 1200));
    await tester.tap(find.text('Want to focus'));
    await tester.pumpAndSettle();
    expect(find.text('Suggested for you'), findsOneWidget);
    expect(find.text('A gentle puzzle to focus on'), findsOneWidget); // MindWord's reason
    await tester.tap(find.text('Low'));
    await tester.pumpAndSettle();
    expect(find.text('Remember some warm moments'), findsOneWidget); // Echoes of Joy's reason
    // Tapping the chosen mood again clears the suggestion.
    await tester.tap(find.text('Low'));
    await tester.pumpAndSettle();
    expect(find.text('Suggested for you'), findsNothing);
  });

  test('suggestions skip games that are not available', () {
    expect(suggestedGame('stressed', ['echoes_of_joy', 'mood_canvas']), 'mood_canvas'); // colouring something calm
    expect(suggestedGame('stressed', ['echoes_of_joy']), 'echoes_of_joy'); // MoodCanvas switched off
    expect(suggestedGame('angry', ['echoes_of_joy', 'fresh_slash']), 'fresh_slash');
    expect(suggestedGame(null, ['echoes_of_joy']), isNull);
    expect(suggestedGame('bored', const <String>[]), isNull);
  });

  testWidgets('a game left part-way shows a Continue card', (tester) async {
    final api = gamesApi();
    api.routes['GET /games/progress'] = (_) => [
          {'gameId': 'echoes_of_joy', 'state': {'level': 1, 'resume': {'label': 'Level 2', 'labelBn': 'লেভেল ২'}}, 'updatedAt': '2026-12-14T00:00:00.000Z'},
        ];
    await h.pumpScreen(tester, api, const GamesScreen(), size: const Size(420, 900));
    expect(find.bySemanticsLabel('Continue: Echoes of Joy, Level 2'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is GameLogo && w.size == 40), findsOneWidget);
  });

  testWidgets('a card opens the intro sheet (how to play, why it helps), and Play starts the game', (tester) async {
    GameSound.enabled = false;
    await h.pumpScreen(tester, gamesApi(), const SizedBox(), size: const Size(420, 900), routes: routes);
    GoRouter.of(tester.element(find.byType(SizedBox).first)).go('/games');
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp('^Echoes of Joy')));
    await tester.pumpAndSettle();
    expect(find.text(h.i18n.lookup('en', 'games.intro.echoes_of_joy.how')), findsOneWidget);
    expect(find.text(h.i18n.lookup('en', 'games.intro.echoes_of_joy.why')), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is GameLogo && w.size == 96), findsOneWidget); // large logo on the intro
    await tester.tap(find.widgetWithText(FilledButton, 'Play'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is GameLogo && w.size == 28), findsOneWidget); // small logo in the game's top bar
    // First launch on this phone: the how-to-play card comes first, once.
    expect(find.text("Let's play"), findsOneWidget);
  });

  testWidgets('MindWord: its intro offers Clue Mode and Relax Mode only; a word left part-way can be continued', (tester) async {
    GameSound.enabled = false;
    final api = twoGames();
    api.routes['GET /games/progress'] = (_) => [
          {'gameId': 'mindword', 'state': {'resume': {'label': 'Peaceful word', 'labelBn': 'শান্তিময় শব্দ'}}, 'updatedAt': '2026-12-14T00:00:00.000Z'},
        ];
    await h.pumpScreen(tester, api, const SizedBox(), size: const Size(420, 1200), routes: routes);
    GoRouter.of(tester.element(find.byType(SizedBox).first)).go('/games');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Continue: MindWord, Peaceful word'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is GameLogo && w.id == 'mindword' && w.size == 64), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('^MindWord')).last);
    await tester.pumpAndSettle();
    expect(find.text(h.i18n.lookup('en', 'games.intro.mindword.how')), findsOneWidget);
    expect(find.text('Clue Mode'), findsOneWidget);
    expect(find.text('Relax Mode'), findsOneWidget);
    expect(find.textContaining('Daily'), findsNothing);
    await tester.tap(find.text('Relax Mode'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Let's play"));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    expect(find.text('Relax Mode'), findsOneWidget); // the game, in the mode picked
  });

  testWidgets('an old link to the retired word-of-the-day mode opens MindWord\'s intro sheet, with no error', (tester) async {
    GameSound.enabled = false;
    await h.pumpScreen(tester, twoGames(), const SizedBox(), size: const Size(420, 1200), routes: routes);
    GoRouter.of(tester.element(find.byType(SizedBox).first)).go('/games/mindword?mode=daily');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(h.i18n.lookup('en', 'games.intro.mindword.how')), findsOneWidget);
    expect(find.text('Clue Mode'), findsOneWidget);
    expect(find.text('Relax Mode'), findsOneWidget);
  });

  test('old links to retired modes go somewhere sensible', () {
    expect(retiredModeRedirect('mindword', 'daily'), '/games?intro=mindword');
    expect(retiredModeRedirect('candy_bloom', 'zen'), '/games/candy_bloom?mode=levels');
    expect(retiredModeRedirect('fresh_slash', 'release'), '/games/fresh_slash?mode=frenzy');
    expect(retiredModeRedirect('fresh_slash', 'zen'), '/games/fresh_slash?mode=frenzy');
    expect(retiredModeRedirect('mindword', 'clue'), isNull);
    expect(retiredModeRedirect('fresh_slash', 'frenzy'), isNull);
    expect(retiredModeRedirect('echoes_of_joy', null), isNull);
  });

  Map<String, dynamic> candyGame() => {
        'id': 'candy_bloom', 'title': 'Candy Bloom', 'titleBn': 'ক্যান্ডি ব্লুম', 'config': <String, dynamic>{'levels': []}, 'updatedAt': '2026-12-15T00:00:00.000Z', 'sortOrder': 3,
        'colorTokens': {'from': '#F7A9C4', 'to': '#B7A2EA', 'ink': '#3B2747'}, 'thumbnailKey': 'candy_bloom', 'modes': ['levels'], 'goodFor': 'concentration',
      };

  Map<String, dynamic> slashGame() => {
        'id': 'fresh_slash', 'title': 'Fresh Slash', 'titleBn': 'ফ্রেশ স্ল্যাশ', 'config': <String, dynamic>{}, 'updatedAt': '2026-12-16T00:00:00.000Z', 'sortOrder': 4,
        'colorTokens': {'from': '#FF9F80', 'to': '#FFD26C', 'ink': '#4A2A12'}, 'thumbnailKey': 'fresh_slash', 'modes': ['frenzy'], 'goodFor': 'release',
      };

  testWidgets('Candy Bloom: its intro has a single Play that opens the path of gardens; Continue opens the garden', (tester) async {
    GameSound.enabled = false;
    final api = twoGames();
    final two = api.routes['GET /games']!;
    api.routes['GET /games'] = (r) => [...(two(r) as List), candyGame()];
    api.routes['GET /games/progress'] = (_) => [
          {'gameId': 'candy_bloom', 'state': {'mode': 'levels', 'reached': 4, 'resume': {'label': 'Level 5', 'labelBn': 'লেভেল 5'}}, 'updatedAt': '2026-12-15T00:00:00.000Z'},
        ];
    await h.pumpScreen(tester, api, const SizedBox(), size: const Size(420, 1400), routes: routes);
    GoRouter.of(tester.element(find.byType(SizedBox).first)).go('/games');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Continue: Candy Bloom, Level 5'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('^Candy Bloom')).last);
    await tester.pumpAndSettle();
    expect(find.text(h.i18n.lookup('en', 'games.intro.candy_bloom.how')), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Garden Levels'), findsNothing);
    expect(find.textContaining('Zen'), findsNothing);
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Let's play"));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.bySemanticsLabel('Garden 5, ready to play'), findsOneWidget); // the path, the next garden ready
  });

  testWidgets('Candy Bloom: an old Zen Garden link opens the path of gardens, with no error', (tester) async {
    GameSound.enabled = false;
    final api = twoGames();
    final two = api.routes['GET /games']!;
    api.routes['GET /games'] = (r) => [...(two(r) as List), candyGame()];
    await h.pumpScreen(tester, api, const SizedBox(), size: const Size(420, 1400), routes: routes);
    GoRouter.of(tester.element(find.byType(SizedBox).first)).go('/games/candy_bloom?mode=zen');
    await tester.pumpAndSettle();
    await tester.tap(find.text("Let's play"));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('Garden 1, ready to play'), findsOneWidget);
  });

  testWidgets('Fresh Slash: Angry suggests it; a single Play starts Frenzy; a very tense answer never pops up a support card', (tester) async {
    GameSound.enabled = false;
    final api = twoGames();
    final two = api.routes['GET /games']!;
    api.routes['GET /games'] = (r) => [...(two(r) as List), slashGame()];
    await h.pumpScreen(tester, api, const SizedBox(), size: const Size(420, 1400), routes: routes);
    GoRouter.of(tester.element(find.byType(SizedBox).first)).go('/games');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Angry'));
    await tester.pumpAndSettle();
    expect(find.text('Let some of it out'), findsOneWidget); // Fresh Slash's reason, suggested
    await tester.tap(find.text('Fresh Slash').first);
    await tester.pumpAndSettle();
    expect(find.text(h.i18n.lookup('en', 'games.intro.fresh_slash.how')), findsOneWidget);
    // Frenzy is the only mode: one Play button, no mode to pick.
    expect(find.widgetWithText(FilledButton, 'Play'), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.text('Release'), findsNothing);
    expect(find.textContaining('Zen'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Play'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Let's play"));
    await tester.pump();
    expect(find.text('How frustrated or tense do you feel?'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('2'));
    await tester.pump();
    for (var i = 0; i < 610; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.bySemanticsLabel('5, a lot'));
    await tester.pump();
    // Straight on to the breaths: no "Get support" pop-up over the game, and the game stays open.
    expect(find.textContaining('Still feeling a lot'), findsNothing);
    expect(find.text('Get support now'), findsNothing);
    expect(find.text('Breathe in…'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pump();
    await tester.tap(find.text('Back to games'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    expect(find.text('The chat'), findsNothing);
    final body = jsonDecode(api.requests.lastWhere((r) => r.url.path.endsWith('/games/sessions')).body) as Map<String, dynamic>;
    final s = (body['sessions'] as List).single as Map<String, dynamic>;
    expect(s, containsPair('gameId', 'fresh_slash'));
    expect(s['metrics'], containsPair('frustrationDelta', 3));
  });

  for (final old in ['release', 'zen']) {
    testWidgets('Fresh Slash: an old $old link opens Frenzy, with no error', (tester) async {
      GameSound.enabled = false;
      final api = twoGames();
      final two = api.routes['GET /games']!;
      api.routes['GET /games'] = (r) => [...(two(r) as List), slashGame()];
      await h.pumpScreen(tester, api, const SizedBox(), size: const Size(420, 1400), routes: routes);
      GoRouter.of(tester.element(find.byType(SizedBox).first)).go('/games/fresh_slash?mode=$old');
      await tester.pumpAndSettle();
      await tester.tap(find.text("Let's play"));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('How frustrated or tense do you feel?'), findsOneWidget);
    });
  }

  testWidgets('an old link to a retired game lands on the hub with a gentle note, never an error', (tester) async {
    await h.pumpScreen(tester, gamesApi(), const SizedBox(), size: const Size(420, 900), routes: routes);
    GoRouter.of(tester.element(find.byType(SizedBox).first)).go('/games/a_retired_game');
    await tester.pumpAndSettle();
    expect(find.text('This game has been retired. Try one of our new ones!'), findsOneWidget);
    expect(find.text('Echoes of Joy'), findsOneWidget); // the hub
    expect(find.text('Something went wrong'), findsNothing);
  });

  testWidgets('playing: leaving early logs one unfinished session (with a client id) and returns to the hub', (tester) async {
    GameSound.enabled = false;
    final api = gamesApi();
    await h.pumpScreen(tester, api, const SizedBox(), size: const Size(420, 900), routes: routes);
    GoRouter.of(tester.element(find.byType(SizedBox).first)).go('/games');
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.text('Echoes of Joy'))).push('/games/echoes_of_joy');
    await tester.pumpAndSettle();
    expect(find.byTooltip('Pause'), findsOneWidget); // the game shell
    await tester.tap(find.text("Let's play")); // the first-launch how-to card
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exit'));
    await tester.pumpAndSettle();
    final body = jsonDecode(api.requests.lastWhere((r) => r.url.path.endsWith('/games/sessions')).body) as Map<String, dynamic>;
    final s = (body['sessions'] as List).single as Map<String, dynamic>;
    expect(s, containsPair('gameId', 'echoes_of_joy'));
    expect(s, containsPair('completed', false));
    expect(s['clientId'], matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    expect(find.text('Echoes of Joy'), findsOneWidget); // back on the hub
  });

  testWidgets('offline: sessions wait on the phone and go up later, once', (tester) async {
    final api = gamesApi();
    api.routes['POST /games/sessions'] = (_) => throw const SocketException('offline');
    await h.pumpScreen(tester, api, const SizedBox(), size: const Size(420, 900), routes: routes);
    final container = ProviderScope.containerOf(tester.element(find.byType(SizedBox).first));
    final repo = container.read(gamesRepoProvider);
    await repo.record('echoes_of_joy', DateTime.now(), const GameResult(completed: true, metrics: {'pairsFound': 6, 'mismatches': 2, 'pairsPerMinute': 2.0}));
    expect(repo.pending, hasLength(1));
    // Back online: it goes up and leaves the queue.
    api.routes['POST /games/sessions'] = gamesApi().routes['POST /games/sessions']!;
    await repo.flush();
    expect(repo.pending, isEmpty);
    expect(api.requests.where((r) => r.method == 'POST' && r.url.path.endsWith('/games/sessions')), hasLength(2));
  });

  testWidgets('drafts: the app killed mid-game still logs the session (once); this run\'s draft waits for the finish', (tester) async {
    final api = gamesApi();
    await h.pumpScreen(tester, api, const SizedBox(), size: const Size(420, 900), routes: routes);
    final container = ProviderScope.containerOf(tester.element(find.byType(SizedBox).first));
    final prefs = container.read(prefsProvider);
    final repo = container.read(gamesRepoProvider);
    const partial = GameResult(completed: false, metrics: {'pairsFound': 2, 'mismatches': 1, 'pairsPerMinute': 1.0});
    // Left by a run of the app that was killed.
    await prefs.setString(GamesRepo.draftsKey, jsonEncode({
      'old-id': {'run': 'an-earlier-run', 'item': {'clientId': 'old-id', 'gameId': 'echoes_of_joy', 'startedAt': '2026-12-16T08:00:00.000Z', 'completed': false, 'localHour': 8, 'metrics': partial.metrics, 'source': 'mobile'}},
    }));
    // This run's game in progress.
    final live = newClientId();
    await repo.saveDraft('mindword', DateTime.now(), const GameResult(completed: false, metrics: {}), live);
    await repo.flush();
    List<String> sent() => [
          for (final r in api.requests.where((r) => r.method == 'POST' && r.url.path.endsWith('/games/sessions')))
            for (final s in (jsonDecode(r.body) as Map)['sessions'] as List) (s as Map)['clientId'] as String,
        ];
    expect(sent(), ['old-id']);
    expect(repo.drafts.keys, [live]);
    // The finish replaces this run's draft, under the same id.
    await repo.record('mindword', DateTime.now(), const GameResult(completed: true, metrics: {}), clientId: live);
    expect(sent(), ['old-id', live]);
    expect(repo.drafts, isEmpty);
    expect(repo.pending, isEmpty);
  });

  testWidgets('drafts: a game screen that goes away mid-game queues the session so far', (tester) async {
    final api = gamesApi();
    await h.pumpScreen(tester, api, const SizedBox(), size: const Size(420, 900), routes: routes);
    final router = GoRouter.of(tester.element(find.byType(SizedBox).first));
    router.push('/games/echoes_of_joy');
    await tester.pumpAndSettle();
    await tester.tap(find.text("Let's play"));
    await tester.pumpAndSettle();
    await tester.pump(GameShell.checkpointEvery);
    final repo = ProviderScope.containerOf(tester.element(find.byTooltip('Pause'))).read(gamesRepoProvider);
    expect(repo.drafts, hasLength(1));
    final id = repo.drafts.keys.single;
    router.go('/'); // no Exit: the screen just goes
    await tester.pumpAndSettle();
    final posted = [
      for (final r in api.requests.where((r) => r.method == 'POST' && r.url.path.endsWith('/games/sessions')))
        for (final s in (jsonDecode(r.body) as Map)['sessions'] as List) s as Map,
    ];
    expect(posted.map((s) => s['clientId']), [id]);
    expect(posted.single, containsPair('completed', false));
    expect(repo.drafts, isEmpty);
  });

  testWidgets('settings are cached on the phone and sent to the server', (tester) async {
    final api = gamesApi();
    await h.pumpScreen(tester, api, const SizedBox(), size: const Size(420, 900));
    final repo = ProviderScope.containerOf(tester.element(find.byType(SizedBox).first)).read(gamesRepoProvider);
    await repo.saveSettings(const GameSettingsData(soundOn: false, volume: 0.2));
    expect(api.lastBody('PUT', '/games/settings'), containsPair('soundOn', false));
    // Offline later: the cached settings are used, and no feeling question (the daily limit can't be checked).
    api.routes['GET /games/settings'] = (_) => throw const SocketException('offline');
    final s = await repo.settings();
    expect(s.settings.soundOn, isFalse);
    expect(s.feelingPromptsLeft, 0);
  });

  testWidgets('offline after a first visit: the hub and the games still open (content kept on the phone)', (tester) async {
    GameSound.enabled = false;
    final api = gamesApi();
    await h.pumpScreen(tester, api, const SizedBox(), size: const Size(420, 900), routes: routes);
    final router = GoRouter.of(tester.element(find.byType(SizedBox).first));
    router.go('/games');
    await tester.pumpAndSettle();
    expect(find.text('Echoes of Joy'), findsOneWidget); // seen once, online

    // Now everything fails, as with no connection.
    for (final k in [...api.routes.keys]) {
      api.routes[k] = (_) => throw const SocketException('offline');
    }
    // As after the app is closed and opened again: nothing held in memory.
    ProviderScope.containerOf(tester.element(find.byType(SizedBox).first)).invalidate(gameCatalogueProvider);
    router.go('/games?again=1');
    await tester.pumpAndSettle();
    expect(find.text('Echoes of Joy'), findsOneWidget);
    expect(find.text('Something went wrong'), findsNothing);
    router.push('/games/echoes_of_joy');
    await tester.pumpAndSettle();
    expect(find.byTooltip('Pause'), findsOneWidget); // the game itself
    expect(find.bySemanticsLabel(RegExp(r'^Hidden card')), findsWidgets);
  });

  testWidgets('a setting changed offline goes up when back online, not replaced by the older copy', (tester) async {
    final api = gamesApi();
    await h.pumpScreen(tester, api, const SizedBox(), size: const Size(420, 900));
    final repo = ProviderScope.containerOf(tester.element(find.byType(SizedBox).first)).read(gamesRepoProvider);
    final online = api.routes['PUT /games/settings']!;
    api.routes['PUT /games/settings'] = (_) => throw const SocketException('offline');
    await repo.saveSettings(const GameSettingsData(soundOn: false, volume: 0.3));
    api.routes['PUT /games/settings'] = online;
    final s = await repo.settings(); // back online
    expect(api.lastBody('PUT', '/games/settings'), containsPair('soundOn', false));
    expect(s.settings.soundOn, isFalse);
  });

  testWidgets('music playing: asked once whether to pause it; paused for the game, back on after, the answer remembered', (tester) async {
    GameSound.enabled = false;
    final audio = FakeAudio();
    await h.pumpScreen(tester, gamesApi(), const SizedBox(), size: const Size(420, 900), routes: routes, overrides: [audioBackendProvider.overrideWithValue(audio)]);
    final router = GoRouter.of(tester.element(find.byType(SizedBox).first));
    final container = ProviderScope.containerOf(tester.element(find.byType(SizedBox).first));
    container.read(musicPlayerProvider.notifier).play(tracks(1), mood: 'anxious');
    await tester.pump();
    expect(container.read(musicPlayerProvider).playing, isTrue);

    Future<void> playAndLeave() async {
      if (find.text("Let's play").evaluate().isNotEmpty) {
        await tester.tap(find.text("Let's play"));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exit'));
      await tester.pumpAndSettle();
    }

    router.go('/games');
    await tester.pumpAndSettle();
    router.push('/games/echoes_of_joy');
    await steps(tester); // the loading logo glows behind the question, so it never "settles"
    expect(find.text('Pause your music while playing?'), findsOneWidget);
    expect(find.byTooltip('Pause'), findsNothing); // the game waits for the answer
    await tester.tap(find.text('Pause my music'));
    await tester.pumpAndSettle();
    expect(audio.paused, isTrue);
    expect(container.read(musicPlayerProvider).playing, isFalse);
    await playAndLeave();
    expect(audio.paused, isFalse, reason: 'the music carries on after the game');
    expect(container.read(musicPlayerProvider).playing, isTrue);

    // Next time: no question, the same answer.
    router.push('/games/echoes_of_joy');
    await tester.pumpAndSettle();
    expect(find.text('Pause your music while playing?'), findsNothing);
    expect(container.read(musicPlayerProvider).playing, isFalse);
    await playAndLeave();
    expect(container.read(musicPlayerProvider).playing, isTrue);
  });

  testWidgets('music playing and kept: the game starts without touching it', (tester) async {
    GameSound.enabled = false;
    final audio = FakeAudio();
    await h.pumpScreen(tester, gamesApi(), const SizedBox(), size: const Size(420, 900), routes: routes, overrides: [audioBackendProvider.overrideWithValue(audio)]);
    final router = GoRouter.of(tester.element(find.byType(SizedBox).first));
    final container = ProviderScope.containerOf(tester.element(find.byType(SizedBox).first));
    container.read(musicPlayerProvider.notifier).play(tracks(1), mood: 'anxious');
    await tester.pump();
    router.push('/games/echoes_of_joy');
    await steps(tester);
    await tester.tap(find.text('Keep it playing'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(container.read(musicPlayerProvider).playing, isTrue);
    expect(audio.paused, isFalse);
  });
}

/// A few frames, for screens with a looping animation (pumpAndSettle would wait forever).
Future<void> steps(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}
