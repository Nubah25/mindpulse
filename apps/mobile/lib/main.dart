import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindpulse_games/mindpulse_games.dart' show GameLogo;
import 'package:shared_preferences/shared_preferences.dart';

import 'core/brand.dart';
import 'core/i18n.dart';
import 'core/router.dart';
import 'core/session.dart';
import 'core/theme.dart';
import 'features/journal/journal_audio.dart' show journalAudioCacheProvider;
import 'features/music/media_session.dart' show startMusicMedia;
import 'features/music/player.dart' show musicPlayerProvider;

Future<void> main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    // Edge to edge on every Android version (Android 15 and later already insist): the app draws behind clear
    // status and navigation bars, and each screen keeps its content clear of them (SafeArea / app bars).
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    ));
    // In a release build a widget that fails to build is drawn as a plain grey box. Show a readable message
    // instead, so a tester can say what went wrong.
    ErrorWidget.builder = (details) => StartupProblem(message: details.exceptionAsString());
    try {
      final i18n = await I18n.load();
      final prefs = await SharedPreferences.getInstance();
      unawaited(startMusicMedia()); // lock-screen controls and playing with the screen off
      unawaited(GameLogo.precache()); // the five game logos, so the Games hub never shows empty boxes
      await MindPulseLogo.precache(); // the loading and sign-in screens show it from their first frame
      runApp(ProviderScope(
        overrides: [i18nProvider.overrideWithValue(i18n), prefsProvider.overrideWithValue(prefs)],
        child: const MindPulseApp(),
      ));
    } catch (e) {
      // Never a blank screen: if the app can't even load its text or settings, say so.
      runApp(MaterialApp(debugShowCheckedModeBanner: false, home: StartupProblem(message: '$e')));
    }
  }, (error, stack) => debugPrint('MindPulse: uncaught error: $error $stack'));
}

/// Shown instead of a blank or grey screen when something fails while the app starts.
class StartupProblem extends StatelessWidget {
  const StartupProblem({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFFFBF9F5),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Something went wrong', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Color(0xFF1F2A2E))),
              const SizedBox(height: 8),
              const Text('Please close MindPulse and open it again. If this keeps happening, send this message to the MindPulse team:',
                  style: TextStyle(fontSize: 16, color: Color(0xFF1F2A2E))),
              const SizedBox(height: 12),
              SelectableText(message, style: const TextStyle(fontSize: 13, color: Color(0xFF4A5A60))),
            ]),
          ),
        ),
      );
}

class MindPulseApp extends ConsumerWidget {
  const MindPulseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(localeProvider);
    // Signed out (by the patient or because the session ended): forget the voice notes played on this phone.
    ref.listen(sessionProvider, (prev, next) {
      if (prev?.valueOrNull != null && next.valueOrNull == null) {
        unawaited(ref.read(journalAudioCacheProvider).clear().catchError((_) {}));
        // The music stops and its queue is forgotten.
        if (ref.exists(musicPlayerProvider)) unawaited(ref.read(musicPlayerProvider.notifier).signedOut());
      }
    });
    return MaterialApp.router(
      title: 'MindPulse',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ref.watch(themeModeProvider),
      locale: Locale(lang),
      supportedLocales: const [Locale('en'), Locale('bn')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
      // Clear system bars: their icons follow the app's light or dark look (app bars set their own on top).
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarContrastEnforced: false,
          ),
          child: child!,
        );
      },
    );
  }
}
