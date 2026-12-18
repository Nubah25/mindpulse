// Safe Box on a real Android device or emulator: save, close the app, open it again.
//
// The app process has to stop in between, so this test runs twice in the same installed app. The first start saves
// a note with the real key store and real files; every later start must find it and open it.
//
//   flutter build apk --debug --target integration_test/safebox_restart_test.dart
//   adb install -r build/app/outputs/flutter-apk/app-debug.apk
//   adb shell am start -n dev.mindpulse.mindpulse/.MainActivity      (log: "Safe Box restart test: saved")
//   adb shell am force-stop dev.mindpulse.mindpulse
//   adb shell am start -n dev.mindpulse.mindpulse/.MainActivity      (log: "Safe Box restart test: opened again")
//
// It uses its own account name, so nothing of a signed-in person is touched, and it needs no connection.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/core/session.dart';
import 'package:mindpulse/features/safebox/safebox_screen.dart';
import 'package:mindpulse/features/safebox/safebox_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _account = 'restart-test';
const _title = 'Restart note';
const _text = 'Still here after the app was closed.';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a saved note opens again after the app was closed', (tester) async {
    final i18n = await I18n.load();
    final prefs = await SharedPreferences.getInstance();
    final savedBefore = prefs.getBool('restartTest.saved') ?? false;

    await tester.pumpWidget(ProviderScope(
      overrides: [
        i18nProvider.overrideWithValue(i18n),
        prefsProvider.overrideWithValue(prefs),
        safeboxStoreProvider.overrideWithValue(EncryptedFileStore(userId: _account)),
      ],
      child: MaterialApp.router(
        routerConfig: GoRouter(routes: [GoRoute(path: '/', builder: (_, __) => const Scaffold(body: SafeBoxScreen(initialTab: 'note')))]),
      ),
    ));
    await _until(tester, find.text('+ Add something comforting'));

    if (!savedBefore) {
      await tester.tap(find.text('+ Add something comforting'));
      await _until(tester, find.widgetWithText(TextField, 'Title'));
      await tester.enterText(find.widgetWithText(TextField, 'Title'), _title);
      await tester.enterText(find.widgetWithText(TextField, 'Note'), _text);
      await tester.pump();
      await tester.ensureVisible(find.text('Save to Safe Box'));
      await tester.tap(find.text('Save to Safe Box'));
      await _until(tester, find.text('Saved to your Safe Box'));
      await prefs.setBool('restartTest.saved', true);
    }

    await _until(tester, find.text(_title));
    await tester.tap(find.text(_title));
    await _until(tester, find.textContaining(_text));
    debugPrint('Safe Box restart test: ${savedBefore ? 'opened again' : 'saved'}');
  });
}

/// Real files and the real key store take real time.
Future<void> _until(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 150; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  expect(finder, findsWidgets);
}
