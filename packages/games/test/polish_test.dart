import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/mindpulse_games.dart';
import 'package:mindpulse_games/src/games/mood_canvas/coloring.dart';

import 'games_test.dart' show FakeHost, configs;

/// The smallest phone we support: 360 × 640 logical pixels.
/// Larger system text, for the run that checks nothing overflows with it.
double textScale = 1;

/// The phone's "Reduce motion" / "Remove animations" setting.
bool reduceMotion = false;

Future<void> pumpSmall(WidgetTester tester, String id, {String lang = 'en', String? mode}) async {
  tester.view.physicalSize = const Size(720, 1280);
  tester.view.devicePixelRatio = 2;
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(MaterialApp(
    builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: reduceMotion), child: child!),
    home: Scaffold(body: buildGame(id, config: configs[id] ?? const {}, lang: lang, host: FakeHost().host(), mode: mode)!),
  ));
  await settle(tester);
}

/// Lets real async work (asset reads, image work) finish, then draws.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<void> tapLabel(WidgetTester tester, Pattern label) async {
  final f = find.bySemanticsLabel(label);
  expect(f, findsWidgets, reason: 'nothing labelled $label');
  await tester.tap(f.first, warnIfMissed: false);
  await settle(tester);
}

/// 48 × 48 for everything except MindWord's keyboard keys: ten across a 360-wide phone can't each be 48 wide
/// (nor are they on the phone's own keyboard). They are 58 tall and touch, with no dead space between them.
final tapTargets = CustomMinimumSizeGuideline(
  size: const Size(48, 48),
  description: 'Tap targets are at least 48 × 48 (keyboard keys: 30 × 48, touching).',
);

class CustomMinimumSizeGuideline extends AccessibilityGuideline {
  CustomMinimumSizeGuideline({required this.size, required this.description});
  final Size size;
  @override
  final String description;

  @override
  FutureOr<Evaluation> evaluate(WidgetTester tester) async {
    final keys = <Rect>[
      for (final e in find.byWidgetPredicate((w) => w is Semantics && w.properties.button == true && _isKey(w.properties.label)).evaluate())
        tester.getRect(find.byWidget(e.widget)),
    ];
    final base = await androidTapTargetGuideline.evaluate(tester);
    if (base.passed) return base;
    // Re-check, letting keyboard keys (identified by their rects) be 30 wide and 48 tall.
    final h = tester.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!;
    var result = const Evaluation.pass();
    void visit(SemanticsNode n) {
      n.visitChildren((c) {
        visit(c);
        return true;
      });
      final d = n.getSemanticsData();
      if (!d.hasAction(SemanticsAction.tap) || n.isMergedIntoParent || n.isInvisible) return;
      var r = n.rect;
      for (var p = n; p.parent != null; p = p.parent!) {
        if (p.transform != null) r = MatrixUtils.transformRect(p.transform!, r);
      }
      r = r.shift(Offset.zero);
      final key = keys.any((k) => (k.center - r.center).distance < 2);
      final min = key ? const Size(30, 48) : size;
      if (r.width + 0.01 < min.width || r.height + 0.01 < min.height) {
        result += Evaluation.fail('$n: expected at least $min, got ${r.size}\n');
      }
    }
    visit(h);
    return result;
  }
}

bool _isKey(String? label) => label != null && (RegExp(r'^[A-Z](,|$)').hasMatch(label) || label == 'Enter' || label == 'এন্টার' || label == 'Delete letter' || label == 'অক্ষর মুছুন');

Future<void> checkGuidelines(WidgetTester tester, String where) async {
  final h = tester.ensureSemantics();
  await expectLater(tester, meetsGuideline(tapTargets), reason: '$where: tap targets');
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline), reason: '$where: labels');
  await expectLater(tester, meetsGuideline(textContrastGuideline), reason: '$where: contrast');
  h.dispose();
}

