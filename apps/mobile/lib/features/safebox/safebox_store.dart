import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

/// One comforting item. The item itself never leaves the device (spec §7.5); only its
/// title and kind are sent to the server so Companion and Emergency Support can point to it.
class SafeboxEntry {
  SafeboxEntry({required this.id, required this.kind, required this.title, required this.createdAt, this.caption, this.text, this.bytes, this.mime, this.durationSec});

  final String id;
  final String kind; // photo | voice | playlist | note
  final String title;
  final DateTime createdAt;
  final String? caption;
  final String? text; // playlist link or note text
  final Uint8List? bytes; // photo or voice note
  final String? mime;
  final int? durationSec;

  static String newId() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }
}

abstract class SafeboxStore {
  Future<List<SafeboxEntry>> list();
  Future<void> put(SafeboxEntry e);
  Future<void> delete(String id);
  /// Removes every item and the device key ("Delete my data").
  Future<void> clear();
  bool get persistent;
}

/// Items in the app's private folder, each sealed with AES-256-GCM. The key is generated on the
/// device and kept in the platform keystore (Android Keystore / iOS Keychain), never exported.
class EncryptedFileStore implements SafeboxStore {
  /// [dir] is for tests; the app uses its private application-support folder.
  EncryptedFileStore({FlutterSecureStorage? keys, Directory? dir}) : _keys = keys ?? const FlutterSecureStorage(), _dir = dir;

  final FlutterSecureStorage _keys;
  final _aes = AesGcm.with256bits();
  SecretKey? _key;
  Directory? _dir;

  static const _keyName = 'mp.safebox.key';

  @override
  bool get persistent => true;

  Future<SecretKey> _secret() async {
    if (_key != null) return _key!;
    var b64 = await _keys.read(key: _keyName);
    if (b64 == null) {
      final r = Random.secure();
      b64 = base64Encode(List.generate(32, (_) => r.nextInt(256)));
      await _keys.write(key: _keyName, value: b64);
    }
    return _key = SecretKey(base64Decode(b64));
  }

  Future<Directory> _folder() async {
    if (_dir != null) return _dir!;
    final d = Directory('${(await getApplicationSupportDirectory()).path}/safebox');
    if (!await d.exists()) await d.create(recursive: true);
    return _dir = d;
  }

  File _file(Directory d, String id) => File('${d.path}/$id.mpbox');

  @override
  Future<void> put(SafeboxEntry e) async {
    final meta = utf8.encode(jsonEncode({
      'id': e.id, 'kind': e.kind, 'title': e.title, 'createdAt': e.createdAt.toIso8601String(),
      'caption': e.caption, 'text': e.text, 'mime': e.mime, 'durationSec': e.durationSec,
    }));
    final bytes = e.bytes ?? Uint8List(0);
    final packed = BytesBuilder(copy: false)
      ..add((ByteData(4)..setUint32(0, meta.length)).buffer.asUint8List())
      ..add(meta)
      ..add(bytes);
    final box = await _aes.encrypt(packed.takeBytes(), secretKey: await _secret());
    await _file(await _folder(), e.id).writeAsBytes(box.concatenation(), flush: true);
  }

  @override
  Future<List<SafeboxEntry>> list() async {
    final d = await _folder();
    final key = await _secret();
    final out = <SafeboxEntry>[];
    await for (final f in d.list()) {
      if (f is! File || !f.path.endsWith('.mpbox')) continue;
      try {
        final box = SecretBox.fromConcatenation(await f.readAsBytes(), nonceLength: _aes.nonceLength, macLength: _aes.macAlgorithm.macLength);
        final plain = Uint8List.fromList(await _aes.decrypt(box, secretKey: key));
        final len = ByteData.sublistView(plain, 0, 4).getUint32(0);
        final m = jsonDecode(utf8.decode(plain.sublist(4, 4 + len))) as Map<String, dynamic>;
        final data = plain.sublist(4 + len);
        out.add(SafeboxEntry(
          id: m['id'] as String, kind: m['kind'] as String, title: m['title'] as String, createdAt: DateTime.parse(m['createdAt'] as String),
          caption: m['caption'] as String?, text: m['text'] as String?, mime: m['mime'] as String?, durationSec: m['durationSec'] as int?,
          bytes: data.isEmpty ? null : data,
        ));
      } catch (_) {
        // A damaged or foreign file is skipped rather than breaking the whole Safe Box.
      }
    }
    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  @override
  Future<void> delete(String id) async {
    final f = _file(await _folder(), id);
    if (await f.exists()) await f.delete();
  }

  @override
  Future<void> clear() async {
    final d = await _folder();
    if (await d.exists()) await d.delete(recursive: true);
    _dir = null;
    _key = null;
    await _keys.delete(key: _keyName);
  }
}

/// Browser preview and tests: same behaviour, kept in memory only.
class MemorySafeboxStore implements SafeboxStore {
  final Map<String, SafeboxEntry> _items = {};

  @override
  bool get persistent => false;

  @override
  Future<List<SafeboxEntry>> list() async => _items.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<void> put(SafeboxEntry e) async => _items[e.id] = e;

  @override
  Future<void> delete(String id) async => _items.remove(id);

  @override
  Future<void> clear() async => _items.clear();
}

final safeboxStoreProvider = Provider<SafeboxStore>((_) => kIsWeb ? MemorySafeboxStore() : EncryptedFileStore());
