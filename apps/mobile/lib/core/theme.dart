import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'i18n.dart';

/// Calm palette shared with the web portal: sage primary, warm sand, soft rose for support.
class MpColors {
  static const sage = Color(0xFF2F6F6A);
  /// assets/brand/brand.json: behind the logo (launch screen), light and dark.
  static const logoBackground = Color(0xFFF3F7F5);
  static const darkBackground = Color(0xFF12161A);
  static const sageLight = Color(0xFFDCEBE6);
  static const sand = Color(0xFFFBF9F5);
  static const rose = Color(0xFFA8443A);
  static const roseLight = Color(0xFFFDF3F2);
  /// Rose for text/icons drawn straight on the page or a card: the deep rose fails contrast on dark
  /// surfaces, so dark mode uses a lighter one (≥ 4.5:1 on both).
  static Color roseText(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? const Color(0xFFF2A49B) : rose;

  // Companion support bar: calm tints, never alarming (same as the web). Text on tint ≥ 4.5:1.
  static const helplineTint = Color(0xFFE3F1F4);
  static const helplineInk = Color(0xFF1F5D6B);
  static const helplineTintDark = Color(0xFF173840);
  static const helplineInkDark = Color(0xFFBFE6EE);
  static const safeboxTint = Color(0xFFEFEAFA);
  static const safeboxInk = Color(0xFF4B3A7A);
  static const safeboxTintDark = Color(0xFF2B2540);
  static const safeboxInkDark = Color(0xFFD9CFF5);
}

ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: MpColors.sage,
    brightness: brightness,
    surface: brightness == Brightness.light ? MpColors.sand : const Color(0xFF12161A),
  );
  final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(18));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    // Bangla text falls back to the bundled Hind Siliguri, so conjuncts render the same on every phone.
    fontFamilyFallback: const ['HindSiliguri'],
    scaffoldBackgroundColor: scheme.surface,
    visualDensity: VisualDensity.standard,
    // Large touch targets everywhere (≥ 48dp, primary actions 56dp).
    materialTapTargetSize: MaterialTapTargetSize.padded,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(64, 56), shape: rounded, textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(64, 56), shape: rounded, textStyle: const TextStyle(fontSize: 17)),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(minimumSize: const Size(48, 48))),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: brightness == Brightness.light ? Colors.white : const Color(0xFF1D2329),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    // The label colour must be set here: a labelStyle without one makes chip text white, which was
    // invisible on light surfaces (found by the accessibility test).
    chipTheme: ChipThemeData(shape: rounded, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10), labelStyle: TextStyle(fontSize: 16, color: scheme.onSurface)),
    textTheme: const TextTheme(bodyLarge: TextStyle(fontSize: 17, height: 1.5), bodyMedium: TextStyle(fontSize: 16, height: 1.5)),
  );
}

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => switch (ref.read(prefsProvider).getString('mp.theme')) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  void set(ThemeMode mode) {
    state = mode;
    ref.read(prefsProvider).setString('mp.theme', mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);
