import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' show Response;
import 'package:mindpulse_api/api.dart';
import 'package:mindpulse_games/mindpulse_games.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// MoodCanvas's My Gallery on the phone: each picture is two files in the app's private folder (its meta with a
/// thumbnail, and the whole picture). Only while "Keep my artwork in sync" is on does a private copy go to the
/// server (PUT /games/mood-canvas/artworks/{id}), and pictures saved on another device come down. Nothing ever
/// looks at the pictures.
class PhoneArtworkStore implements ArtworkStore {
  PhoneArtworkStore(this._client, {required this.syncOn, this.userId, Future<Directory> Function()? folder}) : _folderFn = folder;

  final ApiClient _client;

  /// Whose gallery this is (each account on the phone has its own folder).
  final String? userId;

  /// Whether the person has sync on right now (it can change inside the game).
  final bool Function() syncOn;
  final Future<Directory> Function()? _folderFn;
  bool _pulled = false, _adopted = false;

  Future<Directory> _folder() async {
    final base = _folderFn != null ? await _folderFn() : await getApplicationSupportDirectory();
    final all = Directory('${base.path}${Platform.pathSeparator}moodcanvas');
    if (userId == null) return all.create(recursive: true);
    final mine = Directory('${all.path}${Platform.pathSeparator}u-$userId');
    if (!_adopted) {
      _adopted = true;
      await mine.create(recursive: true);
      // An earlier version kept one gallery for the whole phone: it goes to the first account that opens it. The
      // picture moves before its meta, so a picture never shows before it can be opened.
      final old = [await for (final f in all.list()) if (f is File && f.path.endsWith('.json')) f]..sort((a, b) => (a.path.endsWith('.meta.json') ? 1 : 0) - (b.path.endsWith('.meta.json') ? 1 : 0));
      for (final f in old) {
        await f.rename('${mine.path}${Platform.pathSeparator}${f.uri.pathSegments.last}');
      }
    }
    return mine;
  }

  static final _safeId = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

  Future<File> _file(String id, {bool meta = false}) async {
    if (!_safeId.hasMatch(id)) throw ArgumentError('bad id');
    final dir = await _folder();
    return File('${dir.path}${Platform.pathSeparator}$id${meta ? '.meta' : ''}.json');
  }

  Future<List<ArtworkMeta>> _listLocal() async {
    final dir = await _folder();
    final out = <ArtworkMeta>[];
    await for (final f in dir.list()) {
      if (f is! File || !f.path.endsWith('.meta.json')) continue;
      try {
        out.add(ArtworkMeta.fromJson(jsonDecode(await f.readAsString()) as Map<String, dynamic>));
      } catch (_) {
        // A half-written file (the phone switched off mid-save): skip it.
      }
    }
    out.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return out;
  }

  Future<void> _writeLocal(Artwork a) async {
    // The whole picture first, then the meta: a picture never appears in the list before it can be opened.
    await (await _file(a.meta.id)).writeAsString(jsonEncode(a.toJson()), flush: true);
    await (await _file(a.meta.id, meta: true)).writeAsString(jsonEncode(a.meta.toJson()), flush: true);
  }

  @override
  Future<List<ArtworkMeta>> list() async {
    if (syncOn() && !_pulled) {
      _pulled = true;
      await pull().timeout(const Duration(seconds: 6), onTimeout: () {});
    }
    return _listLocal();
  }

  @override
  Future<Artwork?> load(String id) async {
    final f = await _file(id);
    if (!await f.exists()) return null;
    return Artwork.fromJson(jsonDecode(await f.readAsString()) as Map<String, dynamic>);
  }

  @override
  Future<void> save(Artwork artwork) async {
    final synced = syncOn() && await _upload(artwork);
    await _writeLocal(Artwork(meta: artwork.meta.copyWith(synced: synced), png: artwork.png, state: artwork.state));
  }

  @override
  Future<void> delete(String id) async {
    for (final meta in [true, false]) {
      final f = await _file(id, meta: meta);
      if (await f.exists()) await f.delete();
    }
    if (syncOn()) await _call('DELETE', '/games/mood-canvas/artworks/$id');
  }

  // ---- sync ----

  Future<Response?> _call(String method, String path, [Object? body]) async {
    try {
      return await _client.invokeAPI(path, method, const [], body, {}, {}, body == null ? null : 'application/json');
    } catch (_) {
      return null; // offline: it stays on the phone
    }
  }

  Future<bool> _upload(Artwork a) async {
    final m = a.meta;
    final res = await _call('PUT', '/games/mood-canvas/artworks/${m.id}', {
      'mode': m.mode,
      'title': m.title,
      if (m.mode == 'coloring' && m.designId != null) 'designId': m.designId,
      if (m.mode == 'coloring' && m.category != null) 'category': m.category,
      if (m.mode == 'coloring' && m.difficulty != null) 'difficulty': m.difficulty,
      'completed': m.completed,
      'progress': m.progress,
      'createdAt': m.createdAt.toUtc().toIso8601String(),
      'updatedAt': m.updatedAt.toUtc().toIso8601String(),
      'png': base64Encode(a.png),
      if (m.thumb != null) 'thumb': base64Encode(m.thumb!),
      'state': a.state,
    });
    return res != null && res.statusCode < 300;
  }

  /// Brings down pictures saved (or changed) on another device, and sends up the ones only this phone has.
  @visibleForTesting
  Future<void> pull() async {
    final res = await _call('GET', '/games/mood-canvas/artworks');
    if (res == null || res.statusCode != 200) return;
    final remote = [for (final m in jsonDecode(res.body) as List) ArtworkMeta.fromJson(Map<String, dynamic>.from(m as Map))];
    final local = {for (final m in await _listLocal()) m.id: m};
    for (final r in remote) {
      final l = local[r.id];
      if (l != null && !l.updatedAt.isBefore(r.updatedAt)) continue;
      final one = await _call('GET', '/games/mood-canvas/artworks/${r.id}');
      if (one == null || one.statusCode != 200) continue;
      final j = jsonDecode(one.body) as Map<String, dynamic>;
      await _writeLocal(Artwork(meta: ArtworkMeta.fromJson(j).copyWith(synced: true), png: base64Decode(j['png'] as String), state: Map<String, dynamic>.from(j['state'] as Map)));
    }
    final remoteAt = {for (final r in remote) r.id: r.updatedAt};
    for (final l in local.values) {
      final at = remoteAt[l.id];
      if (at != null && !at.isBefore(l.updatedAt)) continue;
      final a = await load(l.id);
      if (a != null) await save(a);
    }
  }
}

/// Saves or shares a picture with the phone's share sheet (Save to Photos, Files, a chat…).
Future<bool> sharePng(Uint8List png, String name) async {
  try {
    await SharePlus.instance.share(ShareParams(files: [XFile.fromData(png, mimeType: 'image/png', name: '$name.png')], fileNameOverrides: ['$name.png']));
    return true;
  } catch (_) {
    return false;
  }
}

/// Android: set a picture as the home-screen wallpaper (MainActivity, "mindpulse/wallpaper"). Other phones: null.
Future<bool> Function(Uint8List png)? wallpaperSetter() {
  if (kIsWeb || !Platform.isAndroid) return null;
  const channel = MethodChannel('mindpulse/wallpaper');
  return (png) async {
    try {
      return await channel.invokeMethod<bool>('setWallpaper', {'png': png}) ?? false;
    } catch (_) {
      return false;
    }
  };
}
