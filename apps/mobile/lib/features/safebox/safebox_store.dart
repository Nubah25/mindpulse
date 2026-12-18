import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data' show BytesBuilder;

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/secure_storage.dart';
import '../../core/session.dart';

/// One comforting item. It is kept encrypted on this phone (so the Safe Box opens offline and in Emergency Support)
/// and, encrypted, with the account on the server, so the same items are on every device (see safebox_sync.dart).
class SafeboxEntry {
  SafeboxEntry({
    required this.id, required this.kind, required this.title, required this.createdAt,
    this.caption, this.text, this.bytes, this.mime, this.durationSec, bool? hasContent, this.locked = false,
  }) : hasContent = hasContent ?? bytes != null;

  final String id;
  final String kind; // photo | voice | playlist | note
  final String title;
  final DateTime createdAt;
  final String? caption;
  final String? text; // playlist link or note text
  /// The photo or voice note when saving. Not filled in by [SafeboxStore.list]: use [SafeboxStore.content].
  final Uint8List? bytes;
  final String? mime;
  final int? durationSec;
  final bool hasContent;

  /// The item is on the phone but can't be opened right now (its key is missing or the file is damaged).
  final bool locked;

  static String newId() => _hex(List.generate(16, (_) => Random.secure().nextInt(256)));

  SafeboxEntry copyWith({String? title, String? text, String? caption}) => SafeboxEntry(
        id: id, kind: kind, title: title ?? this.title, createdAt: createdAt, caption: caption ?? this.caption, text: text ?? this.text,
        bytes: bytes, mime: mime, durationSec: durationSec, hasContent: hasContent, locked: locked,
      );
}

/// An item that is on the phone but can't be opened right now. Its file is kept.
class SafeboxLocked implements Exception {
  const SafeboxLocked();
  @override
  String toString() => 'SafeboxLocked';
}

/// What the server still has to hear about. [rev] changes with every edit, so a title sent just before an edit
/// doesn't count as the newer one.
typedef SafeboxWaiting = ({String id, String kind, String title, String rev});

/// What the server knows about an item (never its content).
typedef SafeboxKnown = ({String id, String kind, String title, DateTime createdAt});

abstract class SafeboxStore {
  /// Newest first, without photos and recordings (see [content]).
  Future<List<SafeboxEntry>> list();

  /// Saves, then reads the item back. If this completes, the item really is on the phone; if it throws, nothing is.
  Future<void> put(SafeboxEntry e, {Uint8List? thumbnail});

  /// Saves a new title, text or caption.
  Future<void> update(SafeboxEntry e);
  Future<void> delete(String id);

  /// The photo or recording. Throws [SafeboxLocked] when it can't be opened.
  Future<Uint8List> content(String id);
  Future<Uint8List?> thumbnail(String id);

  /// Removes every item of this account and its device key ("Delete my data").
  Future<void> clear();
  bool get persistent;

  /// Fires after every change.
  Stream<void> get changes;

  // ── What the server still has to hear about ──
  Future<List<SafeboxWaiting>> waiting();
  Future<void> sent(String id, String rev);
  Future<List<String>> deletedIds();
  Future<void> deletionSent(String id);

  // ── Changes that came from the server (another device): never sent back ──
  /// Saves an item from the server on this phone.
  Future<void> putSynced(SafeboxEntry e, {Uint8List? thumbnail});

  /// A new title, text or caption from the server. An edit made here and not sent yet wins.
  Future<void> updateSynced(SafeboxEntry e);

  /// Deleted on another device: removed here too, without telling the server again.
  Future<void> removeSynced(String id);

  // ── Items saved by versions up to build 44, which didn't say whose they were ──
  /// How many of them don't belong to an account yet.
  Future<int> unclaimed();

  /// Takes over the items the server says are this account's.
  Future<void> claim(List<SafeboxKnown> known);

  /// Takes over the rest, after the person said they are theirs.
  Future<void> claimRest();
}

String _hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
List<int> _unhex(String s) => [for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16)];

const _kindCodes = ['photo', 'voice', 'playlist', 'note'];
final _aes = AesGcm.with256bits();

Future<Uint8List> _seal(Uint8List plain, List<int> key, List<int> aad) async =>
    (await _aes.encrypt(plain, secretKey: SecretKey(key), aad: aad)).concatenation();

