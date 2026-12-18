// The MindPulse logo inside the app: the loading screen, sign-in, sign-up and the Companion show it (from
// assets/brand), and nothing shows the old leaf stand-in.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse/core/brand.dart';
import 'package:mindpulse/core/router.dart' show SplashScreen;
import 'package:mindpulse/core/theme.dart';
import 'package:mindpulse/features/auth/auth_screen.dart';
import 'package:mindpulse/features/auth/signup_screen.dart';

import 'companion_harness.dart';
import 'phase4_test.dart' as h;

Finder logo() => find.byWidgetPredicate((w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == MindPulseLogo.asset);

void main() {
  setUpAll(() => h.i18n = h.loadI18n());

  test('the logo and its 2x–4x versions are in the app (128 dp, never blown up), and the pubspec lists it', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('- ${MindPulseLogo.asset}'));
    for (final dir in ['', '2.0x/', '3.0x/', '4.0x/']) {
      final png = File('assets/brand/${dir}mindpulse-icon.png').readAsBytesSync();
      final width = png.buffer.asByteData().getUint32(16);
      expect(width, 128 * (dir.isEmpty ? 1 : int.parse(dir[0])), reason: '$dir');
    }
  });

  test('the launch colours are the ones in assets/brand/brand.json', () {
    final brand = jsonDecode(File('../../assets/brand/brand.json').readAsStringSync()) as Map<String, dynamic>;
    String hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    expect(hex(MpColors.logoBackground), brand['logoBackground']);
    expect(hex(MpColors.darkBackground), brand['darkBackground']);
  });

  testWidgets('loading screen: the logo where the phone\'s launch screen had it, on the same background', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: SplashScreen())); // its spinner never settles
    await tester.pump();
    expect(logo(), findsOneWidget);
    expect(tester.getSize(logo()), const Size(100, 100));
    expect(tester.getCenter(logo()), const Offset(393 / 2, 852 / 2), reason: 'centred, like the launch screen');
    // Drawn at that size, not at the picture's own (an Image only shrinks by default).
    expect(tester.widget<Image>(logo()).fit, BoxFit.contain);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).last);
    expect(scaffold.backgroundColor, MpColors.logoBackground);
  });

  testWidgets('sign-in and sign-up show the logo above the name; TalkBack reads the name once', (tester) async {
    for (final screen in [const AuthScreen(), const SignupScreen()]) {
      await h.pumpScreen(tester, h.FakeApi(), screen, size: const Size(393, 1800));
      expect(logo(), findsOneWidget);
      expect(find.byIcon(Icons.spa_outlined), findsNothing);
      expect(tester.widget<Image>(logo()).excludeFromSemantics, isTrue, reason: 'the name is written next to it');
      expect(tester.getRect(logo()).bottom, lessThan(tester.getRect(find.text('MindPulse').first).top));
    }
  });

  testWidgets('the Companion shows the logo in its header', (tester) async {
    await pumpCompanion(tester, companionApi());
    expect(logo(), findsOneWidget);
    expect(find.byIcon(Icons.spa_rounded), findsNothing);
  });
}
