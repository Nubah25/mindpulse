// Screenshots of the Games hub for docs/ui/games-hub/ (not part of CI: run on demand).
//   flutter test tool/screenshots/games_hub_shots_test.dart --update-goldens
// Real fonts are loaded so text is readable; these are widget renders, not device screenshots.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/companion_harness.dart';
import '../../test/games_hub_test.dart' as g;
import '../../test/phase4_test.dart' as h;
import 'package:mindpulse/features/games/games_screen.dart';

const out = '../../../../docs/ui/games-hub';

/// Lets flutter_svg finish decoding the thumbnails (real async work) before the frame is captured.
Future<void> settleSvgs(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() async {
    loadStrings();
    await loadRealFonts();
    // Button and chip labels name no font family, which in tests means the box-drawing test font; use Roboto
    // for it too, as a phone would.
    final dir = '${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts';
    final fallback = FontLoader('FlutterTest');
    for (final w in ['regular', 'medium', 'bold']) {
      final f = File('$dir/roboto-$w.ttf');
      if (f.existsSync()) fallback.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
    }
    await fallback.load();
  });
  final cases = <(String, Size, ThemeMode, String?)>[
    ('phone-393-light', const Size(393, 852), ThemeMode.light, null),
    ('phone-393-dark', const Size(393, 852), ThemeMode.dark, null),
    ('phone-360-light', const Size(360, 640), ThemeMode.light, null),
    ('phone-393-mood-low', const Size(393, 852), ThemeMode.light, 'Low'),
  ];
  testWidgets('phone-360-text130', (tester) async {
    await h.pumpScreen(tester, g.gamesApi(), MediaQuery.withClampedTextScaling(minScaleFactor: 1.3, maxScaleFactor: 1.3, child: const GamesScreen()), size: const Size(360, 640), themeMode: ThemeMode.light);
    await settleSvgs(tester);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('$out/phone-360-text130.png'));
  });
  for (final (name, size, theme, mood) in cases) {
    testWidgets(name, (tester) async {
      await h.pumpScreen(tester, g.gamesApi(), const GamesScreen(), size: size, themeMode: theme);
      if (mood != null) {
        await tester.tap(find.text(mood));
        await tester.pumpAndSettle();
      }
      await settleSvgs(tester);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('$out/$name.png'));
    });
  }
  testWidgets('phone-393-intro', (tester) async {
    await h.pumpScreen(tester, g.gamesApi(), const GamesScreen(), size: const Size(393, 852), themeMode: ThemeMode.light);
    await tester.tap(find.bySemanticsLabel(RegExp('^Echoes of Joy')));
    await tester.pumpAndSettle();
    await settleSvgs(tester);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('$out/phone-393-intro.png'));
  });
}
