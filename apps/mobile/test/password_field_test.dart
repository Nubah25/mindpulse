// Sign-in and Create Account: the password is hidden at first, the eye shows it and hides it again,
// what was typed is kept, and tapping the eye never sends the form.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse/core/widgets.dart';
import 'package:mindpulse/features/auth/auth_screen.dart';
import 'package:mindpulse/features/auth/signup_screen.dart';

import 'companion_harness.dart' show loadStrings;
import 'phase4_test.dart' as h;

void main() {
  setUpAll(loadStrings);

  bool hidden(WidgetTester tester) => tester
      .widget<EditableText>(find.descendant(of: find.byType(PasswordField), matching: find.byType(EditableText)))
      .obscureText;

  for (final (name, screen) in [('sign-in', const AuthScreen()), ('create account', const SignupScreen())]) {
    testWidgets('$name: the eye shows and hides the password, and keeps what was typed', (tester) async {
      final api = h.FakeApi();
      await h.pumpScreen(tester, api, screen, size: const Size(393, 2400));
      expect(find.byType(PasswordField), findsOneWidget);
      await tester.enterText(find.byType(PasswordField), 'Secret#123');
      expect(hidden(tester), isTrue, reason: 'hidden by default');
      expect(find.byTooltip('Show password'), findsOneWidget);
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(hidden(tester), isFalse);
      expect(find.byTooltip('Hide password'), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
      expect(find.text('Secret#123'), findsOneWidget, reason: 'the text is kept and now readable');

      await tester.tap(find.byTooltip('Hide password'));
      await tester.pump();
      expect(hidden(tester), isTrue);
      expect(tester.widget<TextFormField>(find.descendant(of: find.byType(PasswordField), matching: find.byType(TextFormField))).controller!.text, 'Secret#123');
      expect(api.requests.where((r) => r.method == 'POST'), isEmpty, reason: 'the eye never submits the form');
    });
  }

  testWidgets('sign-in sends the password as typed after it was shown', (tester) async {
    final api = h.FakeApi();
    api.routes['POST /auth/login'] = (_) => throw Exception('stop here');
    await h.pumpScreen(tester, api, const AuthScreen(), size: const Size(393, 1800));
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ayesha@demo.mindpulse.dev');
    await tester.enterText(find.byType(PasswordField), 'MindPulse!2026');
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    await tester.tap(find.text('Sign in').last);
    await tester.pumpAndSettle();
    expect(api.lastBody('POST', '/auth/login')['password'], 'MindPulse!2026');
  });

  test('the eye has its label in English and Bangla', () {
    for (final f in ['assets/i18n/en.json', 'assets/i18n/bn.json']) {
      final auth = (jsonDecode(File(f).readAsStringSync()) as Map)['auth'] as Map;
      expect(auth['showPassword'], isNotEmpty, reason: f);
      expect(auth['hidePassword'], isNotEmpty, reason: f);
    }
  });
}
