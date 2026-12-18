import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mindpulse/core/secure_storage.dart';
import 'package:mindpulse/core/session.dart';
import 'package:mindpulse/features/safebox/safebox_store.dart';
import 'package:mindpulse/features/safebox/safebox_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'phase4_test.dart' show FakeApi;
import 'support/fake_secure_storage.dart';

const ayesha = '11111111-1111-4111-8111-111111111111', nadia = '22222222-2222-4222-8222-222222222222';

class _Tokens implements TokenStore {
  @override
  Future<String?> read() async => null;
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> clear() async {}
}

/// One phone: its secure storage and files stay, while the app on it is started again and again.
class Phone {
  Phone(this.dir);
  final Directory dir;
  final secure = FakeAndroidSecureStorage();

  /// Starts the app: the saved sign-in is always read first. Returns this account's Safe Box.
  Future<EncryptedFileStore> start([String user = ayesha]) async {
    final main = secure.like(secureStorage);
    final legacy = LegacySafeboxKeys(plain: secure.like(const FlutterSecureStorage()), main: main);
    await SecureTokenStore(storage: main, legacyKeys: legacy).read();
    return EncryptedFileStore(userId: user, keys: SafeboxKeys(user, storage: main, legacy: legacy), dir: dir);
  }

  List<String> files() => [for (final f in dir.listSync(recursive: true)) if (f is File) f.uri.pathSegments.last]..sort();

  /// What build 44 did: the token with one set of options, the Safe Box key with another.
  Future<void> build44({required SafeboxEntry save}) async {
    await secure.like(secureStorage).read(key: 'mp.refreshToken');
    final keys = secure.like(const FlutterSecureStorage());
    var b64 = await keys.read(key: 'mp.safebox.key');
    if (b64 == null) {
      b64 = base64Encode(List.generate(32, (_) => Random.secure().nextInt(256)));
      await keys.write(key: 'mp.safebox.key', value: b64);
    }
    final meta = utf8.encode(jsonEncode({
      'id': save.id, 'kind': save.kind, 'title': save.title, 'createdAt': save.createdAt.toIso8601String(),
      'caption': save.caption, 'text': save.text, 'mime': save.mime, 'durationSec': save.durationSec,
    }));
    final packed = BytesBuilder()
      ..add((ByteData(4)..setUint32(0, meta.length)).buffer.asUint8List())
      ..add(meta)
      ..add(save.bytes ?? Uint8List(0));
    final box = await AesGcm.with256bits().encrypt(packed.takeBytes(), secretKey: SecretKey(base64Decode(b64)));
    await File('${dir.path}/${save.id}.mpbox').writeAsBytes(box.concatenation());
  }
}

SafeboxEntry note(String id, {String text = 'You did it.', int day = 1, String title = 'Good day'}) =>
    SafeboxEntry(id: id, kind: 'note', title: '$title $id', createdAt: DateTime(2026, 12, day), text: text);