Future<Uint8List> _open(Uint8List sealed, List<int> key, List<int> aad) async {
  final box = SecretBox.fromConcatenation(sealed, nonceLength: _aes.nonceLength, macLength: _aes.macAlgorithm.macLength);
  return Uint8List.fromList(await _aes.decrypt(box, secretKey: SecretKey(key), aad: aad));
}

/// Photos and recordings are worked on away from the screen's thread, so nothing stutters.
Future<Uint8List> _off(Uint8List data, List<int> key, List<int> aad, Future<Uint8List> Function(Uint8List, List<int>, List<int>) f) =>
    data.length < 64 * 1024 ? f(data, key, aad) : Isolate.run(() => f(data, key, aad));

/// The keys of one account's Safe Box, in the phone's secure storage (Android Keystore / iOS Keychain). Each key is
/// kept under its own fingerprint and every file names the key it needs, so a new key can never replace an old one.
class SafeboxKeys {
  SafeboxKeys(this.userId, {FlutterSecureStorage storage = secureStorage, LegacySafeboxKeys? legacy})
      : _storage = storage,
        _legacy = legacy ?? legacySafeboxKeys;

  final String userId;
  final FlutterSecureStorage _storage;
  final LegacySafeboxKeys _legacy;
  Future<({String fp, List<int> key})>? _active;
  final _byFp = <String, List<int>>{};

  String get _pointer => 'mp.safebox.active.$userId';
  static String _name(String fp) => 'mp.safebox.k.$fp';

  /// The key new items are sealed with. Made once: everyone who asks meanwhile waits for the same one. An error
  /// (secure storage didn't answer) is passed on; it never leads to a new key.
  Future<({String fp, List<int> key})> active() => _active ??= _loadOrCreate().catchError((Object e, StackTrace s) {
        _active = null; // the next try asks again
        return Future<({String fp, List<int> key})>.error(e, s);
      });

  Future<({String fp, List<int> key})> _loadOrCreate() async {
    await _legacy.rescue();
    final fp = await _storage.read(key: _pointer);
    if (fp != null) {
      final key = await find(fp);
      if (key != null) return (fp: fp, key: key);
    }
    final r = Random.secure();
    final bytes = List.generate(32, (_) => r.nextInt(256));
    final b64 = base64Encode(bytes);
    final newFp = await keyFingerprint(b64);
    await _storage.write(key: _name(newFp), value: b64);
    if (await _storage.read(key: _name(newFp)) != b64) throw StateError('the Safe Box key was not kept');
    await _storage.write(key: _pointer, value: newFp);
    return (fp: newFp, key: _byFp[newFp] = bytes);
  }

  Future<List<int>?> find(String fp) async {
    final known = _byFp[fp];
    if (known != null) return known;
    await _legacy.rescue();
    final b64 = await _storage.read(key: _name(fp));
    return b64 == null ? null : _byFp[fp] = base64Decode(b64);
  }

  Future<List<List<int>>> legacy() async => [for (final k in await _legacy.all()) base64Decode(k)];

  Future<void> forget() async {
    final fp = await _storage.read(key: _pointer);
    _active = null;
    _byFp.clear();
    await _storage.delete(key: _pointer);
    if (fp != null) await _storage.delete(key: _name(fp));
  }
}

/// Items in the app's private folder, one set of files per item, sealed with AES-256-GCM:
///
///     safebox/<account>/<id>.mpi    details: title, date, caption, note text or link
///                       <id>.mpc    the photo or recording
///                       <id>.mpt    a small picture for the grid
///                       <id>.wait   the server hasn't heard of the title yet (no content)
///                       <id>.gone   deleted here, the server hasn't heard yet (no content)
///     safebox/<id>.mpbox            saved by a version up to build 44, not linked to an account yet
///
/// The details are written last and in one step, so an item is either there completely or not at all, and one damaged
/// item never hides the others.
class EncryptedFileStore implements SafeboxStore {
  /// [dir] is for tests; the app uses its private application-support folder. [userId] is null when signed out.
  EncryptedFileStore({required this.userId, SafeboxKeys? keys, Directory? dir})
      : _keys = keys ?? SafeboxKeys(userId ?? ''),
        _rootDir = dir;

