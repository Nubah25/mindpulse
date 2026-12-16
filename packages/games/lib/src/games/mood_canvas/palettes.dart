// Colours: the default box of 24, the 8 mood palettes, and which ones a
// mood or a design category suggests. Suggestions are only offers; nothing
// about the person is ever worked out from the colours they pick.

import 'dart:math';
import 'dart:ui';

import 'document.dart';
import 'svg.dart';

class Palette {
  const Palette(this.id, this.name, this.colors);
  final String id, name;
  final List<int> colors;
}

const defaultPalette = Palette('default', 'Colour box', [
  0xFF1F1D2B, 0xFF5C5B6E, 0xFFA3A2B5, 0xFFFFFFFF, //
  0xFFE5484D, 0xFFF76B8A, 0xFFFF9F68, 0xFFFFC53D, //
  0xFFFFE07A, 0xFFB5E36B, 0xFF5FBF6A, 0xFF2E8B57, //
  0xFF5FD4C4, 0xFF35A7D9, 0xFF3E6FD8, 0xFF233A8C, //
  0xFFA78BFA, 0xFF7C4DCC, 0xFFD38CE0, 0xFFF7C6D9, //
  0xFFC58B5A, 0xFF8A5A3B, 0xFFE9D5B7, 0xFF7A8B6F,
]);

const moodPalettes = <Palette>[
  Palette('calm', 'Calm', [0xFFB8D8E8, 0xFF7FB3D5, 0xFF4F86C6, 0xFFA8D5BA, 0xFF6FB59B, 0xFFE3EEF4, 0xFFC5CBE3, 0xFF8E9AAF]),
  Palette('happy', 'Happy', [0xFFFFD23F, 0xFFFF9F1C, 0xFFFF6B6B, 0xFFF7A1C4, 0xFF4ECDC4, 0xFF7BD389, 0xFF5BA8F5, 0xFFFFF3B0]),
  Palette('peaceful', 'Peaceful', [0xFFDCEDC1, 0xFFA8E6CF, 0xFF88C9BF, 0xFFFFD3B6, 0xFFFFAAA5, 0xFFF4F1DE, 0xFFB5C9C3, 0xFFCBB7D9]),
  Palette('energetic', 'Energetic', [0xFFFF006E, 0xFFFB5607, 0xFFFFBE0B, 0xFF8338EC, 0xFF3A86FF, 0xFF06D6A0, 0xFFEF476F, 0xFF118AB2]),
  Palette('dreamy', 'Dreamy', [0xFFCDB4DB, 0xFFFFC8DD, 0xFFFFAFCC, 0xFFBDE0FE, 0xFFA2D2FF, 0xFFE4C1F9, 0xFF9D8DF1, 0xFFF1E3F3]),
  Palette('pastel', 'Pastel', [0xFFFFB5A7, 0xFFFCD5CE, 0xFFF8EDEB, 0xFFF9DCC4, 0xFFFEC89A, 0xFFD8E2DC, 0xFFB8E0D2, 0xFFC9C9FF]),
  Palette('earthy', 'Earthy', [0xFF606C38, 0xFF283618, 0xFFDDA15E, 0xFFBC6C25, 0xFFA98467, 0xFFE9EDC9, 0xFF6B705C, 0xFFCB997E]),
  Palette('sunset', 'Sunset', [0xFFFFCDB2, 0xFFFFB4A2, 0xFFE5989B, 0xFFB5838D, 0xFF6D6875, 0xFFF9844A, 0xFFF94144, 0xFFF8961E]),
];

Palette paletteById(String id) => id == defaultPalette.id ? defaultPalette : moodPalettes.firstWhere((p) => p.id == id, orElse: () => defaultPalette);

/// The feelings on the home screen, and what each one offers.
class MoodSuggestion {
  const MoodSuggestion(this.mood, this.label, this.category, this.palette);
  final String mood, label, category, palette;
}

const moodSuggestions = <MoodSuggestion>[
  MoodSuggestion('stressed', 'Stressed', 'mandala', 'calm'),
  MoodSuggestion('anxious', 'Anxious', 'ocean', 'peaceful'),
  MoodSuggestion('sad', 'Low', 'cozy', 'sunset'),
  MoodSuggestion('tired', 'Tired', 'landscapes', 'dreamy'),
  MoodSuggestion('okay', 'Okay', 'flowers', 'pastel'),
  MoodSuggestion('happy', 'Happy', 'happy', 'happy'),
];

