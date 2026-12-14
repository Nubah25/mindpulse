// Screenshots of the Companion screen for docs/ui/companion-top-actions/ (not part of CI: run on demand).
//   flutter test tool/screenshots/companion_shots_test.dart --update-goldens --dart-define=SHOT_STAGE=after
// Real fonts are loaded so text is readable; these are widget renders, not device screenshots.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/companion_harness.dart';

const stage = String.fromEnvironment('SHOT_STAGE', defaultValue: 'after');
const out = '../../../../docs/ui/companion-top-actions';

void main() {
  setUpAll(() async {
    loadStrings();
    await loadRealFonts();
  });
  final cases = <(String, Size, ThemeMode, double, String)>[
    ('phone-393-light', const Size(393, 852), ThemeMode.light, 1.0, 'en'),
    ('phone-393-dark', const Size(393, 852), ThemeMode.dark, 1.0, 'en'),
    ('phone-360-light', const Size(360, 640), ThemeMode.light, 1.0, 'en'),
    ('phone-360-text130', const Size(360, 640), ThemeMode.light, 1.3, 'en'),
    ('phone-393-bangla', const Size(393, 852), ThemeMode.light, 1.0, 'bn'),
  ];
  for (final (name, size, theme, scale, lang) in cases) {
    testWidgets('$stage $name', (tester) async {
      await pumpCompanion(tester, companionApi(), size: size, theme: theme, textScale: scale, lang: lang);
      await tester.pump(const Duration(milliseconds: 600));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('$out/$stage-$name.png'));
    });
  }
  for (final theme in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('$stage helpline sheet ${theme.name}', (tester) async {
      await pumpCompanion(tester, companionApi(), theme: theme);
      await tester.tap(find.byKey(const Key('support-helpline')));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('$out/$stage-phone-393-${theme.name}-helplines.png'));
    });
  }
}
