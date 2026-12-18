// The Companion screen (phone): the support bar at the top, no games, the helpline sheet, and the crisis flow
// inside the chat exactly as before.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:mindpulse/core/support_button.dart';
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/core/widgets.dart';
import 'package:mindpulse/features/chat/chat_screen.dart';
import 'package:mindpulse/features/companion/widgets/helpline_sheet.dart';
import 'package:mindpulse/features/home/home_shell.dart';
import 'package:mindpulse/features/support/emergency_screen.dart';

import 'companion_harness.dart';

final helpline = find.byKey(const Key('support-helpline'));
final safebox = find.byKey(const Key('support-safebox'));

void main() {
  setUpAll(loadStrings);

  group('layout', () {
    testWidgets('the support bar sits under the header and above the messages, both buttons visible', (tester) async {
      await pumpCompanion(tester, companionApi());
      expect(helpline, findsOneWidget);
      expect(safebox, findsOneWidget);
      final title = tester.getRect(find.text('MindPulse Companion'));
      final h = tester.getRect(helpline);
      final s = tester.getRect(safebox);
      final list = tester.getRect(find.byType(ListView));
      final lastMessage = tester.getRect(find.text('Physics on Sunday — okay. Would it help to plan just the next hour together?'));
      final composer = tester.getRect(find.byType(TextField));
      expect(h.top, greaterThanOrEqualTo(title.bottom)); // under the header
      expect(h.bottom, lessThanOrEqualTo(list.top)); // above the message list, not over it
      expect(list.bottom, lessThanOrEqualTo(composer.top));
      expect((h.width - s.width).abs(), lessThan(1)); // equal width
      expect(h.top, s.top); // side by side
      expect(h.height, inInclusiveRange(48, 56));
      expect(composer.top, greaterThan(lastMessage.bottom));
      // The bar takes ≤ 64 dp including its padding.
      expect(s.bottom + 10 - (h.top - 4), lessThanOrEqualTo(64));
    });

    testWidgets('no game options anywhere on the Companion; its own bar is the support entry, no top-bar button', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpCompanion(tester, companionApi());
      expect(find.textContaining(RegExp(r'\bgames?\b|play a', caseSensitive: false)), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing); // nothing floats over the chat
      expect(find.byType(GetSupportButton), findsNothing);
      expect(find.bySemanticsLabel('Talk to a Helpline'), findsOneWidget);
      expect(find.bySemanticsLabel('Open My Safe Box'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('the Games screen has no "Get support" button', (tester) async {
      await pumpCompanion(tester, companionApi(), location: '/games');
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byType(GetSupportButton), findsNothing);
      expect(find.text('Get support now'), findsNothing);
    });

    testWidgets('other tabs show "Get support" in the top bar, nothing floating', (tester) async {
      await pumpCompanion(tester, companionApi(), location: '/today');
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byType(GetSupportButton), findsOneWidget);
    });

    for (final (w, h) in [(360.0, 640.0), (393.0, 852.0)]) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        for (final scale in [1.0, 1.3]) {
          testWidgets('fits ${w.toInt()}×${h.toInt()} ${theme.name} at ${(scale * 100).round()}% text: no overflow, bar and composer visible', (tester) async {
            await pumpCompanion(tester, companionApi(), size: Size(w, h), theme: theme, textScale: scale);
            expect(tester.takeException(), isNull);
            expect(tester.getRect(helpline).top, lessThan(h * 0.3));
            expect(tester.getRect(find.byType(TextField)).bottom, lessThanOrEqualTo(h));
          });
        }
      }
    }

    testWidgets('keyboard open: the bar stays at the top, the composer stays above the keyboard', (tester) async {
      await pumpCompanion(tester, companionApi(), size: const Size(393, 852));
      final barTop = tester.getRect(helpline).top;
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getRect(helpline).top, barTop);
      expect(tester.getRect(find.byType(TextField)).bottom, lessThanOrEqualTo(852 - 320));
    });

    testWidgets('Bangla labels come from the strings, and screen readers hear the full labels', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpCompanion(tester, companionApi(), lang: 'bn');
      expect(find.bySemanticsLabel('হেল্পলাইনে কথা বলুন'), findsOneWidget);
      expect(find.bySemanticsLabel('আমার সেফ বক্স খুলুন'), findsOneWidget);
      semantics.dispose();
    });

    for (final theme in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('accessibility (${theme.name}): 48 dp targets, labels, contrast', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpCompanion(tester, companionApi(), theme: theme);
        expect(find.bySemanticsLabel('Talk to a Helpline'), findsOneWidget);
        expect(find.bySemanticsLabel('Open My Safe Box'), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  });

  group('helplines and Safe Box', () {
    testWidgets('Talk to a Helpline opens a sheet with the helplines, Call buttons, the trusted contact and full support', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpCompanion(tester, companionApi());
      await tester.tap(helpline);
      await tester.pumpAndSettle();
      expect(find.text('Talk to someone'), findsOneWidget);
      expect(find.text("You don't have to go through this alone — these people are ready to listen."), findsOneWidget);
      expect(find.text('National Emergency Service'), findsOneWidget);
      expect(find.text('Kaan Pete Roi'), findsOneWidget);
      expect(find.bySemanticsLabel('Call National Emergency Service'), findsOneWidget);
      expect(find.text('Call your emergency contact — Riya'), findsOneWidget);
      await tester.ensureVisible(find.text('Open Emergency Support'));
      await tester.tap(find.text('Open Emergency Support'));
      await tester.pumpAndSettle();
      expect(find.textContaining('SUPPORT'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('offline: the last list seen, or 999 — never an empty sheet', (tester) async {
      final api = companionApi();
      api.routes['GET /support/emergency'] = (_) => throw const SocketException('offline');
      await pumpCompanion(tester, api);
      await tester.tap(helpline);
      await tester.pumpAndSettle();
      expect(find.text("Couldn't load the latest list — showing saved numbers."), findsOneWidget);
      expect(find.text('National Emergency Service'), findsOneWidget);
      expect(find.text('999 · 24/7'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      // A list seen before is kept for next time.
      final prefs = ProviderScope.containerOf(tester.element(find.byType(HomeShell))).read(prefsProvider);
      await prefs.setString(helplinesCacheKey, jsonEncode([{'name': 'Saved Helpline', 'phone': '+880 1111', 'hours': '24/7'}]));
      await tester.tap(helpline);
      await tester.pumpAndSettle();
      expect(find.text('Saved Helpline'), findsOneWidget);
    });

    testWidgets('a list that loads is saved for offline use', (tester) async {
      await pumpCompanion(tester, companionApi());
      await tester.tap(helpline);
      await tester.pumpAndSettle();
      final prefs = ProviderScope.containerOf(tester.element(find.byType(HomeShell))).read(prefsProvider);
      expect(prefs.getString(helplinesCacheKey), contains('Kaan Pete Roi'));
    });

    testWidgets('Open My Safe Box goes to the Safe Box', (tester) async {
      await pumpCompanion(tester, companionApi());
      await tester.tap(safebox);
      await tester.pumpAndSettle();
      expect(find.text('SAFE BOX SCREEN'), findsOneWidget);
    });
  });

  group('safety', () {
    testWidgets('a crisis reply still shows the in-chat safety message, emergency call and support — and opens Emergency Support as before', (tester) async {
      final api = companionApi();
      api.routes['POST /chat/conversations/conv1/messages'] = (_) => sseReply({
            'userMessage': msg('u9', 'user', 'I want to end it'),
            'riskLevel': 'crisis',
            'supportEvent': {'id': 'ev1', 'level': 'emergency', 'trigger': 'crisis_words', 'createdAt': '2026-12-14T09:05:00.000Z'},
            'safeboxSuggestion': null,
            'support': supportJson(),
          }, "I'm really glad you told me. You don't have to handle this alone.");
      await pumpCompanion(tester, api);
      await tester.enterText(find.byType(TextField), 'I want to end it');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      // Unchanged: a crisis opens Emergency Support straight away…
      expect(find.text('SUPPORT ev1'), findsOneWidget);
      GoRouter.of(tester.element(find.text('SUPPORT ev1'))).pop();
      await tester.pumpAndSettle();
      // …and the safety message, the trusted contact and the emergency number stay in the chat.
      await tester.scrollUntilVisible(find.textContaining("I'm really glad you told me"), -200, scrollable: find.byType(Scrollable).first);
      expect(find.textContaining("I'm really glad you told me"), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Call your emergency contact — Riya'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('Call your emergency contact — Riya'), findsOneWidget);
      expect(find.textContaining('999'), findsWidgets);
      expect(helpline, findsOneWidget); // the shortcut is in addition, not instead
    });

    testWidgets('leaving while the reply is still arriving: no crash, and Home learns about the support event', (tester) async {
      final api = companionApi();
      final reply = Completer<void>();
      var pending = <Map<String, dynamic>>[];
      const event = {'id': 'ev1', 'level': 'emergency', 'trigger': 'crisis_words', 'createdAt': '2026-12-14T09:05:00.000Z'};
      api.routes['GET /support/emergency'] = (_) => {...supportJson(), 'pendingEvents': pending};
      api.routes['POST /chat/conversations/conv1/messages'] = (_) async {
        await reply.future;
        pending = [event];
        return sseReply({'userMessage': msg('u9', 'user', 'I want to end it'), 'riskLevel': 'crisis', 'supportEvent': event, 'safeboxSuggestion': null, 'support': supportJson()}, 'I am here.');
      };
      await pumpCompanion(tester, api, routes: [
        GoRoute(
          path: '/home',
          builder: (_, __) => Scaffold(body: Consumer(builder: (_, ref, __) => Text('EVENTS ${ref.watch(pendingSupportProvider).valueOrNull?.length}'))),
        ),
      ]);
      await tester.enterText(find.byType(TextField), 'I want to end it');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      GoRouter.of(tester.element(find.byType(ChatScreen))).go('/home');
      await tester.pumpAndSettle();
      expect(find.text('EVENTS 0'), findsOneWidget);
      reply.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('EVENTS 1'), findsOneWidget);
    });

    testWidgets('New conversation without a connection says so instead of doing nothing', (tester) async {
      final api = companionApi();
      api.routes['POST /chat/conversations'] = (_) => throw http.ClientException('offline');
      await pumpCompanion(tester, api);
      await tester.tap(find.byTooltip('New conversation'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorBanner), findsOneWidget);
      expect(find.text('Physics on Sunday.'), findsOneWidget); // the conversation is still there
    });
  });
}
