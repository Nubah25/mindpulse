// "Delete my data" also removes what the phone kept for that account outside the Safe Box, and nothing of anyone else.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse/features/settings/forget_account.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('pictures, game data and waiting answers of the deleted account go; other accounts keep theirs', () async {
    const gone = '0d2c8b85-0e59-4590-8bf9-728c5cc65f68', other = '4b2feece-fdfe-4af9-9d77-3846133ecf6e';
    SharedPreferences.setMockInitialValues({
      'games.drafts@$gone': '{}', 'games.progress.mood_canvas@$gone': '{}', 'wp.pending.$gone': '{}', 'medicine.answers.$gone': '[]',
      'games.drafts@$other': '{}', 'wp.pending.$other': '{}', 'games.seen.mindword': true, 'mp.lang': 'bn',
    });
    final prefs = await SharedPreferences.getInstance();
    final root = await Directory.systemTemp.createTemp('mp');
    addTearDown(() => root.delete(recursive: true));
    for (final id in [gone, other]) {
      await File('${root.path}/moodcanvas/u-$id/art_1.json').create(recursive: true);
    }

    await forgetAccountOnPhone(prefs, gone, base: () async => root);

    expect(prefs.getKeys(), {'games.drafts@$other', 'wp.pending.$other', 'games.seen.mindword', 'mp.lang'});
    expect(Directory('${root.path}/moodcanvas/u-$gone').existsSync(), isFalse);
    expect(File('${root.path}/moodcanvas/u-$other/art_1.json').existsSync(), isTrue);
  });
}
