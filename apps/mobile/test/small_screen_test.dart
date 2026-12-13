// Real phones: small screens and large system font sizes (Settings → Display → Font size).
// Every main screen is rendered at 320×568 (small Android / iPhone SE) and 360×740 (common Android)
// with text at 100%, 130% and 200%. Flutter reports any overflow ("yellow-black stripes") as an error,
// which fails the test — so cut-off layouts are caught before a tester sees them.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/features/weekly_progress/wp_flow.dart';
import 'package:mindpulse/features/weekly_progress/wp_progress.dart';
import 'package:mindpulse/features/journal/journal_screen.dart';
import 'package:mindpulse/features/medicine/medicine_screen.dart';
import 'package:mindpulse/features/progress/monthly_screen.dart';
import 'package:mindpulse/features/progress/progress_screen.dart';
import 'package:mindpulse/features/safebox/safebox_screen.dart';
import 'package:mindpulse/features/safebox/safebox_store.dart';
import 'package:mindpulse/features/settings/settings_screen.dart';

import 'a11y_test.dart' as a11y;
import 'phase4_test.dart' as h;

final _screens = <String, Widget Function()>{
  'Weekly Progress': () => const WeeklyProgressScreen(),
  'Weekly Progress questions': () => const WpFlowScreen(),
  'Journal': () => const JournalScreen(),
  'Safe Box': () => const SafeBoxScreen(),
  'Monthly check': () => const MonthlyScreen(),
  'Progress': () => const ProgressScreen(),
  'Medicines': () => const MedicineScreen(),
  'Settings': () => const SettingsScreen(),
};

const _sizes = [Size(320, 568), Size(360, 740)];
const _textScales = [1.0, 1.3, 2.0];

void main() {
  setUpAll(() {
    final tables = <String, Map<String, dynamic>>{};
    for (final l in ['en', 'bn']) {
      tables[l] = jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>;
    }
    h.i18n = I18n.fromTables(tables);
  });

  for (final size in _sizes) {
    for (final scale in _textScales) {
      for (final entry in _screens.entries) {
        testWidgets('${entry.key} fits ${size.width.toInt()}×${size.height.toInt()} at ${(scale * 100).round()}% text', (tester) async {
          await h.pumpScreen(tester, a11y.fakeApi(), MediaQuery.withClampedTextScaling(
            minScaleFactor: scale, maxScaleFactor: scale, child: entry.value(),
          ), store: MemorySafeboxStore(), themeMode: ThemeMode.light, size: size);
          // An overflow is reported as an exception; flutter_test fails the test on it automatically.
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
