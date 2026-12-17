import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindpulse_api/api.dart';

import '../../core/session.dart';
import '../journal/voice_queue.dart' show backoff;
import 'safebox_store.dart';

/// Tells the server the title and kind of each item — never the item — after it is safely on the phone. What can't be
/// sent now waits on the phone and is tried again; sending the same item twice only updates it, so there are no doubles.
class SafeboxSync {
  SafeboxSync(this._api, this._store);
  final Api _api;
  final SafeboxStore _store;

  Future<void>? _running;
  bool _again = false, _closed = false;
  bool _askedWhose = false;
  int _failed = 0;
  DateTime _nextAt = DateTime.fromMillisecondsSinceEpoch(0);

  void close() => _closed = true;

  /// [force] ignores the growing wait between tries (something new was saved, the app came back to the front).
  Future<void> run({bool force = false}) {
    if (_closed || (!force && DateTime.now().isBefore(_nextAt))) return Future.value();
    if (_running != null) {
      _again = true;
      return _running!;
    }
    return _running = _loop().whenComplete(() => _running = null);
  }

  Future<void> _loop() async {
    do {
      _again = false;
      try {
        await _once();
        _failed = 0;
        _nextAt = DateTime.fromMillisecondsSinceEpoch(0);
      } catch (e) {
        _failed++;
        _nextAt = DateTime.now().add(backoff(_failed));
        debugPrint('MindPulse: Safe Box titles are waiting for the server (${e is ApiException && e.innerException == null ? e.code : 'no connection'})');
        return;
      }
    } while (_again && !_closed);
  }

  static const _limit = Duration(seconds: 20);

  Future<void> _once() async {
    final gone = await _store.deletedIds();
    final whose = !_askedWhose && await _store.unclaimed() > 0;
    if (gone.isNotEmpty || whose) {
      final known = (await _api.safebox.listSafeboxMeta().timeout(_limit)) ?? const <SafeboxItem>[];
      if (_closed) return;
      if (whose) {
        await _store.claim([for (final m in known) (id: m.localItemId, kind: m.kind.toString(), title: m.title, createdAt: m.createdAt.toLocal())]);
        _askedWhose = true;
      }
      for (final id in gone) {
        for (final m in known.where((m) => m.localItemId == id)) {
          try {
            await _api.safebox.deleteSafeboxMeta(m.id).timeout(_limit);
          } on ApiException catch (e) {
            if (e.code != 404) rethrow; // already gone there too
          }
        }
        await _store.deletionSent(id);
      }
    }
    for (final w in await _store.waiting()) {
      if (_closed) return; // signed out meanwhile: never sent under another account
      await _api.safebox.createSafeboxMeta(SafeboxItemInput(localItemId: w.id, kind: SafeboxItemInputKindEnum.fromJson(w.kind)!, title: w.title)).timeout(_limit);
      await _store.sent(w.id, w.rev);
    }
  }
}

final safeboxSyncProvider = Provider<SafeboxSync>((ref) {
  final sync = SafeboxSync(ref.watch(apiProvider), ref.watch(safeboxStoreProvider));
  ref.onDispose(sync.close);
  return sync;
});

/// Runs while the app shell is showing: at once, every 15 seconds (with growing waits after a failure) and whenever
/// the app comes back to the front.
final safeboxSyncLoopProvider = Provider.autoDispose<void>((ref) {
  if (ref.watch(sessionProvider.select((s) => s.valueOrNull?.id)) == null) return;
  final sync = ref.watch(safeboxSyncProvider);
  unawaited(sync.run());
  final timer = Timer.periodic(const Duration(seconds: 15), (_) => unawaited(sync.run()));
  final life = AppLifecycleListener(onResume: () => unawaited(sync.run(force: true)));
  ref.onDispose(() {
    timer.cancel();
    life.dispose();
  });
});

/// Saves one item on the phone. Completes only when it really is there; the server hears about the title afterwards.
Future<void> saveToSafebox(WidgetRef ref, SafeboxEntry e) async {
  final store = ref.read(safeboxStoreProvider);
  final sync = ref.read(safeboxSyncProvider);
  await store.put(e, thumbnail: e.kind == 'photo' && e.bytes != null ? await _thumbnail(e.bytes!) : null);
  unawaited(sync.run(force: true));
}

/// A small picture for the grid (null if the photo can't be drawn small: the grid then uses the photo itself).
Future<Uint8List?> _thumbnail(Uint8List photo) async {
  try {
    final codec = await ui.instantiateImageCodec(photo, targetWidth: 360);
    final frame = await codec.getNextFrame();
    final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    frame.image.dispose();
    codec.dispose();
    return png?.buffer.asUint8List();
  } catch (e) {
    debugPrint('MindPulse: no small picture for a Safe Box photo (${e.runtimeType})');
    return null;
  }
}
