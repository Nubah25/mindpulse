/// The MindPulse games (Flutter + Flame), shared by the mobile app and the web portal's embed. Content comes
/// from GET /games (`config`); each game reports a [GameResult] the host logs with POST /games/sessions.
///
/// The Games section has exactly five games, in this order: Echoes of Joy, MindWord, Candy Bloom, Fresh Slash
/// and MoodCanvas.
library;

import 'package:flutter/widgets.dart';

import 'src/common/host.dart';
import 'src/core.dart';
import 'src/games/candy_bloom/candy_bloom.dart';
import 'src/games/echoes_of_joy.dart';
import 'src/games/fresh_slash/fresh_slash.dart';
import 'src/games/mindword/mindword.dart';
import 'src/games/mood_canvas/mood_canvas.dart';

export 'src/common/artworks.dart' show Artwork, ArtworkMeta, ArtworkStore, MemoryArtworkStore;
export 'src/common/host.dart' show GameHost, GameSettingsData;
export 'src/games/candy_bloom/check.dart' show checkLevel, LevelCheck;
export 'src/games/candy_bloom/engine.dart' show Level;
export 'src/games/fresh_slash/fresh_slash.dart' show needsSupportCard;
export 'src/common/look.dart' show GameLook, GameLogo;
export 'src/common/shell.dart' show GameShell, ShellController, SoftStat;
export 'src/common/sound.dart' show GameSound;
export 'src/core.dart' show GameResult, GameDone, GameContext, Calm;

/// Playable game ids, in the order the hub shows them.
const gameIds = ['echoes_of_joy', 'mindword', 'candy_bloom', 'fresh_slash', 'mood_canvas'];

/// Builds the game for [id], or null for an id that isn't (or is no longer) a game — the host then shows the
/// hub with a gentle "This game has been retired" note instead.
///
/// New hosts pass [host] (settings, progress, session logging with an offline queue, exit). [onDone] is the
/// older single callback (log + close), still used when no host is given. [mode] is the mode picked on the
/// intro sheet; a game ignores a mode it doesn't have.
Widget? buildGame(String id, {required Map<String, dynamic> config, required String lang, GameDone? onDone, GameHost? host, String? mode, Key? key}) {
  assert(onDone != null || host != null, 'Pass a host (or the older onDone callback)');
  final ctx = GameContext(config: config, lang: lang, onDone: onDone ?? (_) {}, host: host, mode: mode);
  return switch (id) {
    'echoes_of_joy' => EchoesOfJoyGame(ctx, key: key),
    'mindword' => MindWordGame(ctx, key: key),
    'candy_bloom' => CandyBloomGame(ctx, key: key),
    'fresh_slash' => FreshSlashGame(ctx, key: key),
    'mood_canvas' => MoodCanvasGame(ctx, key: key),
    _ => null,
  };
}
