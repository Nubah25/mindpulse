import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';
import 'package:mindpulse_games/mindpulse_games.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/widgets.dart';
import '../music/player.dart' show musicPlayerProvider;
import '../safebox/safebox_store.dart';
import '../safebox/safebox_sync.dart';
import 'artworks.dart';
import 'device_sound.dart';
import 'games_api.dart';
import 'games_hub.dart';

export 'games_hub.dart' show GamesScreen, gameCatalogueProvider, gamesSoundProvider, moodSuggestions, suggestedGame, continueFrom, retiredModeRedirect;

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
  /// The client id of the session being played: its drafts and the finished session share it.
  String _clientId = newClientId();
  Timer? _progressDebounce;

  /// Progress waiting for its debounced save; sent at once if the screen closes first (e.g. Emergency Support).
  Map<String, dynamic>? _pendingProgress;
  late final GamesRepo _repo = ref.read(gamesRepoProvider);

  /// The person's music: asked about (once) before the game starts if it is playing.
  late final ProviderContainer _container = ProviderScope.containerOf(context, listen: false);
  bool _musicDecided = false;
  bool _pausedMusic = false;
  bool _softerEffects = false;
  bool _left = false;

  /// MoodCanvas: "Keep my artwork in sync" as it is now (it can be switched inside the game).
  bool _canvasSync = false;
  PhoneArtworkStore? _artworks;

  /// Read once, before the game starts: the how-to-play card shows on a game's very first launch only.
  late final bool _firstLaunch;

  @override
  void initState() {
    super.initState();
    enterGameScreen(widget.gameId);
    WidgetsBinding.instance.addPostFrameCallback((_) => _decideMusic());
    final repo = _repo;
    _firstLaunch = repo.firstLaunch(widget.gameId);
    repo.markSeen(widget.gameId);
  }

  /// Music from the Music feature is playing: pause it for the game, or keep it and play effects softer beneath it.
  /// The first time, ask; after that, do what the person chose.
  Future<void> _decideMusic() async {
    if (!mounted) return;
    // (Only if the player exists: no audio player is made just to ask.)
    if (_container.exists(musicPlayerProvider) && _container.read(musicPlayerProvider).playing) {
      final prefs = ref.read(prefsProvider);
      var choice = prefs.getString(musicChoiceKey);
      if (choice == null) {
        choice = await askAboutMusic(context, ref.read(tProvider));
        if (choice != null) await prefs.setString(musicChoiceKey, choice);
      }
      if (choice == 'pause') {
        await _container.read(musicPlayerProvider.notifier).pause();
        _pausedMusic = true;
      } else {
        _softerEffects = true;
      }
    }
    if (mounted) setState(() => _musicDecided = true);
  }

  @override
  void dispose() {
    leaveGameScreen();
    // The music we paused for the game carries on.
    if (_pausedMusic && !_container.read(musicPlayerProvider).playing) unawaited(_container.read(musicPlayerProvider.notifier).toggle());
    _progressDebounce?.cancel();
    final pending = _pendingProgress;
    if (pending != null) unawaited(_repo.saveProgress(widget.gameId, pending));
    // Left without the finished session (a deep link, the system closing the screen): its draft is queued. The
    // shared client id means it can't be counted twice if the session was logged after all.
    unawaited(_repo.queueDraft(_clientId).then((_) => _repo.flush()));
    super.dispose();
  }

  Future<void> _session(GameResult r) async {
    final clientId = _clientId;
    final started = startedAt;
    startedAt = DateTime.now(); // "Play again" starts a new session
    _clientId = newClientId();
    final res = await ref.read(gamesRepoProvider).record(widget.gameId, started, r, clientId: clientId);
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

  /// A MoodCanvas picture into the Safe Box (kept encrypted on this phone; only its title goes to the server).
  Future<bool> _addToSafeBox(Uint8List png, String title) async {
    try {
      await saveToSafebox(ref, SafeboxEntry(id: SafeboxEntry.newId(), kind: 'photo', title: title, caption: 'MoodCanvas', bytes: png, mime: 'image/png', createdAt: DateTime.now()));
      return true;
    } catch (e) {
      debugPrint('MindPulse: a picture could not be added to the Safe Box (${e.runtimeType})');
      return false; // MoodCanvas says it wasn't saved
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
      softerEffects: _softerEffects,
      onSession: (r) => _session(r),
      onCheckpoint: (r) => unawaited(repo.saveDraft(widget.gameId, startedAt, r, _clientId)),
      onExit: _exit,
      onSettingsChanged: (s) async {
        _canvasSync = s.options['canvasSync'] == true;
        await repo.saveSettings(s);
        ref.invalidate(gamesSoundProvider); // the hub's switch shows the same setting when the person comes back
      },
      onProgress: (state) {
        _pendingProgress = state;
        _progressDebounce?.cancel();
        _progressDebounce = Timer(const Duration(seconds: 1), () {
          _pendingProgress = null;
          repo.saveProgress(widget.gameId, state);
        });
      },
      artworks: _artworks ??= PhoneArtworkStore(ref.read(apiProvider).client, userId: ref.read(sessionProvider).valueOrNull?.id, syncOn: () => _canvasSync),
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
    final loading = GameLoading(gameId: widget.gameId, label: t('common.loading'));
    return Scaffold(
      body: catalogue.when(
        loading: () => loading,
        error: (e, _) => GameLoadProblem(message: friendlyError(e, t), onRetry: () => ref.invalidate(gameCatalogueProvider), onClose: _exit),
        data: (list) {
          final g = list.where((x) => x.id == widget.gameId).firstOrNull;
          if (g == null || !gameIds.contains(g.id)) {
            // An old link or deep link to a game that has been retired: back to the hub with a gentle note.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) GoRouter.of(context).go('/games?retired=1');
            });
            return const SizedBox.shrink();
          }
          if (!_musicDecided) return loading;
          return start.when(
            loading: () => loading,
            error: (e, _) => GameLoadProblem(message: friendlyError(e, t), onRetry: () => ref.invalidate(_gameStartProvider(widget.gameId)), onClose: _exit),
            data: (s) => buildGame(g.id, config: Map<String, dynamic>.from(g.config), lang: lang, host: _host(s), mode: widget.mode)!,
          );
        },
      ),
    );
  }
}

