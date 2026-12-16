import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/features/settings/settings_screen.dart';

import 'phase4_test.dart' as h;

void main() {
  setUpAll(() {
    final tables = <String, Map<String, dynamic>>{};
    for (final l in ['en', 'bn']) {
      tables[l] = jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map<String, dynamic>;
    }
    h.i18n = I18n.fromTables(tables);
  });

  testWidgets('Download my data: the file from the server goes to the share sheet with its name', (tester) async {
    final fake = h.FakeApi();
    fake.routes['GET /me/export'] = (_) => http.Response(
          jsonEncode({'account': {'email': 'a@b.c'}}),
          200,
          headers: {'content-type': 'application/json', 'content-disposition': 'attachment; filename="mindpulse-my-data-2026-12-16.json"'},
        );
    final shared = <(String, String, String)>[];
    await h.pumpScreen(tester, fake, const SettingsScreen(), overrides: [
      shareFileProvider.overrideWithValue((bytes, name, mime) async => shared.add((utf8.decode(bytes), name, mime))),
    ]);
    await tester.scrollUntilVisible(find.widgetWithText(OutlinedButton, 'Download my data'), 200);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Download my data'));
    await tester.pumpAndSettle();
    expect(shared, [('{"account":{"email":"a@b.c"}}', 'mindpulse-my-data-2026-12-16.json', 'application/json')]);
    expect(find.text('Your file has been downloaded.'), findsOneWidget);
  });

  testWidgets('Download my data: a failure says so and nothing is shared', (tester) async {
    final fake = h.FakeApi();
    fake.routes['GET /me/export'] = (_) => http.Response('{"error":{"code":"x","message":"down"}}', 500);
    var shared = 0;
    await h.pumpScreen(tester, fake, const SettingsScreen(), overrides: [
      shareFileProvider.overrideWithValue((_, __, ___) async => shared++),
    ]);
    await tester.scrollUntilVisible(find.widgetWithText(OutlinedButton, 'Download my data'), 200);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Download my data'));
    await tester.pumpAndSettle();
    expect(shared, 0);
    expect(find.text('Your file has been downloaded.'), findsNothing);
  });
}
