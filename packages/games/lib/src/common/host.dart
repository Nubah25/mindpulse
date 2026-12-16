import 'dart:typed_data';

import '../core.dart';
import 'artworks.dart';

/// Sound, haptics and per-game options (GET/PUT /games/settings). Saved per person and synced.
class GameSettingsData {
  const GameSettingsData({this.soundOn = true, this.volume = 0.6, this.hapticsOn = true, this.options = const {}});

  /// One sound setting for every game: on/off and one volume (there is no game music).
  final bool soundOn;
  final double volume;
  final bool hapticsOn;

  /// e.g. {'tapToSlice': false, 'canvasSync': false}
  final Map<String, Object?> options;

  GameSettingsData copyWith({bool? soundOn, double? volume, bool? hapticsOn, Map<String, Object?>? options}) => GameSettingsData(
        soundOn: soundOn ?? this.soundOn,
        volume: volume ?? this.volume,
        hapticsOn: hapticsOn ?? this.hapticsOn,
        options: options ?? this.options,
      );

  factory GameSettingsData.fromJson(Map<String, dynamic> j) => GameSettingsData(
        soundOn: j['soundOn'] != false,
        // `effectsVolume`: settings cached by an older version of the app.
        volume: ((j['volume'] ?? j['effectsVolume']) as num?)?.toDouble() ?? 0.6,
        hapticsOn: j['hapticsOn'] != false,
        options: j['options'] is Map ? Map<String, Object?>.from(j['options'] as Map) : const {},
      );

  Map<String, Object?> toJson() => {'soundOn': soundOn, 'volume': volume, 'hapticsOn': hapticsOn, 'options': options};
}

/// What the host app (phone or web portal) gives a game, and how the game talks back. The games never call the
/// API themselves: the host logs sessions (with its offline queue), saves settings and progress, and closes.
class GameHost {
  const GameHost({
    this.settings = const GameSettingsData(),
    this.feelingPromptsLeft = 0,
    this.progress,
    this.firstLaunch = false,
    this.startMuted = false,
    this.softerEffects = false,
    required this.onSession,
    required this.onExit,
    this.onCheckpoint,
    this.onSettingsChanged,
    this.onProgress,
    this.onSupport,
    this.artworks,
    this.onExportImage,
    this.onAddToSafeBox,
    this.onSetWallpaper,
  });

  final GameSettingsData settings;

  /// "How do you feel now?" may be offered at most twice a day across all games; this is what's left today.
  final int feelingPromptsLeft;

  /// This game's saved progress (resume where the person left off), if any.
  final Map<String, dynamic>? progress;

  /// The first time this game is opened on this device: "How to play" shows by itself (only that once).
  final bool firstLaunch;

  /// The phone is on silent or Do Not Disturb: this visit starts muted. The saved setting is left as it is, and
  /// the person can still turn sound on.
  final bool startMuted;

  /// The person's music (the Music feature) keeps playing during the game: effects play at half volume beneath it.
  final bool softerEffects;

  /// Log one finished (or left) session. Called once per session; "Play again" starts a new one.
  final void Function(GameResult result) onSession;

  /// Leave the game (back to the Games hub).
  final void Function() onExit;

  /// The session so far, every [GameShell.checkpointEvery] and when the app or tab is hidden. The host keeps the
  /// latest one as a draft, so a session isn't lost if the tab is closed or the app is killed; [onSession] for the
  /// same session replaces it. Null: no checkpoints.
  final void Function(GameResult result)? onCheckpoint;

  final void Function(GameSettingsData settings)? onSettingsChanged;
  final void Function(Map<String, dynamic> state)? onProgress;

  /// Open a place to get support from inside a game (Fresh Slash's "Still feeling a lot?" card): `chat` (talk to
  /// MindPulse), `safe_box`, or `support` (Get support now). The host leaves the game and goes there. Null: the
  /// card offers only "Not now".
  final void Function(String where)? onSupport;

  /// MoodCanvas's My Gallery. Null: pictures live only as long as the game is open.
  final ArtworkStore? artworks;

  /// Save or share a picture as a PNG file ([name] without extension). Returns whether it worked.
  final Future<bool> Function(Uint8List png, String name)? onExportImage;

  /// Put a picture in the person's Safe Box (kept encrypted on their device). Null: the button is hidden.
  final Future<bool> Function(Uint8List png, String title)? onAddToSafeBox;

  /// Android only: set a picture as the phone's wallpaper. Null elsewhere (the button is hidden).
  final Future<bool> Function(Uint8List png)? onSetWallpaper;

  /// A host for games run without one (package tests, the old single-callback hosts): [done] both logs and exits.
  factory GameHost.legacy(GameDone done) {
    GameResult? pending;
    return GameHost(
      onSession: (r) => pending = r,
      onExit: () => done(pending ?? const GameResult(completed: false, metrics: {})),
    );
  }
}
