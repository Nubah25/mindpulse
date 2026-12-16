import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show Response;
import 'package:mindpulse/features/games/artworks.dart';
import 'package:mindpulse_api/api.dart';
import 'package:mindpulse_games/mindpulse_games.dart';

/// Stands in for the API: keeps synced pictures in memory, like the server.
class FakeServer extends ApiClient {
  final pictures = <String, Map<String, dynamic>>{};
  final calls = <String>[];

  @override
  Future<Response> invokeAPI(String path, String method, List<QueryParam> queryParams, Object? body, Map<String, String> headerParams, Map<String, String> formParams, String? contentType, {Future<void>? abortTrigger}) async {
    calls.add('$method $path');
    final id = path.split('/').last;
    switch (method) {
      case 'PUT':
        pictures[id] = {...(body as Map<String, dynamic>), 'id': id};
        return Response('{"id":"$id","applied":true}', 201);
      case 'DELETE':
        pictures.remove(id);
        return Response('', 204);
      default:
        if (path.endsWith('/artworks')) {
          return Response(jsonEncode([for (final p in pictures.values) {...p}..remove('png')..remove('state')]), 200);
        }
        final p = pictures[id];
        return p == null ? Response('{}', 404) : Response(jsonEncode(p), 200);
    }
  }
}

Artwork art(String id, {DateTime? at, String title = 'Happy daisy'}) {
  final t = at ?? DateTime.utc(2026, 12, 10, 10);
  return Artwork(
    meta: ArtworkMeta(id: id, mode: 'coloring', title: title, createdAt: t, updatedAt: t, designId: 'flowers-daisy', category: 'flowers', difficulty: 'simple', progress: 0.5, thumb: Uint8List.fromList([1, 2])),
    png: Uint8List.fromList([137, 80, 78, 71]),
    state: const {'v': 1},
  );
}

void main() {
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('mc'));
  tearDown(() async => dir.delete(recursive: true));

  test('kept on the phone: save, list (newest first), open, delete — nothing sent while sync is off', () async {
    final server = FakeServer();
    final store = PhoneArtworkStore(server, syncOn: () => false, folder: () async => dir);
    await store.save(art('art_a'));
    await store.save(art('art_b', at: DateTime.utc(2026, 12, 11)));
    expect((await store.list()).map((m) => m.id), ['art_b', 'art_a']);
    final a = await store.load('art_a');
    expect(a!.png, [137, 80, 78, 71]);
    expect(a.meta.thumb, [1, 2]);
    expect(a.meta.synced, isFalse);
    await store.delete('art_a');
    expect(await store.load('art_a'), isNull);
    expect((await store.list()).map((m) => m.id), ['art_b']);
    expect(server.calls, isEmpty);
    expect(() => store.load('../escape'), throwsArgumentError);
  });

  test('with sync on: a private copy goes up, and pictures from another device come down', () async {
    final server = FakeServer();
    var sync = true;
    final store = PhoneArtworkStore(server, syncOn: () => sync, folder: () async => dir);
    await store.save(art('art_a'));
    expect(server.pictures['art_a']!['png'], base64Encode([137, 80, 78, 71]));
    expect((await store.load('art_a'))!.meta.synced, isTrue);

    // Saved on the web.
    server.pictures['art_web'] = {
      ...art('art_web').meta.toJson()..remove('synced'),
      'png': base64Encode([137, 80, 78, 71, 1]),
      'state': {'v': 1},
    };
    final ids = (await store.list()).map((m) => m.id).toSet();
    expect(ids, {'art_a', 'art_web'});
    expect((await store.load('art_web'))!.png.length, 5);

    await store.delete('art_a');
    expect(server.pictures.containsKey('art_a'), isFalse);

    sync = false;
    await store.save(art('art_c'));
    expect(server.pictures.containsKey('art_c'), isFalse);
  });
}
