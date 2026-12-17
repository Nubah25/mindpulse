import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The ONE way this app talks to the phone's secure storage. Always use [secureStorage]; never make another
/// `FlutterSecureStorage()` with other options.
///
/// On Android the plugin keeps two separate stores, and every call made with `encryptedSharedPreferences: true`
/// first moves whatever is in the plain store into the encrypted one, replacing entries of the same name. Versions
/// up to build 44 kept the sign-in token with that option and the Safe Box key without it, so each app start moved
/// the Safe Box key out of reach, a new key was made, and everything saved before could no longer be opened.
const secureStorage = FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true));

/// Only for [LegacySafeboxKeys]: the plain store older versions used for the Safe Box key.
const _plainStorage = FlutterSecureStorage();

/// The first characters of a key's SHA-256: names a key without revealing it.
Future<String> keyFingerprint(String b64) async {
  final h = await Sha256().hash(utf8.encode(b64));
  return h.bytes.take(8).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

/// Safe Box keys left by versions up to build 44. Up to two of them can still be saved: the newest is in the plain
/// store, the one before it in the encrypted store under the same name, and the next call to [secureStorage] would
/// replace the second with the first. [rescue] gives the newest its own name first, so both survive. Keys are only
/// ever copied or renamed here, never dropped.
class LegacySafeboxKeys {
  LegacySafeboxKeys({FlutterSecureStorage? plain, FlutterSecureStorage? main}) : _plain = plain ?? _plainStorage, _main = main ?? secureStorage;

  final FlutterSecureStorage _plain, _main;

  static const oldName = 'mp.safebox.key';
  static const _prefsKey = 'mp.safebox.rescued'; // fingerprints only
  static String _name(String fingerprint) => 'mp.safebox.old.$fingerprint';

  Future<void>? _rescue;

  /// Must finish before anything else uses [secureStorage]. Safe to call any number of times.
  Future<void> rescue() => _rescue ??= _run();

  Future<void> _run() async {
    if (kIsWeb) return;
    try {
      final key = await _plain.read(key: oldName);
      if (key == null) return;
      final fp = await keyFingerprint(key);
      // Remember the name first, then copy, check the copy, and only then take away the old name.
      final prefs = await SharedPreferences.getInstance();
      final known = prefs.getStringList(_prefsKey) ?? const [];
      if (!known.contains(fp)) await prefs.setStringList(_prefsKey, [...known, fp]);
      await _plain.write(key: _name(fp), value: key);
      if (await _plain.read(key: _name(fp)) != key) return;
      await _plain.delete(key: oldName);
    } catch (e) {
      debugPrint('MindPulse: could not look for an older Safe Box key (${e.runtimeType})');
    }
  }

  /// Every older key this phone still has.
  Future<List<String>> all() async {
    await rescue();
    final prefs = await SharedPreferences.getInstance();
    final names = [for (final fp in prefs.getStringList(_prefsKey) ?? const <String>[]) _name(fp), oldName];
    final out = <String>[];
    for (final n in names) {
      final v = await _main.read(key: n);
      if (v != null && !out.contains(v)) out.add(v);
    }
    return out;
  }
}

final legacySafeboxKeys = LegacySafeboxKeys();
