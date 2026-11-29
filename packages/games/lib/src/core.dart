import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

/// What a finished (or abandoned) game reports back to the host app. The host
/// logs it with POST /games/{id}/sessions; `freeText` goes through the server's
/// crisis pipeline for the games that collect it.
class GameResult {
  const GameResult({required this.completed, required this.metrics, this.freeText});

  final bool completed;
  final Map<String, Object> metrics;
  final String? freeText;

  Map<String, Object?> toJson() => {'completed': completed, 'metrics': metrics, if (freeText != null && freeText!.trim().isNotEmpty) 'freeText': freeText};
}

typedef GameDone = void Function(GameResult result);

/// Everything a game needs from the host.
class GameContext {
  const GameContext({required this.config, required this.lang, required this.onDone});

  /// Admin-editable content from GET /games (`config`).
  final Map<String, dynamic> config;

  /// 'en' or 'bn'.
  final String lang;
  final GameDone onDone;

  bool get bn => lang == 'bn';
  String t(String en, String bn) => this.bn ? bn : en;

  List<String> strings(String key, List<String> fallback) {
    final v = config[key];
    return v is List ? v.map((e) => '$e').toList() : fallback;
  }

  int integer(String key, int fallback) {
    final v = config[key];
    return v is num ? v.round() : fallback;
  }
}

/// Calm palette, shared with the web portal and the app (sage, sand, rose).
class Calm {
  static const sage = Color(0xFF2F6F6A);
  static const sageDeep = Color(0xFF1F3C3A);
  static const sageLight = Color(0xFFDCEBE6);
  static const sand = Color(0xFFFBF9F5);
  static const sand2 = Color(0xFFF4EFE6);
  static const rose = Color(0xFFC4564B);
  static const ink = Color(0xFF1D2329);
  static const night = Color(0xFF16213A);
  static const nightDeep = Color(0xFF0B1224);
  static const gold = Color(0xFFF6D58E);
}

/// The frame every game sits in: title, a gentle "I'm done" exit, and the body.
class GameFrame extends StatelessWidget {
  const GameFrame({super.key, required this.title, required this.child, required this.onExit, this.dark = false, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget child;
  final VoidCallback onExit;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? Colors.white : Calm.ink;
    return Material(
      color: dark ? Calm.nightDeep : Calm.sand,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: dark ? Colors.white : Calm.sageDeep)),
                        if (subtitle != null) Text(subtitle!, style: TextStyle(fontSize: 15, color: fg.withValues(alpha: 0.7))),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                    onPressed: onExit,
                    iconSize: 28,
                    color: fg.withValues(alpha: 0.75),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// Large, rounded primary button used across the games (≥ 56 dp tall).
class CalmButton extends StatelessWidget {
  const CalmButton({super.key, required this.label, required this.onPressed, this.secondary = false, this.dark = false, this.icon});

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool secondary;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(28));
    const size = Size(64, 56);
    const text = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);
    if (secondary) {
      return OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: size, shape: shape, textStyle: text,
          foregroundColor: dark ? Colors.white : Calm.sageDeep,
          side: BorderSide(color: dark ? Colors.white54 : Calm.sageLight, width: 2),
        ),
        child: _content,
      );
    }
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: size, shape: shape, textStyle: text,
        backgroundColor: dark ? Calm.gold : Calm.sage, foregroundColor: dark ? Calm.nightDeep : Colors.white,
        disabledBackgroundColor: dark ? Colors.white24 : Calm.sageLight, disabledForegroundColor: dark ? Colors.white60 : Calm.sageDeep.withValues(alpha: 0.6),
      ),
      child: _content,
    );
  }

  Widget get _content => icon == null
      ? Text(label)
      : Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 22), const SizedBox(width: 8), Flexible(child: Text(label, overflow: TextOverflow.ellipsis))]);
}

/// A short "well done" screen shown at the end of every game.
class GameFinished extends StatelessWidget {
  const GameFinished({super.key, required this.message, required this.onClose, required this.closeLabel, this.dark = false, this.extra});

  final String message;
  final String closeLabel;
  final VoidCallback onClose;
  final bool dark;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.spa_rounded, size: 56, color: dark ? Calm.gold : Calm.sage),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center, style: TextStyle(fontSize: 20, height: 1.4, color: dark ? Colors.white : Calm.ink)),
            if (extra != null) ...[const SizedBox(height: 20), extra!],
            const SizedBox(height: 28),
            SizedBox(width: 260, child: CalmButton(label: closeLabel, onPressed: onClose, dark: dark)),
          ],
        ),
      ),
    );
  }
}

/// Looping ambient sound from the package's own generated assets.
/// Audio failures (no device, autoplay rules, tests) never break a game.
class AmbientSound {
  static bool enabled = true;
  final Map<String, AudioPlayer> _players = {};

  static const available = {'rain', 'stream', 'waves', 'wind', 'birds', 'cafe', 'market'};

  Future<void> play(String name, {double volume = 0.6}) async {
    if (!enabled || !available.contains(name) || _players.containsKey(name)) return;
    try {
      final p = AudioPlayer()..audioCache = AudioCache(prefix: 'packages/mindpulse_games/assets/sounds/');
      _players[name] = p;
      await p.setReleaseMode(ReleaseMode.loop);
      await p.setVolume(volume);
      await p.play(AssetSource('$name.wav'));
    } catch (_) {
      _players.remove(name);
    }
  }

  Future<void> stop(String name) async {
    final p = _players.remove(name);
    if (p == null) return;
    try {
      await p.stop();
      await p.dispose();
    } catch (_) {}
  }

  bool isPlaying(String name) => _players.containsKey(name);

  Future<void> stopAll() async {
    for (final n in _players.keys.toList()) {
      await stop(n);
    }
  }
}

/// Built-in icons for the ambient sounds (bundled with the app — no emoji font needed).
const soundIcons = <String, IconData>{
  'rain': Icons.water_drop_rounded, 'birds': Icons.flutter_dash, 'stream': Icons.waves_rounded, 'waves': Icons.tsunami_rounded,
  'wind': Icons.air_rounded, 'cafe': Icons.local_cafe_rounded, 'market': Icons.storefront_rounded,
};

/// Mean and (population) standard deviation.
({double mean, double std}) stats(List<num> xs) {
  if (xs.isEmpty) return (mean: 0, std: 0);
  final m = xs.fold<double>(0, (s, x) => s + x) / xs.length;
  final v = xs.fold<double>(0, (s, x) => s + (x - m) * (x - m)) / xs.length;
  return (mean: m, std: math.sqrt(v));
}

double round(double x, [int places = 3]) {
  final f = math.pow(10, places);
  return (x * f).round() / f;
}

/// Tracks when a game started so every result carries consistent timing.
class GameClock {
  final DateTime startedAt = DateTime.now();
  int get elapsedMs => DateTime.now().difference(startedAt).inMilliseconds;
  int get elapsedSeconds => (elapsedMs / 1000).round();
}
