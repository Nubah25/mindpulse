// "Get Support" lives in the top bar: one button, top right, part of the layout, never floating over content.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse/core/support_button.dart';
import 'package:mindpulse/features/medicine/medicine_screen.dart';

import 'companion_harness.dart';
import 'phase4_test.dart' as h;

/// A tab screen with a text field at the very top and a button at the very bottom: the two places a floating or
/// overlapping support button would get in the way.
class _Form extends StatelessWidget {
  const _Form();
  @override
  Widget build(BuildContext context) => const Column(children: [
        TextField(key: ValueKey('draft')),
        Spacer(),
        Align(alignment: Alignment.bottomRight, child: FilledButton(onPressed: null, child: Text('Save'))),
      ]);
}

void main() {
  setUpAll(loadStrings);

  Rect rectOf(WidgetTester tester, Finder f) => tester.getRect(f);
  final button = find.byType(GetSupportButton);

  group('in the tab shell', () {
    for (final tab in ['/today', '/weekly-progress', '/journal', '/safebox', '/music', '/settings']) {
      testWidgets('$tab: exactly one button, top right, clear of the content and the tabs; nothing floats', (tester) async {
        await pumpCompanion(tester, companionApi(), location: tab, child: const _Form());
        expect(button, findsOneWidget);
        expect(find.byType(FloatingActionButton), findsNothing);
        final b = rectOf(tester, button);
        final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
        expect(b.top, lessThan(60), reason: 'in the top row');
        expect(screen.width - b.right, inInclusiveRange(4, 16), reason: '8–12 dp from the right edge, plus the touch area');
        expect(b.height, greaterThanOrEqualTo(48));
        expect(b.width, greaterThanOrEqualTo(48));
        expect(b.overlaps(rectOf(tester, find.byKey(const ValueKey('draft')))), isFalse);
        expect(b.overlaps(rectOf(tester, find.byType(FilledButton))), isFalse);
        expect(b.overlaps(rectOf(tester, find.byType(NavigationBar))), isFalse);
        expect(rectOf(tester, find.byKey(const ValueKey('draft'))).top, greaterThanOrEqualTo(b.bottom - 2), reason: 'content starts below it');
      });
    }

    testWidgets('the Companion and Games show no top-bar button', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpCompanion(tester, companionApi(), location: '/games');
      expect(button, findsNothing);
      await pumpCompanion(tester, companionApi());
      expect(button, findsNothing);
      expect(find.bySemanticsLabel('Talk to a Helpline'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('tap opens support once (even on a fast double tap); Back returns with the typed text still there', (tester) async {
      await pumpCompanion(tester, companionApi(), location: '/journal', child: const _Form());
      await tester.enterText(find.byKey(const ValueKey('draft')), 'half-written entry');
      await tester.tap(button);
      await tester.tap(button, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('SUPPORT null', skipOffstage: false), findsOneWidget);
      GoRouter.of(tester.element(find.text('SUPPORT null'))).pop();
      await tester.pumpAndSettle();
      expect(find.text('half-written entry'), findsOneWidget);
      // and it opens again afterwards
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('SUPPORT null'), findsOneWidget);
    });

    testWidgets('anything playing is paused before support opens', (tester) async {
      var paused = 0;
      final off = SupportAudio.register(() async => paused++);
      addTearDown(off);
      await pumpCompanion(tester, companionApi(), location: '/today');
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(paused, 1);
      expect(find.text('SUPPORT null'), findsOneWidget);
    });

    testWidgets('a player that fails to pause never blocks support', (tester) async {
      final off = SupportAudio.register(() async => throw StateError('player gone'));
      addTearDown(off);
      await pumpCompanion(tester, companionApi(), location: '/today');
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('SUPPORT null'), findsOneWidget);
    });

    testWidgets('TalkBack reads the full label; the button has a tooltip', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpCompanion(tester, companionApi(), location: '/today');
      expect(find.bySemanticsLabel('Get Support. Opens help and helpline options.'), findsOneWidget);
      expect(find.byTooltip('Get support'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });

    for (final (w, hgt) in [(360.0, 640.0), (393.0, 852.0)]) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        for (final scale in [1.0, 2.0]) {
          for (final lang in ['en', 'bn']) {
            testWidgets('${w.toInt()}×${hgt.toInt()} ${theme.name} ${(scale * 100).round()}% $lang: no overflow, still top right', (tester) async {
              await pumpCompanion(tester, companionApi(), location: '/today', child: const _Form(), size: Size(w, hgt), theme: theme, textScale: scale, lang: lang);
              expect(tester.takeException(), isNull);
              expect(button, findsOneWidget);
              final b = rectOf(tester, button);
              expect(b.right, lessThanOrEqualTo(w));
              expect(w - b.right, lessThanOrEqualTo(16));
              expect(b.top, lessThan(60));
              final label = lang == 'en' ? 'Get support' : 'সহায়তা নিন';
              // Large text: the heart alone (label kept for TalkBack and the tooltip).
              expect(find.text(label), scale >= GetSupportButton.largeTextScale ? findsNothing : findsOneWidget);
            });
          }
        }
      }
    }

    testWidgets('TalkBack still finds it when the tab content is a navigator (as in the app)', (tester) async {
      // A page route's barrier hides everything painted before it from screen readers unless the tab content is its
      // own semantics container; the real shell shows tabs through such a navigator.
      final semantics = tester.ensureSemantics();
      await pumpCompanion(tester, companionApi(), location: '/today',
          child: Navigator(onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => const Scaffold(body: _Form()))));
      expect(find.bySemanticsLabel('Get Support. Opens help and helpline options.'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('under 360 dp wide it shows the heart only', (tester) async {
      await pumpCompanion(tester, companionApi(), location: '/today', size: const Size(320, 640));
      expect(tester.takeException(), isNull);
      expect(find.text('Get support'), findsNothing);
      expect(find.byTooltip('Get support'), findsOneWidget);
    });
  });

  group('on screens with an app bar', () {
    testWidgets('Medicines: the last app-bar action, right of the title; the Add button still clear', (tester) async {
      await h.pumpScreen(tester, h.FakeApi(), const MedicineScreen(), size: const Size(393, 852));
      expect(button, findsOneWidget);
      expect(find.descendant(of: find.byType(AppBar), matching: button), findsOneWidget);
      final b = rectOf(tester, button);
      expect(393 - b.right, inInclusiveRange(4, 16));
      expect(b.overlaps(rectOf(tester, find.byType(FloatingActionButton))), isFalse);
      expect(find.byType(FloatingActionButton), findsOneWidget); // "Add medicine" is the screen's own button
    });

    testWidgets('other actions stay, support is rightmost, and a long title shortens instead of pushing it off', (tester) async {
      const long = 'A very long voice note title that would never fit on one line of a small phone';
      await h.pumpScreen(
        tester,
        h.FakeApi(),
        Builder(builder: (_) => Scaffold(appBar: AppBar(title: const Text(long), actions: [IconButton(tooltip: 'Edit', onPressed: () {}, icon: const Icon(Icons.edit)), supportAction]))),
        size: const Size(360, 640),
      );
      expect(tester.takeException(), isNull);
      final b = rectOf(tester, button);
      expect(b.right, lessThanOrEqualTo(360));
      expect(rectOf(tester, find.byTooltip('Edit')).right, lessThanOrEqualTo(b.left + 1));
      expect(rectOf(tester, find.text(long)).right, lessThanOrEqualTo(rectOf(tester, find.byTooltip('Edit')).left + 1));
    });
  });
}
