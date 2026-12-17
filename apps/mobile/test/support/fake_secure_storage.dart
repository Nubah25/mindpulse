import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Behaves like flutter_secure_storage 9.2.4 on Android (FlutterSecureStorage.java), which the package's own mock
/// does not: there are two stores, and every call made with `encryptedSharedPreferences: true` first MOVES whatever
/// is in the plain store into the encrypted one, replacing entries of the same name (checkAndMigrateToEncrypted).
/// Tests run on a computer, where the package never sends the Android options, so [like] reads them itself.
class FakeAndroidSecureStorage {
  final plain = <String, String>{};
  final encrypted = <String, String>{};
  final calls = <String>[];

  /// Throw from the next calls of this kind ("read", "write"…), like a broken or busy Android Keystore.
  final failing = <String>{};

  /// A storage with the same Android options as [real].
  FlutterSecureStorage like(FlutterSecureStorage real) => _Handle(this, real.aOptions.params['encryptedSharedPreferences'] == 'true');

  Future<Map<String, String>> _store(bool useEncrypted, String call) async {
    calls.add(call);
    await Future<void>.delayed(const Duration(milliseconds: 1)); // the real one answers from another thread
    if (failing.contains(call.split(' ').first)) throw PlatformException(code: 'Exception encountered', message: call);
    if (!useEncrypted) return plain;
    encrypted.addAll(plain);
    plain.clear();
    return encrypted;
  }
}

class _Handle implements FlutterSecureStorage {
  _Handle(this._fake, this._encrypted);
  final FakeAndroidSecureStorage _fake;
  final bool _encrypted;

  @override
  Future<String?> read({required String key, Object? iOptions, Object? aOptions, Object? lOptions, Object? webOptions, Object? mOptions, Object? wOptions}) async =>
      (await _fake._store(_encrypted, 'read $key'))[key];
  @override
  Future<void> write({required String key, required String? value, Object? iOptions, Object? aOptions, Object? lOptions, Object? webOptions, Object? mOptions, Object? wOptions}) async =>
      (await _fake._store(_encrypted, 'write $key'))[key] = value!;
  @override
  Future<void> delete({required String key, Object? iOptions, Object? aOptions, Object? lOptions, Object? webOptions, Object? mOptions, Object? wOptions}) async =>
      (await _fake._store(_encrypted, 'delete $key')).remove(key);
  @override
  Future<void> deleteAll({Object? iOptions, Object? aOptions, Object? lOptions, Object? webOptions, Object? mOptions, Object? wOptions}) async =>
      (await _fake._store(_encrypted, 'deleteAll')).clear();
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}
