import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';
import 'package:mindpulse_games/mindpulse_games.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';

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

/// One game, full screen. The result is logged as a session; crisis words open Emergency Support.
class PlayGameScreen extends ConsumerStatefulWidget {
  const PlayGameScreen({super.key, required this.gameId});
  final String gameId;

  @override
  ConsumerState<PlayGameScreen> createState() => _PlayGameScreenState();
}

class _PlayGameScreenState extends ConsumerState<PlayGameScreen> {
  final startedAt = DateTime.now();
  bool saving = false;

  Future<void> _done(GameResult r) async {
    if (saving) return;
    setState(() => saving = true);
    final t = ref.read(tProvider);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    String? note;
    try {
      final res = await ref.read(apiProvider).games.createGameSession(
            widget.gameId,
            GameSessionInput(
              startedAt: startedAt,
              endedAt: DateTime.now(),
              completed: r.completed,
              localHour: startedAt.hour,
              metrics: r.metrics,
              freeText: r.freeText,
              source_: GameSessionInputSource_Enum.mobile,
            ),
          );
      final ev = res?.supportEvent;
      if (ev != null && ev.level == SupportEventLevelEnum.emergency) {
        router.go('/support?event=${ev.id}');
        return;
      }
      if (r.completed) note = t('games.saved');
    } catch (_) {
      note = t('games.notSaved');
    }
    if (!mounted) return;
    router.pop();
    if (note != null) messenger.showSnackBar(SnackBar(content: Text(note)));
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(localeProvider);
    final catalogue = ref.watch(gameCatalogueProvider);
    return Scaffold(
      body: catalogue.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(child: Text(ref.read(tProvider)('common.error'))),
        data: (list) {
          final g = list.where((x) => x.id == widget.gameId).firstOrNull;
          final game = g == null ? null : buildGame(g.id, config: Map<String, dynamic>.from(g.config), lang: lang, onDone: _done);
          if (game == null) {
            // An old link or deep link to a game that has been retired: back to the hub with a gentle note.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) GoRouter.of(context).go('/games?retired=1');
            });
            return const SizedBox.shrink();
          }
          return game;
        },
      ),
    );
  }
}