  final String? userId;
  final SafeboxKeys _keys;
  final Directory? _rootDir;
  final _changes = StreamController<void>.broadcast();
  Future<void> _last = Future.value();
  bool _swept = false, _triedOlder = false;

  static final _magic = ascii.encode('MPB2');

  @override
  bool get persistent => true;
  @override
  Stream<void> get changes => _changes.stream;

  Future<Directory> _root() async => _rootDir ?? Directory('${(await getApplicationSupportDirectory()).path}/safebox');

  Future<Directory> _folder() async {
    final id = userId;
    if (id == null) throw StateError('signed out');
    final d = Directory('${(await _root()).path}/u-${id.replaceAll(RegExp('[^A-Za-z0-9-]'), '_')}');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// Changes happen one after the other.
  Future<T> _inTurn<T>(Future<T> Function() f) {
    final run = _last.then((_) => f());
    _last = run.then((_) {}, onError: (_) {});
    return run;
  }

  // ── Files ──

  List<int> _aad(String id, String part) => utf8.encode('$userId/$id/$part');

  Future<void> _writeSealed(Directory d, String id, String part, String kind, Uint8List plain) async {
    final k = await _keys.active();
    final sealed = await _off(plain, k.key, _aad(id, part), _seal);
    final out = BytesBuilder(copy: false)
      ..add(_magic)
      ..add(_unhex(k.fp))
      ..addByte(max(0, _kindCodes.indexOf(kind)))
      ..add(sealed);
    await _replace(File('${d.path}/$id.$part'), out.takeBytes());
  }

  /// Either the old file or the complete new one: never half of it.
  Future<void> _replace(File f, List<int> bytes) async {
    final tmp = File('${f.path}.tmp');
    try {
      await tmp.writeAsBytes(bytes, flush: true);
      await tmp.rename(f.path);
    } catch (_) {
      await _remove(tmp);
      rethrow;
    }
  }

  Future<Uint8List> _readSealed(Directory d, String id, String part) async {
    final raw = await File('${d.path}/$id.$part').readAsBytes();
    if (raw.length < 13 || !listEquals(raw.sublist(0, 4), _magic)) throw const SafeboxLocked();
    final key = await _keys.find(_hex(raw.sublist(4, 12)));
    if (key == null) throw const SafeboxLocked();
    try {
      return await _off(raw.sublist(13), key, _aad(id, part), _open);
    } on Exception {
      throw const SafeboxLocked(); // damaged
    }
  }

  Future<void> _remove(File f) async {
    try {
      if (await f.exists()) await f.delete();
    } on FileSystemException catch (e) {
      debugPrint('MindPulse: a Safe Box file could not be removed (${e.osError?.errorCode})');
    }
  }

  static Uint8List _details(SafeboxEntry e, {bool legacy = false}) => utf8.encode(jsonEncode({
        'id': e.id, 'kind': e.kind, 'title': e.title, 'createdAt': e.createdAt.toIso8601String(), 'caption': e.caption, 'text': e.text,
        'mime': e.mime, 'durationSec': e.durationSec, 'hasContent': e.hasContent, if (legacy) 'legacy': true,
      }));

  static SafeboxEntry _entry(Map<String, dynamic> m, {Uint8List? bytes}) => SafeboxEntry(
        id: m['id'] as String, kind: m['kind'] as String, title: m['title'] as String, createdAt: DateTime.parse(m['createdAt'] as String),
        caption: m['caption'] as String?, text: m['text'] as String?, mime: m['mime'] as String?, durationSec: m['durationSec'] as int?,
        bytes: bytes, hasContent: m['hasContent'] as bool? ?? bytes != null, locked: m['legacy'] == true,
      );

  Future<SafeboxEntry> _readEntry(Directory d, String id) async =>
      _entry(jsonDecode(utf8.decode(await _readSealed(d, id, 'mpi'))) as Map<String, dynamic>);

  Future<void> _markWaiting(Directory d, String id) => _replace(File('${d.path}/$id.wait'), utf8.encode(SafeboxEntry.newId()));

  Future<List<String>> _ids(Directory d, String part) async => [
        if (await d.exists())
          await for (final f in d.list())
            if (f is File && f.path.endsWith('.$part')) f.uri.pathSegments.last.replaceFirst('.$part', ''),
      ];

  /// Left by a save that was cut off (the app was closed, the battery died) before it was confirmed to anybody.
  Future<void> _sweep(Directory d) async {
    if (_swept) return;
    _swept = true;
    final whole = {...await _ids(d, 'mpi'), ...await _ids(d, 'mpbox')};
    await for (final f in d.list()) {
      if (f is! File) continue;
      final name = f.uri.pathSegments.last;
      final unfinished = const ['.mpc', '.mpt', '.wait'].any(name.endsWith) && !whole.contains(name.split('.').first);
      if (name.endsWith('.tmp') || unfinished) await _remove(f);
    }
  }

  // ── Items ──

  @override
  Future<List<SafeboxEntry>> list() {
    if (userId == null) return Future.value(const []);
    return _inTurn(() async {
      final d = await _folder();
      await _sweep(d);
      if (!_triedOlder) {
        _triedOlder = true;
        await _openOlder(d);
      }
      await _keys.active(); // secure storage not answering is an error to show, not an empty Safe Box
      final out = <SafeboxEntry>[];
      for (final id in await _ids(d, 'mpi')) {
        try {
          out.add(await _readEntry(d, id));
        } catch (e) {
          debugPrint('MindPulse: a Safe Box item could not be opened (${e.runtimeType})');
          out.add(await _lockedEntry(File('${d.path}/$id.mpi'), id));
        }
      }
      out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return out;
    });
  }

  Future<SafeboxEntry> _lockedEntry(File f, String id) async {
    var kind = 'note';
    var at = DateTime.fromMillisecondsSinceEpoch(0);
    try {
      at = await f.lastModified();
      final raw = await f.readAsBytes();
      if (raw.length > 12 && listEquals(raw.sublist(0, 4), _magic) && raw[12] < _kindCodes.length) kind = _kindCodes[raw[12]];
    } on FileSystemException catch (e) {
      debugPrint('MindPulse: a Safe Box file could not be read (${e.osError?.errorCode})');
    }
    return SafeboxEntry(id: id, kind: kind, title: '', createdAt: at, locked: true);
  }

  @override
  Future<void> put(SafeboxEntry e, {Uint8List? thumbnail}) => _inTurn(() async {
        final d = await _folder();
        await _sweep(d);
        await _write(d, e, thumbnail: thumbnail, waiting: true);
        _changes.add(null);
      });

  Future<void> _write(Directory d, SafeboxEntry e, {Uint8List? thumbnail, required bool waiting}) async {
    try {
      if (e.bytes != null) await _writeSealed(d, e.id, 'mpc', e.kind, e.bytes!);
      if (thumbnail != null) await _writeSealed(d, e.id, 'mpt', e.kind, thumbnail);
      if (waiting) await _markWaiting(d, e.id);
      await _writeSealed(d, e.id, 'mpi', e.kind, _details(e));
      // Read it back before anybody is told it is saved.
      final back = await _readEntry(d, e.id);
      if (!listEquals(_details(back), _details(e)) || (e.bytes != null && !listEquals(await _readSealed(d, e.id, 'mpc'), e.bytes))) {
        throw StateError('the saved item did not read back the same');
      }
    } catch (_) {
      for (final part in const ['mpi', 'mpc', 'mpt', 'wait']) {
        await _remove(File('${d.path}/${e.id}.$part'));
      }
      rethrow;
    }
  }

  @override
  Future<void> update(SafeboxEntry e) => _inTurn(() async {
        final d = await _folder();
        final old = await _readEntry(d, e.id);
        if (old.locked) throw const SafeboxLocked();
        await _markWaiting(d, e.id);
        await _writeSealed(d, e.id, 'mpi', e.kind, _details(e));
        await _readEntry(d, e.id);
        _changes.add(null);
      });

  @override
  Future<void> delete(String id) => _inTurn(() async {
        final d = await _folder();
        await _replace(File('${d.path}/$id.gone'), const []);
        // The file with the details goes first: without it nothing is listed, and _sweep removes the rest.
        for (final part in const ['mpi', 'mpbox', 'mpc', 'mpt', 'wait']) {
          final f = File('${d.path}/$id.$part');
          if (await f.exists()) await f.delete();
        }
        _changes.add(null);
      });

  @override
  Future<Uint8List> content(String id) async => _readSealed(await _folder(), id, 'mpc').onError<FileSystemException>((_, __) => throw const SafeboxLocked());

  @override
  Future<Uint8List?> thumbnail(String id) async {
    final d = await _folder();
    if (!await File('${d.path}/$id.mpt').exists()) return null;
    return _readSealed(d, id, 'mpt');
  }

  @override
  Future<void> clear() => _inTurn(() async {
        final d = await _folder();
        if (await d.exists()) await d.delete(recursive: true);
        await _keys.forget();
        _changes.add(null);
      });

  // ── What the server still has to hear about ──

  @override
  Future<List<SafeboxWaiting>> waiting() async {
    if (userId == null) return const [];
    final d = await _folder();
    final out = <SafeboxWaiting>[];
    for (final id in await _ids(d, 'wait')) {
      try {
        final rev = await File('${d.path}/$id.wait').readAsString();
        final e = await _readEntry(d, id);
        if (!e.locked) out.add((id: id, kind: e.kind, title: e.title, rev: rev));
      } catch (e) {
        debugPrint('MindPulse: a Safe Box title can\'t be sent yet (${e.runtimeType})');
      }
    }
    return out;
  }

  @override
  Future<void> sent(String id, String rev) => _inTurn(() async {
        final f = File('${(await _folder()).path}/$id.wait');
        if (await f.exists() && await f.readAsString() == rev) await _remove(f);
      });

  @override
  Future<List<String>> deletedIds() async => userId == null ? const [] : _ids(await _folder(), 'gone');

  @override
  Future<void> deletionSent(String id) async => _remove(File('${(await _folder()).path}/$id.gone'));

  // ── Changes that came from the server ──

  @override
  Future<void> putSynced(SafeboxEntry e, {Uint8List? thumbnail}) => _inTurn(() async {
        final d = await _folder();
        await _write(d, e, thumbnail: thumbnail, waiting: false);
        _changes.add(null);
      });

  @override
  Future<void> updateSynced(SafeboxEntry e) => _inTurn(() async {
        final d = await _folder();
        if (await File('${d.path}/${e.id}.wait').exists()) return;
        await _writeSealed(d, e.id, 'mpi', e.kind, _details(e));
        await _readEntry(d, e.id);
        _changes.add(null);
      });

  @override
  Future<void> removeSynced(String id) => _inTurn(() async {
        final d = await _folder();
        // The file with the details goes first: without it nothing is listed.
        for (final part in const ['mpi', 'mpbox', 'mpc', 'mpt', 'wait', 'gone']) {
          await _remove(File('${d.path}/$id.$part'));
        }
        _changes.add(null);
      });

  // ── Items saved by versions up to build 44 ──

  @override
  Future<int> unclaimed() async => userId == null ? 0 : (await _ids(await _root(), 'mpbox')).length;

  @override
  Future<void> claim(List<SafeboxKnown> known) => _inTurn(() async {
        final root = await _root(), d = await _folder();
        final here = (await _ids(root, 'mpbox')).toSet();
        final mine = known.where((k) => here.contains(k.id)).toList();
        for (final k in mine) {
          // The title and kind the server has are kept with it, so an item that can't be opened still has a name.
          await _writeSealed(d, k.id, 'mpi', k.kind, _details(SafeboxEntry(id: k.id, kind: k.kind, title: k.title, createdAt: k.createdAt), legacy: true));
          await File('${root.path}/${k.id}.mpbox').rename('${d.path}/${k.id}.mpbox');
        }
        if (mine.isEmpty) return;
        await _openOlder(d);
        _changes.add(null);
      });

  @override
  Future<void> claimRest() => _inTurn(() async {
        final root = await _root(), d = await _folder();
        for (final id in await _ids(root, 'mpbox')) {
          final f = File('${root.path}/$id.mpbox');
          final at = await f.lastModified();
          await _writeSealed(d, id, 'mpi', 'note', _details(SafeboxEntry(id: id, kind: 'note', title: '', createdAt: at), legacy: true));
          await _markWaiting(d, id);
          await f.rename('${d.path}/$id.mpbox');
        }
        await _openOlder(d);
        _changes.add(null);
      });

  /// Brings this account's older files into the new form. The old file is removed only after the new one has been
  /// read back; one whose key is gone stays as it is and is tried again the next time the app starts.
  Future<void> _openOlder(Directory d) async {
    final ids = await _ids(d, 'mpbox');
    if (ids.isEmpty) return;
    final keys = await _keys.legacy();
    for (final id in ids) {
      final f = File('${d.path}/$id.mpbox');
      final raw = await f.readAsBytes();
      for (final key in keys) {
        final Uint8List plain;
        try {
          plain = await _off(raw, key, const [], _open);
        } catch (_) {
          continue; // sealed with another key
        }
        final len = ByteData.sublistView(plain, 0, 4).getUint32(0);
        final m = jsonDecode(utf8.decode(plain.sublist(4, 4 + len))) as Map<String, dynamic>;
        final data = plain.sublist(4 + len);
        final placeholder = File('${d.path}/$id.mpi');
        final before = await placeholder.exists() ? await placeholder.readAsBytes() : null;
        final wasWaiting = await File('${d.path}/$id.wait').exists();
        try {
          await _write(d, _entry(m, bytes: data.isEmpty ? null : data), waiting: wasWaiting);
          await f.delete();
        } catch (e) {
          debugPrint('MindPulse: an older Safe Box item could not be moved yet (${e.runtimeType})');
          if (before != null) await _replace(placeholder, before);
          if (wasWaiting) await _markWaiting(d, id);
        }
        break;
      }
    }
  }
}

/// Browser preview and tests: same behaviour, kept in memory only.
class MemorySafeboxStore implements SafeboxStore {
  final Map<String, SafeboxEntry> _items = {};
  final _wait = <String, String>{};
  final _gone = <String>{};
  final _changes = StreamController<void>.broadcast();

