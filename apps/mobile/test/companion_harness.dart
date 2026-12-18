// Shared set-up for Companion screen tests and screenshots: a fake API with a short conversation, and a pump
// that shows the Companion inside the real tab shell (as on the phone).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/core/realtime.dart';
import 'package:mindpulse/features/chat/chat_screen.dart';
import 'package:mindpulse/features/home/home_shell.dart';
import 'package:mindpulse/features/medicine/medicine_screen.dart';
import 'package:mindpulse/features/music/player.dart';
import 'package:mindpulse/features/weekly_progress/wp_widgets.dart';

import 'music_test.dart' show FakeAudio;
import 'phase4_test.dart' as h;

const helplinesJson = [
  {'id': 'h1', 'name': 'National Emergency Service', 'phone': '999', 'hours': '24/7', 'verified': true},
  {'id': 'h2', 'name': 'Kaan Pete Roi', 'phone': '+880 9612-119911', 'hours': 'Sat–Thu 15:00–21:00', 'verified': true},
];

Map<String, dynamic> supportJson({bool contact = true}) => {
      'disclaimer': 'x',
      'helplines': helplinesJson,
      'emergencyContacts': contact ? [{'id': 'c1', 'name': 'Riya', 'phone': '+8801700000000', 'relation': 'Sister'}] : [],
      'emergencyNumber': '999',
      'openSafeBox': false,
      'pendingEvents': [],
    };

Map<String, dynamic> msg(String id, String role, String content, {bool crisis = false, String at = '2026-12-14T09:00:00.000Z'}) =>
    {'id': id, 'role': role, 'content': content, 'createdAt': at, 'crisisFlag': crisis};

/// A fake API with one conversation already under way.
h.FakeApi companionApi({List<Map<String, dynamic>>? messages}) {
  final f = h.FakeApi();
  final msgs = messages ??
      [
        msg('m1', 'user', 'I keep overthinking about my exams.', at: '2026-12-14T09:00:00.000Z'),
        msg('m2', 'assistant', "That sounds exhausting. Which exam is weighing on you most right now? We can take it one piece at a time.", at: '2026-12-14T09:00:05.000Z'),
        msg('m3', 'user', 'Physics on Sunday.', at: '2026-12-14T09:01:00.000Z'),
        msg('m4', 'assistant', 'Physics on Sunday — okay. Would it help to plan just the next hour together?', at: '2026-12-14T09:01:04.000Z'),
      ];
  f.routes['GET /chat/conversations'] = (_) => [
        {'id': 'conv1', 'startedAt': '2026-12-14T09:00:00.000Z', 'updatedAt': '2026-12-14T09:01:04.000Z', 'source': 'mobile', 'messageCount': msgs.length},
      ];
  f.routes['GET /chat/conversations/conv1'] = (_) => {'id': 'conv1', 'startedAt': '2026-12-14T09:00:00.000Z', 'source': 'mobile', 'messages': msgs};
  f.routes['GET /support/emergency'] = (_) => supportJson();
  f.routes['GET /safebox/meta'] = (_) => [];
  f.routes['GET /safebox/items'] = (_) => {'items': [], 'serverTime': '2026-12-18T10:00:00.000Z'};
  return f;
}

/// A streamed reply (server-sent events), as POST /chat/conversations/:id/messages sends it.
http.Response sseReply(Map<String, dynamic> meta, String text) {
  final body = StringBuffer()
    ..write('event: meta\ndata: ${jsonEncode(meta)}\n\n')
    ..write('event: delta\ndata: ${jsonEncode({'text': text})}\n\n')
    ..write('event: done\ndata: ${jsonEncode({'assistantMessage': msg('a9', 'assistant', text, crisis: meta['riskLevel'] == 'crisis')})}\n\n');
  return http.Response.bytes(utf8.encode(body.toString()), 200, headers: {'content-type': 'text/event-stream'});
}

/// The Companion tab inside the real shell (bottom bar, mini-player), with the background syncs stubbed.
Future<void> pumpCompanion(WidgetTester tester, h.FakeApi api,
    {Size size = const Size(393, 852), ThemeMode theme = ThemeMode.light, double textScale = 1, String lang = 'en', List<RouteBase> routes = const [], String location = '/chat', Widget? child}) async {
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await h.pumpScreen(
    tester,
    api,
    HomeShell(location: location, child: child ?? (location == '/chat' ? const ChatScreen() : const SizedBox())),
    size: size,
    themeMode: theme,
    routes: [
      GoRoute(path: '/safebox', builder: (_, __) => const Scaffold(body: Text('SAFE BOX SCREEN'))),
      ...routes,
    ],
    overrides: [
      realtimeProvider.overrideWith((ref) {}),
      doseReminderSyncProvider.overrideWith((ref) async {}),
      weeklyReminderSyncProvider.overrideWith((ref) async {}),
      audioBackendProvider.overrideWithValue(FakeAudio()),
      if (lang != 'en') localeProvider.overrideWith(() => _FixedLocale(lang)),
    ],
  );
  // Let the conversation finish loading (two API calls) before the test looks at it.
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

class _FixedLocale extends LocaleNotifier {
  _FixedLocale(this.lang);
  final String lang;
  @override
  String build() => lang;
}

/// Loads the app's strings (English + Bangla) for the shared test helpers. Call from setUpAll.
void loadStrings() {
  final tables = <String, Map<String, dynamic>>{};
  for (final l in ['en', 'bn']) {
    tables[l] = jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>;
  }
  h.i18n = I18n.fromTables(tables);
}

/// Real fonts for screenshots (tests otherwise draw text as boxes): Roboto + Material icons from the Flutter
/// SDK, and the app's bundled Bangla font if present.
Future<void> loadRealFonts() async {
  final sdk = Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter';
  final dir = '$sdk/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final w in ['regular', 'medium', 'bold']) {
    final f = File('$dir/roboto-$w.ttf');
    if (f.existsSync()) roboto.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
  }
  await roboto.load();
  final icons = File('$dir/materialicons-regular.otf');
  if (icons.existsSync()) await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)))).load();
  for (final family in ['HindSiliguri']) {
    final files = Directory('assets/fonts').existsSync() ? Directory('assets/fonts').listSync().whereType<File>().where((f) => f.path.contains(family)) : const <File>[];
    if (files.isEmpty) continue;
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
    }
    await loader.load();
  }
}