/// Phones narrower than this (shortest side, logical pixels) count as phones; wider ones are tablets.
const tabletShortestSide = 600.0;

/// Android: a game runs full screen (a swipe from the edge shows the system bars for a moment) and, on a phone,
/// stays upright. MoodCanvas may rotate, and tablets keep every orientation.
void enterGameScreen(String gameId, {TargetPlatform? platform, Size? screen}) {
  if ((platform ?? defaultTargetPlatform) != TargetPlatform.android) return;
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  final size = screen ?? view.physicalSize / view.devicePixelRatio;
  final phone = size.shortestSide < tabletShortestSide;
  if (phone && gameId != 'mood_canvas') {
    unawaited(SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]));
  }
}

/// Back to the app's usual edge-to-edge layout, in any orientation.
void leaveGameScreen({TargetPlatform? platform}) {
  if ((platform ?? defaultTargetPlatform) != TargetPlatform.android) return;
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  unawaited(SystemChrome.setPreferredOrientations(const []));
}

/// A game that can't open: why, Try again, and a way back.
class GameLoadProblem extends ConsumerWidget {
  const GameLoadProblem({super.key, required this.message, required this.onRetry, required this.onClose});
  final String message;
  final VoidCallback onRetry, onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ErrorBanner(message, onRetry: onRetry),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onClose, child: Text(ref.watch(tProvider)('common.back'))),
            ]),
          ),
        ),
      );
}

/// While a game gets ready: its logo, breathing softly (a plain logo when Reduce motion is on).
class GameLoading extends StatefulWidget {
  const GameLoading({super.key, required this.gameId, required this.label});
  final String gameId;
  final String label;

  @override
  State<GameLoading> createState() => _GameLoadingState();
}

class _GameLoadingState extends State<GameLoading> with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _glow.value = 1;
    } else if (!_glow.isAnimating) {
      _glow.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: widget.label,
        liveRegion: true,
        child: Center(
          child: FadeTransition(
            opacity: Tween(begin: 0.45, end: 1.0).animate(CurvedAnimation(parent: _glow, curve: Curves.easeInOut)),
            child: ExcludeSemantics(child: GameLogo(widget.gameId, size: 96)),
          ),
        ),
      );
}

/// The answer to "Pause your music while playing?" ('pause' or 'keep'), asked once.
const musicChoiceKey = 'games.musicChoice';

/// "Pause your music while playing?" Returns 'pause', 'keep', or null if dismissed (asked again next time).
Future<String?> askAboutMusic(BuildContext context, String Function(String key) t) => showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('games.musicAsk.title')),
        content: Text(t('games.musicAsk.body')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, 'keep'), child: Text(t('games.musicAsk.keep'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'pause'), child: Text(t('games.musicAsk.pause'))),
        ],
      ),
    );
