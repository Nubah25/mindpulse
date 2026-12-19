import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/mindpulse_games.dart';
import 'package:mindpulse_games/src/games/mood_canvas/coloring.dart';
import 'package:mindpulse_games/src/games/mood_canvas/document.dart';
import 'package:mindpulse_games/src/games/mood_canvas/painting.dart';

class Host {
  final sessions = <GameResult>[];
  final store = MemoryArtworkStore();
  final exported = <String>[];
  final safe = <String>[];
  final progress = <Map<String, dynamic>>[];
  int exits = 0;

  GameHost host({bool extras = true, Map<String, dynamic>? saved}) => GameHost(
        onSession: sessions.add,
        onExit: () => exits++,
        progress: saved,
        onProgress: progress.add,
        artworks: store,
        onExportImage: extras
            ? (png, name) async {
                exported.add(name);
                return png.isNotEmpty;
              }
            : null,
        onAddToSafeBox: extras
            ? (png, title) async {
                safe.add(title);
                return true;
              }
            : null,
      );
}

Future<void> pump(WidgetTester tester, GameHost host, {String? mode, Map<String, dynamic> config = const {}, String lang = 'en'}) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('mood_canvas', config: config, lang: lang, host: host, mode: mode)!)));
  await settle(tester);
}

/// Lets real async work (asset reads, image encoding) finish, then draws.
Future<void> settle(WidgetTester tester, [int ms = 120]) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> press(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label).first);
  await tester.pump(const Duration(milliseconds: 50));
}

/// The coloring editor's state, to check what a tap did.
ColoringScreenState coloring(WidgetTester tester) => tester.state<ColoringScreenState>(find.byType(ColoringScreen));

Future<void> done(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await settle(tester, 30);
}