void main() {
  late Phone phone;
  final photo = Uint8List.fromList(List.generate(200000, (i) => i * 7 % 256));
  final voice = Uint8List.fromList(List.generate(90000, (i) => i * 3 % 256));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    phone = Phone(await Directory.systemTemp.createTemp('mp-safebox-'));
  });
  tearDown(() => phone.dir.delete(recursive: true));

  test('all four kinds still open after the app is closed and opened again', () async {
    var box = await phone.start();
    await box.put(SafeboxEntry(id: 'p1', kind: 'photo', title: 'Beach', createdAt: DateTime(2026, 12, 4), bytes: photo, mime: 'image/jpeg'), thumbnail: Uint8List.fromList([1, 2, 3]));
    await box.put(SafeboxEntry(id: 'v1', kind: 'voice', title: 'Mum', createdAt: DateTime(2026, 12, 3), bytes: voice, mime: 'audio/mp4', durationSec: 12, caption: 'Call me'));
    await box.put(SafeboxEntry(id: 'l1', kind: 'playlist', title: 'Calm', createdAt: DateTime(2026, 12, 2), text: 'https://example.com/list'));
    await box.put(note('n1'));

    for (var launch = 0; launch < 3; launch++) {
      box = await phone.start();
      final items = await box.list();
      expect(items.map((e) => e.id), ['p1', 'v1', 'l1', 'n1'], reason: 'newest first, launch $launch');
      expect(items.any((e) => e.locked), isFalse);
      expect(await box.content('p1'), photo);
      expect(await box.thumbnail('p1'), [1, 2, 3]);
      expect(await box.content('v1'), voice);
      expect(items[1].durationSec, 12);
      expect(items[1].caption, 'Call me');
      expect(items[2].text, 'https://example.com/list');
      expect(items[3].text, 'You did it.');
    }
  });

  test('nothing readable is on the phone outside the keystore', () async {
    final box = await phone.start();
    await box.put(note('n1', text: 'exam season'));
    for (final f in phone.dir.listSync(recursive: true).whereType<File>()) {
      final raw = latin1.decode(f.readAsBytesSync());
      expect(raw, isNot(contains('exam season')));
      expect(raw, isNot(contains('Good day')));
    }
  });

  test('the key is made once, even when asked for at the same moment', () async {
    final box = await phone.start();
    await Future.wait([box.list(), box.put(note('a')), box.put(note('b')), box.list()]);
    await (await phone.start()).put(note('c'));
    expect(phone.secure.encrypted.keys.where((k) => k.startsWith('mp.safebox.k.')), hasLength(1));
    expect((await (await phone.start()).list()).where((e) => !e.locked), hasLength(3));
  });

  test('secure storage not answering is an error, never a new key', () async {
    await (await phone.start()).put(note('a'));
    final before = {...phone.secure.encrypted};
    final box = await phone.start();
    phone.secure.failing.add('read');
    await expectLater(box.list(), throwsA(anything));
    await expectLater(box.put(note('b')), throwsA(anything));
    phone.secure.failing.clear();
    expect(phone.secure.encrypted, before);
    expect((await box.list()).map((e) => e.id), ['a'], reason: 'the next try works');
    expect(phone.files().where((f) => f.startsWith('b')), isEmpty);
  });

  test('an unreadable sign-in never takes the Safe Box keys with it', () async {
    await (await phone.start()).put(note('a'));
    phone.secure.failing.add('read');
    await phone.start();
    phone.secure.failing.clear();
    expect(phone.secure.calls, isNot(contains('deleteAll')));
    expect((await (await phone.start()).list()).single.locked, isFalse);
  });

  test('a save that fails leaves nothing behind', () async {
    final box = await phone.start();
    await box.list();
    // The details can't be written: their place is taken by a folder.
    final folder = Directory('${phone.dir.path}/u-$ayesha/x.mpi/in-the-way')..createSync(recursive: true);
    await expectLater(box.put(SafeboxEntry(id: 'x', kind: 'photo', title: 'T', createdAt: DateTime(2026), bytes: photo)), throwsA(isA<FileSystemException>()));
    folder.parent.deleteSync(recursive: true);
    expect(phone.files(), isEmpty);
    expect(await box.list(), isEmpty);
  });

  test('a save cut off half-way is tidied away at the next start', () async {
    await (await phone.start()).put(note('a'));
    final dir = '${phone.dir.path}/u-$ayesha';
    for (final f in ['half.mpc', 'half.wait', 'a.mpi.tmp']) {
      File('$dir/$f').writeAsBytesSync([1]);
    }
    expect((await (await phone.start()).list()).map((e) => e.id), ['a']);
    expect(phone.files(), ['a.mpi', 'a.wait']);
  });

  test('one damaged item keeps its file and does not hide the others', () async {
    final box = await phone.start();
    await box.put(note('a'));
    await box.put(SafeboxEntry(id: 'p', kind: 'photo', title: 'Beach', createdAt: DateTime(2026, 12, 2), bytes: photo));
    final f = File('${phone.dir.path}/u-$ayesha/p.mpi');
    final raw = f.readAsBytesSync()..[40] ^= 1;
    f.writeAsBytesSync(raw);

    final again = await phone.start();
    final items = await again.list();
    expect(items.singleWhere((e) => e.id == 'a').text, 'You did it.');
    expect(items.singleWhere((e) => e.id == 'p').locked, isTrue);
    expect(items.singleWhere((e) => e.id == 'p').kind, 'photo', reason: 'it stays on its own tab');
    expect(f.existsSync(), isTrue);
  });

  test('two accounts on one phone never see each other\'s items; signing in again brings them back', () async {
    await (await phone.start(ayesha)).put(note('a'));
    final second = await phone.start(nadia);
    expect(await second.list(), isEmpty);
    await expectLater(second.content('a'), throwsA(isA<SafeboxLocked>()));
    await second.put(note('n'));
    expect((await (await phone.start(ayesha)).list()).map((e) => e.id), ['a']);

    await (await phone.start(nadia)).clear(); // "Delete my data"
    expect((await (await phone.start(ayesha)).list()).single.locked, isFalse);
  });

  test('editing keeps the photo; deleting removes every file', () async {
    final box = await phone.start();
    final e = SafeboxEntry(id: 'p', kind: 'photo', title: 'Beach', createdAt: DateTime(2026, 12, 2), bytes: photo);
    await box.put(e, thumbnail: Uint8List.fromList([1]));
    await box.update((await box.list()).single.copyWith(title: 'Beach, 2024'));
    final again = await phone.start();
    expect((await again.list()).single.title, 'Beach, 2024');
    expect(await again.content('p'), photo);

    await again.delete('p');
    expect(await again.list(), isEmpty);
    expect(phone.files(), ['p.gone'], reason: 'only the empty note that the server must still hear');
    expect(File('${phone.dir.path}/u-$ayesha/p.gone').lengthSync(), 0);
  });

  group('items saved by build 44', () {
    test('build 44 lost its key at every start (the reported bug)', () async {
      await phone.build44(save: note('a'));
      final first = phone.secure.plain['mp.safebox.key'];
      await phone.build44(save: note('b'));
      expect(phone.secure.plain['mp.safebox.key'], isNot(first));
    });

    test('the keys that still exist are saved; the rest are kept and named, not hidden', () async {
      await phone.build44(save: note('old')); // its key is already gone by the third start
      await phone.build44(save: note('mid', day: 2));
      await phone.build44(save: SafeboxEntry(id: 'new', kind: 'photo', title: 'Beach', createdAt: DateTime(2026, 12, 3), bytes: photo, mime: 'image/jpeg'));

      var box = await phone.start();
      expect(await box.list(), isEmpty, reason: 'not shown before it is clear whose they are');
      expect(await box.unclaimed(), 3);
      await box.claim([
        (id: 'old', kind: 'note', title: 'Good day old', createdAt: DateTime(2026, 12, 1)),
        (id: 'mid', kind: 'note', title: 'Good day mid', createdAt: DateTime(2026, 12, 2)),
        (id: 'new', kind: 'photo', title: 'Beach', createdAt: DateTime(2026, 12, 3)),
        (id: 'on-another-phone', kind: 'note', title: 'Elsewhere', createdAt: DateTime(2026, 12, 3)),
      ]);
      for (var launch = 0; launch < 2; launch++) {
        final items = await box.list();
        expect(items.map((e) => (e.id, e.title, e.locked)), [('new', 'Beach', false), ('mid', 'Good day mid', false), ('old', 'Good day old', true)]);
        expect(items[1].text, 'You did it.');
        expect(await box.content('new'), photo);
        box = await phone.start();
      }
      expect(phone.files(), contains('old.mpbox'), reason: 'the item that can\'t be opened is still there');
      expect(await box.waiting(), isEmpty, reason: 'the server already knows them');
    });

    test('items the server doesn\'t know are only added when the person says they are theirs', () async {
      await phone.build44(save: note('offline'));
      final box = await phone.start();
      await box.claim(const []);
      expect(await box.list(), isEmpty);
      expect(await box.unclaimed(), 1);
      await box.claimRest();
      expect((await box.list()).single.text, 'You did it.');
      expect((await box.waiting()).single.title, 'Good day offline');
    });
  });

  group('titles for the server', () {
    late FakeApi fake;
    late Map<String, Map<String, dynamic>> server;
    var online = true;

    setUp(() {
      online = true;
      server = {};
      fake = FakeApi();
      fake.routes['GET /safebox/meta'] = (_) => online ? server.values.toList() : throw http.ClientException('offline');
      fake.routes['POST /safebox/meta'] = (r) {
        if (!online) throw http.ClientException('offline');
        final b = jsonDecode(r.body) as Map<String, dynamic>;
        // The same rule as the API: one row per item.
        return server[b['localItemId'] as String] = {...b, 'id': 'row-${b['localItemId']}', 'createdAt': '2026-12-17T10:00:00.000Z'};
      };
      for (final id in ['a', 'b']) {
        fake.routes['DELETE /safebox/meta/row-$id'] = (_) {
          if (!online) throw http.ClientException('offline');
          server.remove(id);
          return http.Response('', 204);
        };
      }
    });
    SafeboxSync sync(SafeboxStore s) => SafeboxSync(Api(basePath: 'http://test/api/v1', store: _Tokens(), inner: fake.client), s);

    test('a failed send keeps the item; sending again makes no double; the content is never sent', () async {
      final box = await phone.start();
      online = false;
      await box.put(note('a', text: 'exam season'));
      await sync(box).run();
      expect((await box.list()).single.text, 'exam season');
      expect(await box.waiting(), hasLength(1));

      online = true;
      final later = await phone.start();
      await sync(later).run();
      await sync(later).run();
      expect(server.keys, ['a']);
      expect(await later.waiting(), isEmpty);
      expect(fake.requests.where((r) => r.method == 'POST'), hasLength(2), reason: 'one failed, one worked');
      expect(fake.requests.map((r) => r.body).join(), isNot(contains('exam season')));
    });

    test('an edit and a delete made offline reach the server later', () async {
      final box = await phone.start();
      await box.put(note('a'));
      await box.put(note('b'));
      await sync(box).run();
      expect(server, hasLength(2));
      online = false;
      await box.update((await box.list()).firstWhere((e) => e.id == 'a').copyWith(title: 'New title'));
      await box.delete('b');
      await sync(box).run();
      online = true;
      await sync(await phone.start()).run();
      expect(server.values.map((m) => m['title']), ['New title']);
      expect(await box.deletedIds(), isEmpty);
    });

    test('an edit made while the old title is being sent is sent too', () async {
      final box = await phone.start();
      await box.put(note('a'));
      final old = (await box.waiting()).single;
      await box.update((await box.list()).single.copyWith(title: 'Newer'));
      await box.sent(old.id, old.rev);
      expect((await box.waiting()).single.title, 'Newer');
    });

    test('older items are matched to their account by the server\'s list', () async {
      await phone.build44(save: note('a'));
      server['a'] = {'localItemId': 'a', 'kind': 'note', 'title': 'Good day a', 'id': 'row-a', 'createdAt': '2026-12-01T10:00:00.000Z'};
      final box = await phone.start();
      await sync(box).run();
      expect((await box.list()).single.text, 'You did it.');
    });
  });
}
