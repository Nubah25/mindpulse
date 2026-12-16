// Every asset the games ship is used, and is recorded in docs/game-asset-licences.md (no orphans, nothing unlisted).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/mindpulse_games.dart';

String _name(FileSystemEntity f) => f.uri.pathSegments.last;
List<String> _files(String dir) => [for (final f in Directory(dir).listSync().whereType<File>()) _name(f)]..sort();

/// All the Dart source of the games (and the web embed), to look for where an asset is used.
final _code = [
  for (final f in [...Directory('lib').listSync(recursive: true), ...Directory('embed/lib').listSync(recursive: true)].whereType<File>().where((f) => f.path.endsWith('.dart')))
    f.readAsStringSync(),
].join('\n');

final _licences = File('../../docs/game-asset-licences.md').readAsStringSync();

void main() {
  test('sounds: exactly the effects the games know, each one played somewhere, each one in the licence file', () {
    final files = _files('assets/sounds');
    expect(files, [for (final e in GameSound.effects.toList()..sort()) '$e.wav']);
    for (final e in GameSound.effects) {
      expect(_code.contains("'$e'"), isTrue, reason: '$e is never played');
      final range = RegExp(r'^(fx_[a-z]+)(\d)$').firstMatch(e);
      expect(_licences.contains('`$e`') || (range != null && _licences.contains('`${range[1]}1`–`${range[1]}')), isTrue, reason: '$e not in the licence file');
    }
  });

  test('logos: every file is a game logo (or its small version) and is listed', () {
    final known = {for (final f in GameLogo.files.values) ...['$f.svg', '$f-small.svg']};
    for (final f in _files('assets/logos')) {
      expect(known, contains(f), reason: '$f is not used');
      expect(_licences, contains(f.replaceAll('.svg', '')), reason: '$f not in the licence file');
    }
    // The master copies, the app's and the web's are the same files.
    expect(_files('../../assets/games/logos'), _files('assets/logos'));
    expect(_files('../../apps/web/public/game-logos'), _files('assets/logos'));
  });

  test('colouring pages: every design file is in the index and every index entry has its file', () {
    final index = jsonDecode(File('assets/mood_canvas/index.json').readAsStringSync()) as Map;
    final ids = [for (final d in index['designs'] as List) '${(d as Map)['id']}.svg']..sort();
    expect(_files('assets/mood_canvas/designs'), ids);
    for (final d in index['designs'] as List) {
      expect((d as Map)['licence'], isNotEmpty, reason: '${d['id']}: licence');
      expect(d['source'], isNotEmpty, reason: '${d['id']}: source');
    }
    expect(_licences, contains('`designs/*.svg`'));
    expect(_licences, contains('`index.json`'));
  });

  test('content files: each is read by its game and listed', () {
    for (final (dir, used) in [('assets/mindword', ['words.json', 'guesses.txt']), ('assets/candy_bloom', ['levels.json']), ('assets/mood_canvas', ['index.json'])]) {
      expect(_files(dir), used..sort(), reason: dir);
      for (final f in used) {
        expect(_code.contains(f), isTrue, reason: '$f is never read');
        expect(_licences, contains('`$f`'), reason: '$f not in the licence file');
      }
    }
  });

  test('every asset folder in pubspec.yaml exists and is covered by the licence file', () {
    final folders = RegExp(r'^\s+- (assets/[^\s]+)$', multiLine: true).allMatches(File('pubspec.yaml').readAsStringSync()).map((m) => m[1]!).toList();
    expect(folders, isNotEmpty);
    for (final f in folders) {
      expect(Directory(f).existsSync(), isTrue, reason: f);
      final top = f.split('/').take(2).join('/');
      expect(_licences.contains(top), isTrue, reason: '$top not in the licence file');
    }
  });
}
