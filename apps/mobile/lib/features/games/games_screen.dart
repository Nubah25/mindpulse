import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';
import 'package:mindpulse_games/mindpulse_games.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../safebox/safebox_store.dart';
import 'artworks.dart';
import 'device_sound.dart';
import 'games_api.dart';
import 'games_hub.dart';

export 'games_hub.dart' show GamesScreen, gameCatalogueProvider, gamesSoundProvider, moodSuggestions, suggestedGame, continueFrom;

/// What a game needs before it starts: the person's settings, its saved progress, and whether the phone is silent.
final _gameStartProvider = FutureProvider.autoDispose.family<({GameSettingsData settings, int feelingPromptsLeft, Map<String, dynamic>? progress, bool silent}), String>((ref, gameId) async {
  final repo = ref.read(gamesRepoProvider);
  final s = await repo.settings();
  return (settings: s.settings, feelingPromptsLeft: s.feelingPromptsLeft, progress: await repo.progress(gameId), silent: await ref.read(deviceSilentProvider)());
});

/// One game, full screen, inside its shell. Sessions go through the offline queue; crisis words in a reflection
/// open Emergency Support straight away. An old link to a retired game goes back to the hub with a gentle note.
class PlayGameScreen extends ConsumerStatefulWidget {
  const PlayGameScreen({super.key, required this.gameId, this.mode});
  final String gameId;

  /// The mode picked on the intro sheet, if the game has more than one.
  final String? mode;

  @override
  ConsumerState<PlayGameScreen> createState() => _PlayGameScreenState();
}

class _PlayGameScreenState extends ConsumerState<PlayGameScreen> {
  DateTime startedAt = DateTime.now();
  Timer? _progressDebounce;
  bool _left = false;

  /// MoodCanvas: "Keep my artwork in sync" as it is now (it can be switched inside the game).
  bool _canvasSync = false;
  PhoneArtworkStore? _artworks;

  /// Read once, before the game starts: the how-to-play card shows on a game's very first launch only.
  late final bool _firstLaunch;

  @override
  void initState() {
    super.initState();
    final repo = ref.read(gamesRepoProvider);
    _firstLaunch = repo.firstLaunch(widget.gameId);
    repo.markSeen(widget.gameId);
  }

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

  /// A game's "Still feeling a lot?" card: leave the game for the chat, the Safe Box or Get support now.
  void _support(String where) {
    final to = const {'chat': '/chat', 'safe_box': '/safebox', 'support': '/support'}[where];
    if (to == null || _left || !mounted) return;
    _left = true;
    GoRouter.of(context).go(to);
  }

  /// A MoodCanvas picture into the Safe Box (kept encrypted on this phone; only its title goes to the server).
  Future<bool> _addToSafeBox(Uint8List png, String title) async {
    try {
      final id = SafeboxEntry.newId();
      await ref.read(safeboxStoreProvider).put(SafeboxEntry(id: id, kind: 'photo', title: title, caption: 'MoodCanvas', bytes: png, mime: 'image/png', createdAt: DateTime.now()));
      try {
        await ref.read(apiProvider).safebox.createSafeboxMeta(SafeboxItemInput(localItemId: id, kind: SafeboxItemInputKindEnum.photo, title: title));
      } catch (_) {}
      return true;
    } catch (_) {
      return false;
    }
  }

  GameHost _host(({GameSettingsData settings, int feelingPromptsLeft, Map<String, dynamic>? progress, bool silent}) start) {
    final repo = ref.read(gamesRepoProvider);
    _canvasSync = start.settings.options['canvasSync'] == true;
    return GameHost(
      settings: start.settings,
      feelingPromptsLeft: start.feelingPromptsLeft,
      progress: start.progress,
      firstLaunch: _firstLaunch,
      startMuted: start.silent,
      onSession: (r) => _session(r),
      onExit: _exit,
      onSupport: _support,
      onSettingsChanged: (s) async {
        _canvasSync = s.options['canvasSync'] == true;
        await repo.saveSettings(s);
        ref.invalidate(gamesSoundProvider); // the hub's switch shows the same setting when the person comes back
      },
      onProgress: (state) {
        _progressDebounce?.cancel();
        _progressDebounce = Timer(const Duration(seconds: 1), () => repo.saveProgress(widget.gameId, state));
      },
      artworks: _artworks ??= PhoneArtworkStore(ref.read(apiProvider).client, syncOn: () => _canvasSync),
      onExportImage: sharePng,
      onAddToSafeBox: _addToSafeBox,
      onSetWallpaper: wallpaperSetter(),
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
            data: (s) => buildGame(g.id, config: Map<String, dynamic>.from(g.config), lang: lang, host: _host(s), mode: widget.mode)!,
          );
        },
      ),
    );
  }
}
