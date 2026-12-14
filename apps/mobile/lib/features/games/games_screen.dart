import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';
import 'package:mindpulse_games/mindpulse_games.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import 'games_api.dart';

final gameCatalogueProvider = FutureProvider.autoDispose<List<Game>>((ref) async => (await ref.read(apiProvider).games.listGames()) ?? []);

const _icons = <String, IconData>{
  'echoes_of_joy': Icons.style_rounded,
};

/// The Games hub. [retired]: arrived from a link to a game that has been retired — say so gently, once.
class GamesScreen extends ConsumerStatefulWidget {
  const GamesScreen({super.key, this.retired = false});
  final bool retired;

  @override
  ConsumerState<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends ConsumerState<GamesScreen> {
  @override
  void initState() {
    super.initState();
    // Sessions played offline go up as soon as the person is back in Games.
    ref.read(gamesRepoProvider).flush();
    if (widget.retired) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ref.read(tProvider)('games.retired'))));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final games = ref.watch(gameCatalogueProvider);

    Widget tile(Game g) => Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(backgroundColor: Calm.sageLight, child: Icon(_icons[g.id] ?? Icons.spa_rounded, color: Calm.sage)),
            title: Text(lang == 'bn' && (g.titleBn ?? '').isNotEmpty ? g.titleBn! : g.title, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(t('games.desc.${g.id}')),
            trailing: const Icon(Icons.play_circle_fill_rounded, color: Calm.sage, size: 36),
            onTap: () => context.push('/games/${g.id}'),
          ),
        );

    return games.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(t('common.error'))),
      data: (list) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          children: [
            Text(t('games.title'), style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(t('games.subtitle')),
            const SizedBox(height: 16),
            ...list.map(tile),
          ],
        );
      },
    );
  }
}

/// What a game needs before it starts: the person's settings and its saved progress.
final _gameStartProvider = FutureProvider.autoDispose.family<({GameSettingsData settings, int feelingPromptsLeft, Map<String, dynamic>? progress}), String>((ref, gameId) async {
  final repo = ref.read(gamesRepoProvider);
  final s = await repo.settings();
  return (settings: s.settings, feelingPromptsLeft: s.feelingPromptsLeft, progress: await repo.progress(gameId));
});

/// One game, full screen, inside its shell. Sessions go through the offline queue; crisis words in a reflection
/// open Emergency Support straight away. An old link to a retired game goes back to the hub with a gentle note.
class PlayGameScreen extends ConsumerStatefulWidget {
  const PlayGameScreen({super.key, required this.gameId});
  final String gameId;

  @override
  ConsumerState<PlayGameScreen> createState() => _PlayGameScreenState();
}

class _PlayGameScreenState extends ConsumerState<PlayGameScreen> {
  DateTime startedAt = DateTime.now();
  Timer? _progressDebounce;
  bool _left = false;

  @override
  void dispose() {
    _progressDebounce?.cancel();
    super.dispose();
  }

  Future<void> _session(GameResult r) async {
    final res = await ref.read(gamesRepoProvider).record(widget.gameId, startedAt, r);
    startedAt = DateTime.now(); // "Play again" starts a new session
    final ev = res?.results.map((x) => x.supportEvent).whereType<SupportEvent>().where((e) => e.level == SupportEventLevelEnum.emergency).firstOrNull;
    if (ev != null && mounted) GoRouter.of(context).go('/support?event=${ev.id}');
  }

  void _exit() {
    if (_left || !mounted) return;
    _left = true;
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/games');
    }
  }

  GameHost _host(({GameSettingsData settings, int feelingPromptsLeft, Map<String, dynamic>? progress}) start) {
    final repo = ref.read(gamesRepoProvider);
    return GameHost(
      settings: start.settings,
      feelingPromptsLeft: start.feelingPromptsLeft,
      progress: start.progress,
      onSession: (r) => _session(r),
      onExit: _exit,
      onSettingsChanged: repo.saveSettings,
      onProgress: (state) {
        _progressDebounce?.cancel();
        _progressDebounce = Timer(const Duration(seconds: 1), () => repo.saveProgress(widget.gameId, state));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.read(tProvider);
    final lang = ref.watch(localeProvider);
    final catalogue = ref.watch(gameCatalogueProvider);
    final start = ref.watch(_gameStartProvider(widget.gameId));
    return Scaffold(
      body: catalogue.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(child: Text(t('common.error'))),
        data: (list) {
          final g = list.where((x) => x.id == widget.gameId).firstOrNull;
          if (g == null || !gameIds.contains(g.id)) {
            // An old link or deep link to a game that has been retired: back to the hub with a gentle note.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) GoRouter.of(context).go('/games?retired=1');
            });
            return const SizedBox.shrink();
          }
          return start.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Center(child: Text(t('common.error'))),
            data: (s) => buildGame(g.id, config: Map<String, dynamic>.from(g.config), lang: lang, host: _host(s))!,
          );
        },
      ),
    );
  }
}
