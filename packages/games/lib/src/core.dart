import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'common/host.dart';

/// What a finished (or left) game session reports back to the host app. The host logs it with
/// POST /games/sessions; `freeText` goes through the server's crisis pipeline for the games that collect it.
class GameResult {
  const GameResult({required this.completed, required this.metrics, this.freeText, this.mode, this.feelingAfter});

  final bool completed;
  final Map<String, Object> metrics;
  final String? freeText;

  /// The game's mode (e.g. 'classic', 'zen').
  final String? mode;

  /// "How do you feel now?" after playing: 1 (low) … 5 (good), if answered.
  final int? feelingAfter;

  GameResult copyWith({Map<String, Object>? metrics, int? feelingAfter, String? mode}) =>
      GameResult(completed: completed, metrics: metrics ?? this.metrics, freeText: freeText, mode: mode ?? this.mode, feelingAfter: feelingAfter ?? this.feelingAfter);

  Map<String, Object?> toJson() => {
        'completed': completed,
        'metrics': metrics,
        if (freeText != null && freeText!.trim().isNotEmpty) 'freeText': freeText,
        if (mode != null) 'mode': mode,
        if (feelingAfter != null) 'feelingAfter': feelingAfter,
      };
}

typedef GameDone = void Function(GameResult result);

/// Everything a game needs from the host.
class GameContext {
  GameContext({required this.config, required this.lang, required this.onDone, GameHost? host, this.mode}) : host = host ?? GameHost.legacy(onDone);

  /// Admin-editable content from GET /games (`config`).
  final Map<String, dynamic> config;

  /// 'en' or 'bn'.
  final String lang;

  /// Older hosts: log and close in one call. New hosts pass [host] instead.
  final GameDone onDone;

  /// Settings, saved progress, and how the game logs sessions and exits.
  final GameHost host;

  /// The mode chosen on the game's intro sheet (e.g. 'classic', 'zen'), or null for the game's default.
  final String? mode;

  bool get bn => lang == 'bn';
  String t(String en, String bn) => this.bn ? bnDigits(bn) : en;

  /// A number as people read it in the game's language (Bangla digits in Bangla).
  String n(num v) => bn ? bnDigits('$v') : '$v';

  /// The digits in [s] as people read them in the game's language ("1:05" → "১:০৫" in Bangla).
  String digits(String s) => bn ? bnDigits(s) : s;

  /// Bangla digits for the numbers in Bangla text, so "বাগান 12" reads "বাগান ১২". Colour codes (#3E6FD8) stay as
  /// they are: they are typed in Latin characters.
  static String bnDigits(String s) => s.replaceAllMapped(RegExp(r'#[0-9A-Fa-f]{6}\b|[0-9]'), (m) {
        final d = m[0]!;
        return d.length == 1 ? '০১২৩৪৫৬৭৮৯'[d.codeUnitAt(0) - 48] : d;
      });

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