  @override
  bool get persistent => false;
  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<List<SafeboxEntry>> list() async => _items.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<void> put(SafeboxEntry e, {Uint8List? thumbnail}) async {
    _items[e.id] = e;
    _wait[e.id] = SafeboxEntry.newId();
    _changes.add(null);
  }

  @override
  Future<void> update(SafeboxEntry e) => put(e);

  @override
  Future<void> delete(String id) async {
    _items.remove(id);
    _wait.remove(id);
    _gone.add(id);
    _changes.add(null);
  }

  @override
  Future<Uint8List> content(String id) async => _items[id]?.bytes ?? (throw const SafeboxLocked());
  @override
  Future<Uint8List?> thumbnail(String id) async => null;

  @override
  Future<void> clear() async {
    _items.clear();
    _wait.clear();
    _gone.clear();
    _changes.add(null);
  }

  @override
  Future<List<SafeboxWaiting>> waiting() async => [for (final w in _wait.entries) (id: w.key, kind: _items[w.key]!.kind, title: _items[w.key]!.title, rev: w.value)];
  @override
  Future<void> sent(String id, String rev) async {
    if (_wait[id] == rev) _wait.remove(id);
  }

  @override
  Future<List<String>> deletedIds() async => _gone.toList();
  @override
  Future<void> deletionSent(String id) async => _gone.remove(id);

  @override
  Future<void> putSynced(SafeboxEntry e, {Uint8List? thumbnail}) async {
    _items[e.id] = e;
    _changes.add(null);
  }

  @override
  Future<void> updateSynced(SafeboxEntry e) async {
    if (_wait.containsKey(e.id)) return;
    _items[e.id] = e;
    _changes.add(null);
  }

  @override
  Future<void> removeSynced(String id) async {
    _items.remove(id);
    _wait.remove(id);
    _changes.add(null);
  }
  @override
  Future<int> unclaimed() async => 0;
  @override
  Future<void> claim(List<SafeboxKnown> known) async {}
  @override
  Future<void> claimRest() async {}
}

/// The signed-in account's Safe Box. Signing out closes it (nothing is deleted); another account gets its own.
final safeboxStoreProvider = Provider<SafeboxStore>((ref) {
  final userId = ref.watch(sessionProvider.select((s) => s.valueOrNull?.id));
  return kIsWeb ? MemorySafeboxStore() : EncryptedFileStore(userId: userId);
});
