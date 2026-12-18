import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/src/games/mood_canvas/catalog.dart';
import 'package:mindpulse_games/src/games/mood_canvas/svg.dart';

void main() {
  group('path data', () {
    test('absolute and relative lines, H and V, closed', () {
      final (p, closed) = parsePathData('M10 10 h80 v80 H10 z');
      expect(closed, isTrue);
      expect(p.getBounds(), const Rect.fromLTRB(10, 10, 90, 90));
      expect(p.contains(const Offset(50, 50)), isTrue);
      final (q, c2) = parsePathData('m10,10 l80,0 0,80 -80,0 Z');
      expect(c2, isTrue);
      expect(q.getBounds(), const Rect.fromLTRB(10, 10, 90, 90));
    });

    test('curves (C, S, Q, T) and numbers written tightly', () {
      final (p, closed) = parsePathData('M0 50C0-10 100-10 100 50S0 110 0 50zM200 50q50-50 100 0t100 0-200 0z');
      expect(closed, isTrue);
      expect(p.contains(const Offset(50, 40)), isTrue);
      // t reflects the last control point: the second hump dips below y=50.
      expect(p.contains(const Offset(250, 40)), isTrue);
      expect(p.contains(const Offset(350, 60)), isTrue);
      expect(p.contains(const Offset(250, 60)), isFalse);
    });

    test('arcs, including flags written without spaces', () {
      final (p, closed) = parsePathData('M10 50 A40 40 0 1 1 90 50 A40 40 0 1 1 10 50 Z');
      expect(closed, isTrue);
      expect(p.contains(const Offset(50, 50)), isTrue);
      for (final path in [p, parsePathData('M10 50a40 40 0 1180 0 40 40 0 11-80 0z').$1]) {
        expect(path.contains(const Offset(50, 12)), isTrue);
        expect(path.contains(const Offset(12, 50)), isTrue);
        expect(path.contains(const Offset(50, 8)), isFalse);
        expect(path.contains(const Offset(15, 15)), isFalse);
      }
    });

    test('a part without Z is not closed', () {
      expect(parsePathData('M0 0 L10 0 L10 10').$2, isFalse);
      expect(parsePathData('M0 0 L10 0 L10 10 Z M20 20 L30 20 L30 30').$2, isFalse);
      expect(parsePathData('').$2, isFalse);
    });
  });

  test('a design: areas in order, line art, text, details; the topmost area under a point', () {
    final d = parseDesign('''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" data-title="Tiny &amp; calm" data-category="happy" data-difficulty="simple">
  <g id="regions"><path id="bg" d="M0 0H100V100H0Z"/><path id="dot" d="M40 40H60V60H40Z"/></g>
  <g id="lines" stroke-width="3"><path d="M0 90 L100 90"/><text x="50" y="20" font-size="12" text-anchor="middle">Breathe</text></g>
</svg>''');
    expect(d.title, 'Tiny & calm');
    expect((d.category, d.difficulty, d.lineWidth), ('happy', 'simple', 3.0));
    expect(d.regions.map((r) => r.id), ['bg', 'dot']);
    expect(d.lines, hasLength(1));
    expect(d.texts.single.text, 'Breathe');
    expect(d.regionAt(const Offset(50, 50))!.id, 'dot');
    expect(d.regionAt(const Offset(10, 10))!.id, 'bg');
    expect(d.regionAt(const Offset(150, 10)), isNull);
    expect(d.problems(), isEmpty);
  });

  test('problems: an open area, a repeated id, nothing to fill', () {
    final open = parseDesign('<svg viewBox="0 0 10 10"><g id="regions"><path id="a" d="M0 0 L5 0 L5 5"/><path id="a" d="M0 0H5V5Z"/></g></svg>');
    expect(open.problems(), containsAll(['area "a" is not closed', 'two areas share the id "a"']));
    expect(parseDesign('<svg viewBox="0 0 10 10"><path d="M0 0 L5 5"/></svg>').problems(), ['no fillable areas (closed <path>s with an id)']);
    expect(() => parseDesign('<html></html>'), throwsFormatException);
  });

  test('every bundled design reads cleanly and matches the index', () {
    final index = (jsonDecode(File('assets/mood_canvas/index.json').readAsStringSync()) as Map)['designs'] as List;
    expect(index.length, greaterThanOrEqualTo(80));
    final perCategory = <String, int>{};
    for (final e in index.cast<Map>()) {
      final d = parseDesign(File('assets/mood_canvas/designs/${e['id']}.svg').readAsStringSync());
      expect(d.problems(), isEmpty, reason: '${e['id']}');
      expect(d.regions.length, e['regions'], reason: '${e['id']}');
      expect((d.title, d.category, d.difficulty), (e['title'], e['category'], e['difficulty']));
      expect(d.viewBox, const Rect.fromLTWH(0, 0, 400, 400));
      perCategory[d.category] = (perCategory[d.category] ?? 0) + 1;
      if (d.category == 'inspirational') expect(d.texts, isNotEmpty);
    }
    expect(perCategory.keys, hasLength(10));
    // At least ten in each category, all bundled (so they colour offline).
    expect(perCategory.values.every((n) => n >= 10), isTrue, reason: '$perCategory');
  });

  test('each bundled design is its own artwork, in exactly one category', () {
    final index = (jsonDecode(File('assets/mood_canvas/index.json').readAsStringSync()) as Map)['designs'] as List;
    final ids = <String>{}, art = <String, String>{};
    for (final e in index.cast<Map>()) {
      expect(ids.add('${e['id']}'), isTrue, reason: 'repeated id ${e['id']}');
      expect(designCategories.keys, contains(e['category']), reason: '${e['id']}');
      // The drawing itself, without its title and category: the same artwork never appears twice.
      final body = File('assets/mood_canvas/designs/${e['id']}.svg').readAsStringSync().replaceFirst(RegExp(r'<svg[^>]*>'), '');
      expect(art[body], isNull, reason: '${e['id']} is the same picture as ${art[body]}');
      art[body] = '${e['id']}';
    }
  });
}
