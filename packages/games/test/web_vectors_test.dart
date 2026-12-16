/// Candy Bloom and Fresh Slash must play the same on the web as on the phone. The shared vectors are compiled to JavaScript
/// (tool/web_vectors.dart) and run in Node: same boards, drops, fruit flights and scores, or this fails.
@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the web build makes exactly the same boards, drops, fruit flights and scores', () async {
    final compile = await Process.run('dart', ['compile', 'js', '-O1', 'tool/web_vectors.dart', '-o', 'build/web_vectors.js'], runInShell: true);
    expect(compile.exitCode, 0, reason: '${compile.stdout}${compile.stderr}');
    final run = await Process.run('node', ['build/web_vectors.js'], runInShell: true);
    expect(run.exitCode, 0, reason: '${run.stdout}${run.stderr}');
    expect('${run.stdout}', contains('orchards match'));
  }, timeout: const Timeout(Duration(minutes: 4)));
}