void main() {
  setUpAll(() => GameSound.enabled = false);

  testWidgets('home: three ways in, a mood row, nothing logged for just looking', (tester) async {
    final h = Host();
    await pump(tester, h.host());
    expect(find.text('What would you like to do?'), findsOneWidget);
    for (final t in ['Free Painting', 'Mood Coloring', 'My Gallery']) {
      expect(find.text(t), findsOneWidget);
    }
    for (final m in ['Stressed', 'Anxious', 'Low', 'Tired', 'Okay', 'Happy']) {
      expect(find.widgetWithText(ActionChip, m), findsOneWidget);
    }
    expect(find.byType(GameLogo), findsWidgets);
    await done(tester);
    expect(h.sessions, isEmpty);
  });

  testWidgets('a mood suggests a category; levels filter the pages', (tester) async {
    final h = Host();
    await pump(tester, h.host());
    await tester.tap(find.widgetWithText(ActionChip, 'Anxious'));
    await settle(tester);
    expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Ocean')).selected, isTrue);
    expect(find.bySemanticsLabel(RegExp(r', (Simple|Medium|Detailed)$')), findsAtLeast(4));
    await tester.tap(find.widgetWithText(FilterChip, 'Simple'));
    await settle(tester);
    final simple = find.bySemanticsLabel(RegExp(r', Simple$')).evaluate().length;
    expect(simple, greaterThan(0));
    expect(find.bySemanticsLabel(RegExp(r', (Medium|Detailed)$')), findsNothing);
    await done(tester);
  });

  testWidgets('coloring: tap fills an area, undo/redo, magic colour, finish and save; one session logged', (tester) async {
    final h = Host();
    await pump(tester, h.host(), mode: 'coloring');
    // Stressed → coloring opens the picker; mandalas come first.
    expect(find.text('Mood Coloring'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp(r', (Simple|Medium|Detailed)$')).first);
    await settle(tester);
    final s = coloring(tester);
    final total = s.d.regions.length;
    expect(find.bySemanticsLabel(RegExp('0 of $total areas coloured')), findsWidgets);

    // Tap the middle of the page: the area there gets the current colour.
    final page = tester.getCenter(find.byType(ColoringScreen));
    final view = find.bySemanticsLabel(RegExp(r'^Coloring page'));
    await tester.tapAt(tester.getCenter(view));
    await tester.pump(const Duration(milliseconds: 400));
    expect(s.doc.fills, hasLength(1));
    expect(s.doc.fills.values.single.color, s.color);
    expect(page, isNotNull);

    await press(tester, 'Undo');
    expect(s.doc.fills, isEmpty);
    await press(tester, 'Redo');
    expect(s.doc.fills, hasLength(1));

    await press(tester, 'Magic colour: fill the empty areas');
    await tester.pump(const Duration(milliseconds: 100));
    expect(s.doc.fills, hasLength(total));
    expect(find.text("I'm done"), findsOneWidget);
    expect(find.text('Every area has colour. Lovely!'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text("I'm done"));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await settle(tester);
    expect(find.text('Beautiful work'), findsOneWidget);
    expect(find.text('Export PNG'), findsOneWidget);
    expect(find.text('Add to Safe Box'), findsOneWidget);
    expect(find.text('Set as wallpaper'), findsNothing, reason: 'only on Android hosts');
    expect(find.text('Save to Gallery'), findsNothing, reason: 'removed: pictures save by themselves');
    expect(find.text('Color another'), findsOneWidget);
    expect(find.text('Keep coloring'), findsOneWidget);
    expect(h.store.items, hasLength(1));
    final saved = h.store.items.values.single.meta;
    expect((saved.mode, saved.completed, saved.progress), ('coloring', true, 1.0));
    expect(saved.thumb, isNotNull);

    await tester.runAsync(() async {
      await tester.tap(find.text('Export PNG'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
      await tester.tap(find.text('Add to Safe Box'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await settle(tester);
    expect(h.exported.single, startsWith('moodcanvas-'));
    expect(h.safe, hasLength(1));

    await tester.runAsync(() async {
      await tester.tap(find.text('Color another'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await settle(tester);
    expect(find.text('Mood Coloring'), findsOneWidget);
    expect(h.sessions, hasLength(1));
    final m = h.sessions.single.metrics;
    expect(h.sessions.single.completed, isTrue);
    expect(h.sessions.single.mode, 'coloring');
    expect(m['mode'], 'coloring');
    expect(m['category'], 'mandala');
    expect(m['fills'], total);
    expect(m['undoCount'], 1);
    expect(m['completed'], true);
    expect(m['exported'], true);
    expect(m['saved'], true, reason: 'the finished page is in My Gallery');
    expect(m['colorsUsedCount'], greaterThan(1));
    for (final k in ['designId', 'difficulty', 'sessionLengthS', 'strokes', 'paletteUsed', 'saved']) {
      expect(m, contains(k));
    }
    await done(tester);
  });

  testWidgets('continue coloring: an unfinished page shows on the home and opens where it was left', (tester) async {
    final h = Host();
    await pump(tester, h.host(), mode: 'coloring');
    await tester.tap(find.bySemanticsLabel(RegExp(r', (Simple|Medium|Detailed)$')).first);
    await settle(tester);
    await tester.tapAt(tester.getCenter(find.bySemanticsLabel(RegExp(r'^Coloring page'))));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(() async {
      await tester.tap(find.bySemanticsLabel('Back to MoodCanvas'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await settle(tester);
    expect(find.text('Continue coloring'), findsOneWidget);
    expect(h.sessions.single.completed, isFalse);
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Continue .*% coloured$')));
    await settle(tester);
    expect(coloring(tester).doc.fills, hasLength(1));
    await done(tester);
  });

  testWidgets("the hub's Continue card: the unfinished page's title, and it opens that page (only ids, never the picture, are synced)", (tester) async {
    final h = Host();
    await pump(tester, h.host(), mode: 'coloring');
    await tester.tap(find.bySemanticsLabel(RegExp(r', (Simple|Medium|Detailed)$')).first);
    await settle(tester);
    final title = coloring(tester).widget.entry.title;
    await tester.tapAt(tester.getCenter(find.bySemanticsLabel(RegExp(r'^Coloring page'))));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(() async {
      await tester.tap(find.bySemanticsLabel('Back to MoodCanvas'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await settle(tester);
    final saved = h.progress.last;
    expect(saved['resume'], {'label': title, 'labelBn': title});
    expect(saved.keys, unorderedEquals(['resume', 'artworkId', 'designId']));
    await done(tester);

    // From the Continue card (no mode): straight back into that page, as it was left.
    await pump(tester, h.host(saved: saved));
    expect(find.byType(ColoringScreen), findsOneWidget);
    expect(coloring(tester).doc.fills, hasLength(1));
    await done(tester);

    // On a device that doesn't have the picture: a kind note, and the other device's card is left alone.
    final other = Host();
    await pump(tester, other.host(saved: saved));
    expect(find.textContaining('kept on the device you coloured it on'), findsOneWidget);
    expect(other.progress, isEmpty);
    await done(tester);
  });

  testWidgets('free painting: a stroke, the bucket, undo, clear with undo; saved to the gallery on leaving', (tester) async {
    final h = Host();
    await pump(tester, h.host(), mode: 'free');
    expect(find.text('Free painting'), findsOneWidget);
    final s = tester.state<PaintingScreenState>(find.byType(PaintingScreen));
    final view = find.bySemanticsLabel(RegExp(r'^Painting page'));
    final c = tester.getCenter(view);
    final g = await tester.startGesture(c);
    for (var i = 1; i <= 10; i++) {
      await g.moveTo(c + Offset(i * 8, i * 3));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pump();
    expect(s.doc.strokeCount, 1);
    expect(s.doc.ops.single, isA<StrokeOp>());

    await press(tester, 'Paint bucket');
    await tester.runAsync(() async {
      await tester.tapAt(c + const Offset(-60, -60));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await settle(tester);
    expect(s.doc.fillCount, 1);
    expect(s.layer.image, isNotNull);

    await press(tester, 'Undo');
    expect(s.doc.fillCount, 0);
    await press(tester, 'More: paper, export, clear');
    await tester.pumpAndSettle();
    expect(find.text('Save to Gallery'), findsNothing);
    for (final t in ['Paper', 'Export PNG', 'Add to Safe Box', 'Clear the page']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    await tester.tap(find.text('Clear the page'));
    await tester.pumpAndSettle();
    expect(s.doc.isBlank, isTrue);
    await tester.tap(find.text('Undo').last);
    await tester.pump();
    expect(s.doc.strokeCount, 1);

    await tester.runAsync(() async {
      await tester.tap(find.bySemanticsLabel('Back to MoodCanvas'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await settle(tester);
    expect(h.store.items.values.single.meta.mode, 'free');
    expect(h.sessions.single.metrics['mode'], 'free');
    expect(h.sessions.single.metrics['saved'], true);
    await done(tester);
  });

  testWidgets('gallery: list, duplicate, delete with undo', (tester) async {
    final h = Host();
    final now = DateTime(2026, 12, 1);
    await h.store.save(Artwork(meta: ArtworkMeta(id: 'a1', mode: 'free', title: 'Painting', createdAt: now, updatedAt: now), png: Uint8List.fromList([1, 2, 3]), state: const {}));
    await pump(tester, h.host());
    expect(find.text('1 pictures'), findsOneWidget);
    await tester.tap(find.text('My Gallery'));
    await settle(tester);
    expect(find.bySemanticsLabel('Painting, Painting, 1 Dec 2026'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Painting, Painting, 1 Dec 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duplicate'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(h.store.items, hasLength(2));
    expect(h.store.items.values.map((a) => a.meta.title), contains('Painting (copy)'));

    await tester.tap(find.bySemanticsLabel('Painting, Painting, 1 Dec 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(h.store.items.keys, isNot(contains('a1')));
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(h.store.items.keys, contains('a1'));
    await done(tester);
  });

  testWidgets('no host extras: no export, Safe Box or wallpaper buttons', (tester) async {
    final h = Host();
    await pump(tester, h.host(extras: false), mode: 'free');
    await press(tester, 'More: paper, export, clear');
    await tester.pumpAndSettle();
    expect(find.text('Save to Gallery'), findsNothing);
    expect(find.text('Paper'), findsOneWidget);
    expect(find.text('Clear the page'), findsOneWidget);
    expect(find.text('Export PNG'), findsNothing);
    expect(find.text('Add to Safe Box'), findsNothing);
    expect(find.text('Set as wallpaper'), findsNothing);
    await done(tester);
  });

  testWidgets('Bangla', (tester) async {
    await pump(tester, Host().host(), lang: 'bn');
    expect(find.text('আপনি কী করতে চান?'), findsOneWidget);
    expect(find.text('মুড কালারিং'), findsOneWidget);
    await done(tester);
  });

  testWidgets('the sync switch is in the pause sheet', (tester) async {
    await pump(tester, Host().host());
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    expect(find.text('Keep my artwork in sync (private)'), findsOneWidget);
    await done(tester);
  });
}

