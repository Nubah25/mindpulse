import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// After "Delete my data": what this phone still kept for that account outside the Safe Box — MoodCanvas pictures,
/// game progress, drafts and settings, and answers still waiting to be sent (Weekly Progress, medicine reminders).
/// Every such setting carries the account's id at its end, so no other account's data is touched.
Future<void> forgetAccountOnPhone(SharedPreferences prefs, String userId, {Future<Directory> Function()? base}) async {
  for (final key in prefs.getKeys().toList()) {
    if (key.endsWith('@$userId') || key.endsWith('.$userId')) await prefs.remove(key);
  }
  if (kIsWeb) return;
  final root = base != null ? await base() : await getApplicationSupportDirectory();
  final pictures = Directory('${root.path}${Platform.pathSeparator}moodcanvas${Platform.pathSeparator}u-$userId');
  if (await pictures.exists()) await pictures.delete(recursive: true);
}
