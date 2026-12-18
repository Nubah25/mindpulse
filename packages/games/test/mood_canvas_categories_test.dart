// MoodCanvas's categories: each one shows only its own designs, with each tile showing its own picture, however
// fast the person switches, offline (the bundled designs) or with the server's list.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/mindpulse_games.dart';
import 'package:mindpulse_games/src/games/mood_canvas/catalog.dart';
import 'package:mindpulse_games/src/games/mood_canvas/mood_canvas.dart';

import 'mood_canvas_test.dart' show Host, settle, done;

/// The bundled designs: id → category.
final Map<String, String> bundled = {
  for (final e in (jsonDecode(File('assets/mood_canvas/index.json').readAsStringSync()) as Map)['designs'] as List) '${e['id']}': '${e['category']}',
};

Future<void> openPicker(WidgetTester tester, GameHost host, {Map<String, dynamic> config = const {}}) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: buildGame('mood_canvas', config: config, lang: 'en', host: host, mode: 'coloring')!)));
  await settle(tester);
}

Future<void> chooseCategory(WidgetTester tester, String name, {bool wait = true}) async {
  final chip = find.widgetWithText(ChoiceChip, name);
  await tester.ensureVisible(chip);
  await tester.tap(chip);
  await tester.pump(const Duration(milliseconds: 10));
  if (wait) await settle(tester);
}

/// Every tile in the grid, scrolled from top to bottom: its design id and the design its picture shows.
Future<Map<String, String?>> tiles(WidgetTester tester) async {
  final seen = <String, String?>{};
  final grid = find.byType(GridView);
  for (var i = 0; i < 12; i++) {
    for (final s in tester.stateList<DesignThumbState>(find.byType(DesignThumb))) {
      seen[s.widget.id] = s.shownId;
    }
    final before = seen.length;
    await tester.drag(grid, const Offset(0, -500));
    await settle(tester, 60);
    for (final s in tester.stateList<DesignThumbState>(find.byType(DesignThumb))) {
      seen[s.widget.id] = s.shownId;
    }
    if (seen.length == before) break;
  }
  return seen;
}

void expectOnly(Map<String, String?> shown, String category, Map<String, String> catalogue) {
  expect(shown, isNotEmpty);
  for (final MapEntry(key: id, value: picture) in shown.entries) {
    expect(catalogue[id], category, reason: '$id is not a $category design');
    expect(picture, id, reason: 'the tile for $id shows the picture of $picture');
  }
  // All of the category, not only some of it.
  expect(shown.keys.toSet(), {for (final e in catalogue.entries) if (e.value == category) e.key});
}

void main() {
  setUpAll(() => GameSound.enabled = false);

  testWidgets('Flowers, then Mandalas, then Animals: three different lists, each only its own designs and pictures', (tester) async {
    await openPicker(tester, Host().host());
    final lists = <String, Set<String>>{};
    for (final (chip, category) in [('Flowers', 'flowers'), ('Mandalas', 'mandala'), ('Animals', 'animals')]) {
      await chooseCategory(tester, chip);
      final shown = await tiles(tester);
      expectOnly(shown, category, bundled);
      lists[category] = shown.keys.toSet();
    }
    expect(lists['flowers']!.intersection(lists['mandala']!), isEmpty);
    expect(lists['mandala']!.intersection(lists['animals']!), isEmpty);
    expect(lists['flowers']!.intersection(lists['animals']!), isEmpty);
    expect(lists.values.every((l) => l.length >= 10), isTrue);
    await done(tester);
  });

  testWidgets('every category, one after another and back again', (tester) async {
    await openPicker(tester, Host().host());
    final names = {for (final e in designCategories.entries) e.key: e.value.$1};
    for (final category in [...designCategories.keys, 'flowers', 'mandala']) {
      await chooseCategory(tester, names[category]!);
      expectOnly(await tiles(tester), category, bundled);
    }
    await done(tester);
  });

  testWidgets('fast switching (Flowers → Animals → Flowers within a second) ends on the right list and pictures', (tester) async {
    await openPicker(tester, Host().host());
    await chooseCategory(tester, 'Flowers', wait: false);
    await chooseCategory(tester, 'Animals', wait: false);
    await chooseCategory(tester, 'Flowers', wait: false);
    await settle(tester);
    expectOnly(await tiles(tester), 'flowers', bundled);
    // And back the other way, with the pictures still loading from the first switch.
    await chooseCategory(tester, 'Animals', wait: false);
    await chooseCategory(tester, 'Mandalas', wait: false);
    await settle(tester);
    expectOnly(await tiles(tester), 'mandala', bundled);
    await done(tester);
  });

  testWidgets("the server's list: its categories are kept apart, and a design with no category or an unknown one is never shown", (tester) async {
    final list = [
      for (final e in bundled.entries) {'id': e.key, 'title': e.key, 'category': e.value, 'difficulty': 'medium', 'regions': 1},
      {'id': 'flowers-daisy', 'title': 'A repeat', 'category': 'animals', 'difficulty': 'simple', 'regions': 1}, // a repeated id
      {'id': 'custom-x', 'title': 'No category', 'difficulty': 'simple', 'regions': 1, 'svg': '<svg/>'},
      {'id': 'custom-y', 'title': 'Unknown', 'category': 'robots', 'difficulty': 'simple', 'regions': 1, 'svg': '<svg/>'},
    ];
    await openPicker(tester, Host().host(), config: {'designs': list});
    for (final (chip, category) in [('Animals', 'animals'), ('Flowers', 'flowers'), ('Happy things', 'happy')]) {
      await chooseCategory(tester, chip);
      final shown = await tiles(tester);
      expectOnly(shown, category, bundled);
      expect(shown.keys, isNot(contains('custom-x')));
      expect(shown.keys, isNot(contains('custom-y')));
    }
    await done(tester);
  });

  test('offline: the bundled index alone gives every category at least three designs, each in one category', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final cat = await DesignCatalog.load(const {});
    expect(cat.categories, designCategories.keys.toList());
    for (final c in designCategories.keys) {
      final mine = cat.inCategory(c);
      expect(mine.length, greaterThanOrEqualTo(3), reason: c);
      expect(mine.every((e) => e.category == c), isTrue);
    }
    expect(cat.entries.map((e) => e.id).toSet(), hasLength(cat.entries.length));
  });

  test('a design with no category is left out rather than filed under another one', () {
    expect(DesignEntry.fromJson({'id': 'x', 'title': 'x'}).category, '');
  });
}
