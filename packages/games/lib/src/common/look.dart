import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Each game's colour identity: the two-colour gradient of its logo (start → end), and an ink for text on it.
/// These are the same values the API sends as `colorTokens` (from/to/ink) and the web's `game.<id>.start/end`
/// tokens; the ones here are the built-in fallback.
class GameLook {
  const GameLook(this.from, this.to, this.ink);
  final Color from, to;

  /// Text drawn on the gradient (≥ 4.5:1 on both ends).
  final Color ink;

  Color get start => from;
  Color get end => to;

  LinearGradient get gradient => LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [from, to]);

  /// A very light tint of the gradient over [surface] (about 11%), for cards behind the logo.
  LinearGradient tint(Color surface, {double amount = 0.11}) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color.alphaBlend(from.withValues(alpha: amount), surface), Color.alphaBlend(to.withValues(alpha: amount), surface)],
      );

  static const _looks = {
    'echoes_of_joy': GameLook(Color(0xFFF9BE9E), Color(0xFFEC8EA8), Color(0xFF3A2A2E)),
    'mindword': GameLook(Color(0xFFAEDABF), Color(0xFF5DAA98), Color(0xFF1F3C3A)),
    'candy_bloom': GameLook(Color(0xFFF7A9C4), Color(0xFFB7A2EA), Color(0xFF3B2747)),
    'fresh_slash': GameLook(Color(0xFFFF9F80), Color(0xFFFFD26C), Color(0xFF4A2A12)),
    'mood_canvas': GameLook(Color(0xFF9CD2F2), Color(0xFFC0A6EE), Color(0xFF1E2F4A)),
  };

  static GameLook of(String id) => _looks[id] ?? const GameLook(Color(0xFFDCEBE6), Color(0xFFF4EFE6), Color(0xFF1D2329));

  /// From the API's colorTokens ({"from":"#F9BE9E","to":"#EC8EA8","ink":"#3A2A2E"}), falling back to the built-in look.
  static GameLook fromTokens(String id, Map<String, dynamic>? tokens) {
    final base = of(id);
    Color? hex(Object? v) {
      if (v is! String || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(v)) return null;
      return Color(0xFF000000 | int.parse(v.substring(1), radix: 16));
    }

    return GameLook(hex(tokens?['from']) ?? base.from, hex(tokens?['to']) ?? base.to, hex(tokens?['ink']) ?? base.ink);
  }
}

/// A game's logo (assets/logos/<file>.svg, the same files the web portal uses, copied from assets/games/logos by
/// `npm run sync:logos`). Decorative by default, since it sits next to the game's name; give [label] where the
/// logo stands alone. Below 32 dp the MindWord sparkle and the Fresh Slash juice drops are left out. A game
/// that has no logo (a retired one) gets a neutral grey placeholder.
class GameLogo extends StatelessWidget {
  const GameLogo(this.id, {super.key, this.size = 64, this.label});
  final String id;
  final double size;
  final String? label;

  /// Game id → logo file.
  static const files = {
    'echoes_of_joy': 'echoes-of-joy',
    'mindword': 'mindword',
    'candy_bloom': 'candy-bloom',
    'fresh_slash': 'fresh-slash',
    'mood_canvas': 'moodcanvas',
  };
  static const _smallVariants = {'mindword', 'fresh-slash'};

  static String? assetFor(String id, {double size = 64}) {
    final f = files[id];
    if (f == null) return null;
    final small = size < 32 && _smallVariants.contains(f);
    return 'packages/mindpulse_games/assets/logos/$f${small ? '-small' : ''}.svg';
  }

  /// Load every logo once at start-up, so the hub never shows empty boxes while they decode.
  static Future<void> precache() async {
    for (final id in files.keys) {
      for (final size in const [64.0, 24.0]) {
        final loader = SvgAssetLoader(assetFor(id, size: size)!);
        try {
          await svg.cache.putIfAbsent(loader.cacheKey(null), () => loader.loadBytes(null));
        } catch (_) {}
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final asset = assetFor(id, size: size);
    final Widget picture = asset == null
        ? Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: const Color(0xFFD5D9DC), borderRadius: BorderRadius.circular(size * 26 / 96)),
            child: Icon(Icons.sports_esports_rounded, size: size * 0.5, color: const Color(0xFF8A9298)),
          )
        : SvgPicture.asset(asset, width: size, height: size, excludeFromSemantics: true);
    return label == null ? ExcludeSemantics(child: picture) : Semantics(image: true, label: label, child: ExcludeSemantics(child: picture));
  }
}
