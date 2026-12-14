/// The MindPulse games (Flutter + Flame), shared by the mobile app and the web portal's embed. Content comes
/// from GET /games (`config`); each game reports a [GameResult] the host logs with POST /games/sessions.
///
/// The Games section has exactly five games, in this order: Echoes of Joy, MindWord, Candy Bloom, Fresh Slash
/// and MoodCanvas. The four new ones are added here as each is built; until then only Echoes of Joy is listed.
library;

import 'package:flutter/widgets.dart';

import 'src/core.dart';
import 'src/games/echoes_of_joy.dart';

export 'src/core.dart' show GameResult, GameDone, GameContext, AmbientSound, Calm;

/// Playable game ids, in the order the hub shows them.
const gameIds = ['echoes_of_joy'];

/// Builds the game for [id], or null for an id that isn't (or is no longer) a game — the host then shows the
/// hub with a gentle "This game has been retired" note instead.
Widget? buildGame(String id, {required Map<String, dynamic> config, required String lang, required GameDone onDone, Key? key}) {
  final ctx = GameContext(config: config, lang: lang, onDone: onDone);
  return switch (id) {
    'echoes_of_joy' => EchoesOfJoyGame(ctx, key: key),
    _ => null,
  };
}