void main() {
  setUpAll(() => GameSound.enabled = false);
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.resetPhysicalSize());

  test('Bangla text shows Bangla digits; colour codes stay as typed', () {
    final bn = GameContext(config: const {}, lang: 'bn', onDone: (_) {});
    final en = GameContext(config: const {}, lang: 'en', onDone: (_) {});
    expect(bn.t('Garden 12', 'বাগান 12'), 'বাগান ১২');
    expect(bn.t('x', 'যেমন #3E6FD8, 7টি'), 'যেমন #3E6FD8, ৭টি');
    expect(bn.n(1290), '১২৯০');
    expect(bn.digits('1:05'), '১:০৫');
    expect(en.t('Garden 12', 'বাগান 12'), 'Garden 12');
    expect(en.n(7), '7');
  });

  for (final id in gameIds) {
    for (final lang in ['en', 'bn']) {
      testWidgets('$id ($lang) on a small phone: fits, big enough to tap, labelled, readable', (tester) async {
        await pumpSmall(tester, id, lang: lang);
        await checkGuidelines(tester, '$id $lang start');
      });
    }
  }

  // The screens people spend their time on, in both languages.
  for (final (lang, scale) in [('en', 1.0), ('bn', 1.0), ('en', 1.3), ('bn', 1.3)]) {
    final bn = lang == 'bn';
    testWidgets('play screens ($lang, text ×$scale) on a small phone: fit, big enough to tap, labelled, readable', (tester) async {
      textScale = scale;
      addTearDown(() => textScale = 1);
      // MindWord: a clue puzzle, then the Daily Word.
      await pumpSmall(tester, 'mindword', lang: lang);
      await checkGuidelines(tester, 'mindword clue $lang');
      await pumpSmall(tester, 'mindword', lang: lang, mode: 'daily');
      await checkGuidelines(tester, 'mindword daily $lang');

      // Candy Bloom: the first garden, and Zen Garden.
      await pumpSmall(tester, 'candy_bloom', lang: lang);
      await tapLabel(tester, RegExp(bn ? r'^বাগান (1|১),' : r'^Garden 1, ready to play'));
      await checkGuidelines(tester, 'candy garden $lang');
      await pumpSmall(tester, 'candy_bloom', lang: lang, mode: 'zen');
      await checkGuidelines(tester, 'candy zen $lang');

      // Fresh Slash: Release (after the first answer) and Zen Orchard.
      await pumpSmall(tester, 'fresh_slash', lang: lang, mode: 'release');
      await tapLabel(tester, bn ? '২' : '2');
      await checkGuidelines(tester, 'slash release $lang');
      await pumpSmall(tester, 'fresh_slash', lang: lang, mode: 'zen');
      await checkGuidelines(tester, 'slash zen $lang');

      // The shared pause sheet.
      await tester.tap(find.byTooltip(bn ? 'বিরতি' : 'Pause'));
      await settle(tester);
      await checkGuidelines(tester, 'pause sheet $lang');

      // MoodCanvas: a coloring page and Free Painting.
      await pumpSmall(tester, 'mood_canvas', lang: lang, mode: 'coloring');
      await tapLabel(tester, RegExp(bn ? r', (সহজ|মাঝারি|বিস্তারিত)$' : r', (Simple|Medium|Detailed)$'));
      await checkGuidelines(tester, 'canvas coloring $lang');
      await pumpSmall(tester, 'mood_canvas', lang: lang, mode: 'free');
      await checkGuidelines(tester, 'canvas painting $lang');
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
    });
  }

  testWidgets('reduce motion: a tapped area takes its colour at once, with no ripple', (tester) async {
    reduceMotion = true;
    addTearDown(() => reduceMotion = false);
    await pumpSmall(tester, 'mood_canvas', mode: 'coloring');
    await tapLabel(tester, RegExp(r', Simple$'));
    final page = find.bySemanticsLabel(RegExp(r'^Coloring page'));
    await tester.tapAt(tester.getCenter(page.first));
    await tester.pump();
    final state = tester.state<ColoringScreenState>(find.byType(ColoringScreen));
    expect(state.doc.fills, isNotEmpty);
    expect(state.ripple.isAnimating, isFalse);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });
}
