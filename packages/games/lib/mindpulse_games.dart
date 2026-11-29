/// The ten MindPulse calming games (Flutter + Flame), shared by the mobile app
/// and the web portal's embed. Content comes from GET /games (`config`); each
/// game reports a [GameResult] the host logs with POST /games/{id}/sessions.
library;

import 'package:flutter/widgets.dart';

import 'src/core.dart';
import 'src/games/breathsync.dart';
import 'src/games/echo_dialogue.dart';
import 'src/games/echoes_of_joy.dart';
import 'src/games/gratitude.dart';
import 'src/games/grounding.dart';
import 'src/games/lantern_drift.dart';
import 'src/games/perspective_lens.dart';
import 'src/games/soundscape.dart';
import 'src/games/thought_cloud.dart';
import 'src/games/tiny_steps_garden.dart';

export 'src/core.dart' show GameResult, GameDone, GameContext, AmbientSound, Calm;

/// Game ids, in the order the catalogue is seeded.
const gameIds = [
  'breathsync', 'thought_cloud_sorter', 'echoes_of_joy', 'lantern_drift', 'tiny_steps_garden',
  'perspective_lens', 'grounding_54321', 'gratitude_constellation', 'echo_dialogue', 'soundscape_weaver',
];

/// Builds the game for [id], or null for an unknown id.
Widget? buildGame(String id, {required Map<String, dynamic> config, required String lang, required GameDone onDone, Key? key}) {
  final ctx = GameContext(config: config, lang: lang, onDone: onDone);
  return switch (id) {
    'breathsync' => BreathSyncGame(ctx, key: key),
    'thought_cloud_sorter' => ThoughtCloudGame(ctx, key: key),
    'echoes_of_joy' => EchoesOfJoyGame(ctx, key: key),
    'lantern_drift' => LanternDriftGame(ctx, key: key),
    'tiny_steps_garden' => TinyStepsGardenGame(ctx, key: key),
    'perspective_lens' => PerspectiveLensGame(ctx, key: key),
    'grounding_54321' => GroundingGame(ctx, key: key),
    'gratitude_constellation' => GratitudeGame(ctx, key: key),
    'echo_dialogue' => EchoDialogueGame(ctx, key: key),
    'soundscape_weaver' => SoundscapeGame(ctx, key: key),
    _ => null,
  };
}
