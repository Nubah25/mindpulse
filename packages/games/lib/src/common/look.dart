import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Each game's colour identity (the same values the API sends as `colorTokens`; these are the built-in fallback).
class GameLook {
  const GameLook(this.from, this.to, this.ink);
  final Color from, to;

  /// Text drawn on the gradient (≥ 4.5:1 on both ends).
  final Color ink;

  LinearGradient get gradient => LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [from, to]);

  static const _looks = {
    'echoes_of_joy': GameLook(Color(0xFFFFD8C2), Color(0xFFF7B9C4), Color(0xFF3A2A2E)), // warm peach → soft rose
    'mindword': GameLook(Color(0xFFB9D7CE), Color(0xFFC8F0DF), Color(0xFF1F3C3A)), // sage → mint
    'candy_bloom': GameLook(Color(0xFFF9C6DA), Color(0xFFD9C8F3), Color(0xFF3B2747)), // pink → lavender
    'fresh_slash': GameLook(Color(0xFFFFB8A1), Color(0xFFFFE38A), Color(0xFF4A2A12)), // coral → sunny yellow
    'mood_canvas': GameLook(Color(0xFFBFE0F7), Color(0xFFD8CBF2), Color(0xFF1E2F4A)), // sky blue → lilac
  };

  static GameLook of(String id) => _looks[id] ?? const GameLook(Color(0xFFDCEBE6), Color(0xFFF4EFE6), Color(0xFF1D2329));

  /// From the API's colorTokens ({"from":"#FFD8C2","to":"#F7B9C4","ink":"#3A2A2E"}), falling back to the built-in look.
  static GameLook fromTokens(String id, Map<String, dynamic>? tokens) {
    final base = of(id);
    Color? hex(Object? v) {
      if (v is! String || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(v)) return null;
      return Color(0xFF000000 | int.parse(v.substring(1), radix: 16));
    }

    return GameLook(hex(tokens?['from']) ?? base.from, hex(tokens?['to']) ?? base.to, hex(tokens?['ink']) ?? base.ink);
  }
}

/// A game's original illustrated thumbnail (assets/thumbnails/<id>.svg) on its gradient. The same SVG files are
/// used by the web portal, so the art never differs between platforms.
class GameThumbnail extends StatelessWidget {
  const GameThumbnail(this.id, {super.key, this.look, this.radius = 20, this.height});
  final String id;
  final GameLook? look;
  final double radius;
  final double? height;

  static const ids = {'echoes_of_joy', 'mindword', 'candy_bloom', 'fresh_slash', 'mood_canvas'};

  @override
  Widget build(BuildContext context) {
    final l = look ?? GameLook.of(id);
    return ExcludeSemantics(
      child: Container(
        height: height,
        decoration: BoxDecoration(gradient: l.gradient, borderRadius: BorderRadius.circular(radius)),
        child: AspectRatio(
          aspectRatio: 16 / 10,
          child: ids.contains(id) ? SvgPicture.asset('packages/mindpulse_games/assets/thumbnails/$id.svg', fit: BoxFit.contain) : const SizedBox(),
        ),
      ),
    );
  }
}