/// Palettes that suit each design category ("Suggest colors").
const categoryPalettes = <String, List<String>>{
  'flowers': ['pastel', 'happy', 'sunset'],
  'landscapes': ['earthy', 'calm', 'sunset'],
  'animals': ['earthy', 'happy', 'pastel'],
  'space': ['dreamy', 'energetic', 'calm'],
  'butterflies': ['dreamy', 'happy', 'energetic'],
  'cozy': ['sunset', 'earthy', 'pastel'],
  'ocean': ['calm', 'peaceful', 'dreamy'],
  'happy': ['happy', 'energetic', 'pastel'],
  'mandala': ['calm', 'dreamy', 'sunset'],
  'inspirational': ['peaceful', 'pastel', 'calm'],
};

List<Palette> suggestedPalettes(String category) => [for (final id in categoryPalettes[category] ?? const ['calm']) paletteById(id)];

/// "Magic color": one fill for every area that is still empty, from
/// [palette]. Areas that touch try not to share a colour. The same seed gives
/// the same result, so it can be tested and redone.
Map<String, Fill?> magicFills(Design design, Palette palette, Map<String, Fill> current, {int seed = 1}) {
  final rnd = Random(seed);
  final out = <String, Fill?>{};
  final chosen = <String, int>{for (final e in current.entries) e.key: e.value.color};
  final boxes = {for (final r in design.regions) r.id: r.bounds.inflate(2)};
  for (final r in design.regions) {
    if (current.containsKey(r.id)) continue;
    final near = <int>{
      for (final o in design.regions)
        if (o.id != r.id && chosen.containsKey(o.id) && boxes[o.id]!.overlaps(boxes[r.id]!) && !_contains(boxes[o.id]!, boxes[r.id]!)) chosen[o.id]!,
    };
    final options = palette.colors.where((c) => !near.contains(c)).toList();
    final pick = (options.isEmpty ? palette.colors : options)[rnd.nextInt(options.isEmpty ? palette.colors.length : options.length)];
    chosen[r.id] = pick;
    out[r.id] = Fill(pick);
  }
  return out;
}

bool _contains(Rect outer, Rect inner) =>
    outer.left <= inner.left && outer.top <= inner.top && outer.right >= inner.right && outer.bottom >= inner.bottom;

// ---- colour helpers ----

/// "#RRGGBB", "RRGGBB", "#RGB" → ARGB (opaque), or null.
int? parseHex(String s) {
  var h = s.trim().replaceFirst('#', '');
  if (h.length == 3) h = h.split('').map((c) => '$c$c').join();
  if (h.length != 6 || !RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(h)) return null;
  return 0xFF000000 | int.parse(h, radix: 16);
}

String toHex(int argb) => '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Keeps the last [max] colours, newest first, without repeats.
List<int> pushRecent(List<int> recent, int color, {int max = 8}) => [color, ...recent.where((c) => c != color)].take(max).toList();

/// A readable name for a colour, for screen readers ("light blue").
String colorName(int argb) {
  final c = Color(argb);
  final r = c.r, g = c.g, b = c.b;
  final mx = max(r, max(g, b)), mn = min(r, min(g, b));
  final l = (mx + mn) / 2;
  if (mx - mn < 0.08) {
    return l > 0.92 ? 'white' : l < 0.15 ? 'black' : l > 0.6 ? 'light grey' : 'grey';
  }
  final d = mx - mn;
  double h;
  if (mx == r) {
    h = ((g - b) / d) % 6;
  } else if (mx == g) {
    h = (b - r) / d + 2;
  } else {
    h = (r - g) / d + 4;
  }
  h *= 60;
  if (h < 0) h += 360;
  final hue = h < 15 || h >= 340
      ? 'red'
      : h < 40
          ? (l < 0.45 ? 'brown' : 'orange')
          : h < 65
              ? 'yellow'
              : h < 160
                  ? 'green'
                  : h < 195
                      ? 'teal'
                      : h < 250
                          ? 'blue'
                          : h < 290
                              ? 'purple'
                              : 'pink';
  return l > 0.75 ? 'light $hue' : l < 0.3 ? 'dark $hue' : hue;
}
