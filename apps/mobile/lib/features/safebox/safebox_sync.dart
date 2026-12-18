import 'dart:async';
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindpulse_api/api.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../journal/voice_queue.dart' show backoff;
import 'safebox_store.dart';

/// The server accepts files up to 4 MB (the limit of the hosting).
const safeboxMaxUpload = 4 * 1024 * 1024;

/// Keeps this phone's Safe Box and the account's Safe Box on the server the same, both ways:
///
/// - what was saved, edited or deleted here is sent (each item with its own id, so sending twice never makes a copy);
/// - what was saved, edited or deleted on another device (the web, another phone) arrives here;
/// - items that so far were only on this phone (older versions kept them only here) are sent once. The copy on the
///   phone always stays: it is what opens offline and in Emergency Support.
///
/// What can't be sent now waits on the phone and is tried again (every 15 seconds while the app is open, when it comes
/// back to the front, and straight after a save), in the order the items were made.
class SafeboxSync {
  SafeboxSync(this._api, this._store);
  final Api _api;
  final SafeboxStore _store;

  Future<void>? _running;
  bool _again = false, _closed = false;
  bool _askedWhose = false;
  int _failed = 0;
  DateTime _nextAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// Items on this phone the server doesn't have yet (shown with "Not synced yet").
  final unsynced = ValueNotifier<Set<String>>(const {});

  /// How many items are being sent right now (a small note on the Safe Box screen, never a blocking one).
  final sending = ValueNotifier<int>(0);

  void close() => _closed = true;

  /// [force] ignores the growing wait between tries (something new was saved, the app came back to the front).
  Future<void> run({bool force = false}) {
    if (_closed || (!force && clock.now().isBefore(_nextAt))) return Future.value();
    if (_running != null) {
      _again = true;
      return _running!;
    }
    return _running = _loop().whenComplete(() => _running = null);
  }

  /// Sends now and says whether the server has [id] (false: it is saved on the phone and will be sent later).
  Future<bool> confirm(String id, {Duration within = const Duration(seconds: 15)}) async {
    var ok = false;
    try {
      ok = await run(force: true).then((_) => _failed == 0).timeout(within);
    } on TimeoutException {
      return false;
    }
    return ok && !unsynced.value.contains(id);
  }

  Future<void> _loop() async {
    try {
      await _loopInner();
    } finally {
      sending.value = 0;
    }
  }

  Future<void> _loopInner() async {
    do {
      _again = false;
      try {
        await _once();
        _failed = 0;
        _nextAt = DateTime.fromMillisecondsSinceEpoch(0);
      } catch (e) {
        _failed++;
        // No connection: trying costs nothing, so the next 15 s tick tries again (back online → sent soon).
        // The server answering with an error: wait longer each time.
        _nextAt = clock.now().add(_isOffline(e) ? const Duration(seconds: 10) : backoff(_failed));
        debugPrint('MindPulse: the Safe Box is waiting for the server (${e is ApiException && e.innerException == null ? e.code : e.runtimeType})');
        return;
      }
    } while (_again && !_closed);
  }

  static const _limit = Duration(seconds: 20);
  static final _everything = DateTime.utc(2000);

  Future<void> _once() async {
    try {
      await _exchange();
    } catch (e) {
      // Whatever went wrong, what is still waiting to be sent says "Not synced yet".
      if (!_closed) {
        final waiting = {for (final w in await _store.waiting()) w.id};
        unsynced.value = {...unsynced.value, ...waiting};
      }
      rethrow;
    }
  }

  Future<void> _exchange() async {
    // Items saved by versions up to build 44 that didn't say whose they were: the server's titles tell.
    if (!_askedWhose && await _store.unclaimed() > 0) {
      final known = (await _api.safebox.listSafeboxMeta().timeout(_limit)) ?? const <SafeboxItem>[];
      if (_closed) return;
      await _store.claim([for (final m in known) (id: m.localItemId, kind: m.kind.toString(), title: m.title, createdAt: m.createdAt.toLocal())]);
      _askedWhose = true;
    }

    // 1. Deleted here.
    for (final id in await _store.deletedIds()) {
      if (_closed) return;
      await _api.safebox.deleteSafeboxItem(id).timeout(_limit); // also removes the title older apps know it by
      await _store.deletionSent(id);
    }

    // 2. What the server has, deletions included.
    final page = await _api.safebox.listSafeboxItems(updatedSince: _everything).timeout(_limit);
    if (_closed || page == null) return;
    final server = {for (final s in page.items) s.id: s};
    final waiting = {for (final w in await _store.waiting()) w.id: w.rev};
    final local = (await _store.list()).reversed.toList(); // oldest first: sent in the order they were made
    final here = {for (final e in local) e.id};
    final notYet = <String>{};
    Object? firstError;

    // 3. Each item on this phone.
    sending.value = local.where((e) => !e.locked && (server[e.id] == null || waiting.containsKey(e.id))).length;
    for (final e in local) {
      if (_closed) return;
      final s = server[e.id];
      try {
        if (s != null && s.deleted) {
          await _store.removeSynced(e.id); // deleted on another device
          continue;
        }
        if (e.locked) {
          if (s == null) notYet.add(e.id); // can't be opened here, so it can't be sent yet; it stays
          continue;
        }
        if (s == null || waiting.containsKey(e.id)) {
          final saved = await _api.safebox.putSafeboxItem(e.id, _input(e)).timeout(_limit);
          if (saved != null && saved.deleted) {
            await _store.removeSynced(e.id);
            continue;
          }
          if (e.hasContent && !(saved?.hasFile ?? false)) await _sendFile(e);
          if (waiting.containsKey(e.id)) await _store.sent(e.id, waiting[e.id]!);
        } else {
          if (e.hasContent && !s.hasFile) await _sendFile(e);
          if (_differs(e, s)) await _store.updateSynced(_merged(e, s));
        }
      } catch (err) {
        notYet.add(e.id);
        firstError ??= err;
        if (_isOffline(err)) break; // no point trying the others now
      }
    }
    sending.value = 0;
    // Not reached because the connection dropped: still waiting.
    if (firstError != null && _isOffline(firstError)) {
      notYet.addAll(local.where((e) => server[e.id] == null || waiting.containsKey(e.id)).map((e) => e.id));
    }

    // 4. Saved on another device and not here yet.
    final gone = (await _store.deletedIds()).toSet();
    final arriving = server.values.where((s) => !s.deleted && !here.contains(s.id) && !gone.contains(s.id)).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    for (final s in arriving) {
      if (_closed || (firstError != null && _isOffline(firstError))) break;
      try {
        final bytes = s.hasFile ? await _api.safeboxFile(s.id).timeout(const Duration(seconds: 60)) : null;
        await _store.putSynced(
          SafeboxEntry(
            id: s.id, kind: s.kind.toJson(), title: s.title, createdAt: s.createdAt.toLocal(), caption: s.caption, text: s.text,
            bytes: bytes, mime: s.fileMime, durationSec: s.durationSec,
          ),
          thumbnail: s.kind.toJson() == 'photo' && bytes != null ? await _thumbnail(bytes) : null,
        );
      } catch (err) {
        firstError ??= err;
      }
    }

    unsynced.value = notYet;
    if (firstError != null) throw firstError;
  }

  Future<void> _sendFile(SafeboxEntry e) async {
    final bytes = await _store.content(e.id);
    if (bytes.length > safeboxMaxUpload) throw const SafeboxTooBig();
    await _api.uploadSafeboxFile(e.id, bytes, e.mime ?? (e.kind == 'photo' ? 'image/jpeg' : 'audio/mp4')).timeout(const Duration(seconds: 60));
  }

  static SafeboxContentInput _input(SafeboxEntry e) => SafeboxContentInput(
        kind: SafeboxContentInputKindEnum.fromJson(e.kind)!, title: e.title, text: e.text, caption: e.caption, durationSec: e.durationSec,
        createdAt: e.createdAt.toUtc(),
      );

  static bool _differs(SafeboxEntry e, SafeboxContent s) =>
      e.title != s.title || (e.text ?? '') != (s.text ?? '') || (e.caption ?? '') != (s.caption ?? '');

  static SafeboxEntry _merged(SafeboxEntry e, SafeboxContent s) => SafeboxEntry(
        id: e.id, kind: e.kind, title: s.title, createdAt: e.createdAt, caption: s.caption, text: s.text,
        mime: e.mime, durationSec: e.durationSec, hasContent: e.hasContent,
      );

  static bool _isOffline(Object e) => isOffline(e) || e is TimeoutException;
}

/// A file bigger than the server takes. The item stays on the phone, marked "Not synced yet".
class SafeboxTooBig implements Exception {
  const SafeboxTooBig();
}

final safeboxSyncProvider = Provider<SafeboxSync>((ref) {
  final sync = SafeboxSync(ref.watch(apiProvider), ref.watch(safeboxStoreProvider));
  ref.onDispose(sync.close);
  return sync;
});

/// Runs while the app shell is showing: at once, every 15 seconds (with growing waits after a failure) and whenever
/// the app comes back to the front, so changes from the web arrive here soon.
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

/// Saves one item on the phone, then sends it. True when the server has it too ("Saved to your Safe Box"); false when
/// it is safely on the phone and will be sent later ("Saved on this phone, will sync when you're online").
/// Throws only if it could not even be saved on the phone.
Future<bool> saveToSafebox(WidgetRef ref, SafeboxEntry e) async {
  final store = ref.read(safeboxStoreProvider);
  final sync = ref.read(safeboxSyncProvider);
  await store.put(e, thumbnail: e.kind == 'photo' && e.bytes != null ? await _thumbnail(e.bytes!) : null);
  return sync.confirm(e.id);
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

/// "Not synced yet" and Try again, on an item the server doesn't have yet.
class SafeboxSyncMark extends ConsumerWidget {
  const SafeboxSyncMark({super.key, required this.id, this.light = false});
  final String id;
  final bool light;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(safeboxSyncProvider);
    final t = ref.watch(tProvider);
    return ValueListenableBuilder<Set<String>>(
      valueListenable: sync.unsynced,
      builder: (context, ids, _) {
        if (!ids.contains(id)) return const SizedBox.shrink();
        final style = TextStyle(fontSize: 12, color: light ? Colors.white : null, fontWeight: FontWeight.w500);
        final mark = Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 4, children: [
          Icon(Icons.cloud_off_rounded, size: 14, color: light ? Colors.white : null),
          Text(t('safebox.notSynced'), style: style),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 36), padding: const EdgeInsets.symmetric(horizontal: 8), foregroundColor: light ? Colors.white : null),
            onPressed: () => unawaited(sync.run(force: true)),
            child: Text(t('safebox.tryAgain'), style: style.copyWith(decoration: TextDecoration.underline)),
          ),
        ]);
        if (!light) return mark;
        // On a photo: a dark backing so the words stay readable.
        return DecoratedBox(
          decoration: BoxDecoration(color: const Color(0x99000000), borderRadius: BorderRadius.circular(12)),
          child: Padding(padding: const EdgeInsets.only(left: 6), child: mark),
        );
      },
    );
  }
}

/// A small note while items are being added to the account (for example the first time after the update).
class SafeboxSendingNote extends ConsumerWidget {
  const SafeboxSendingNote({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(safeboxSyncProvider);
    final t = ref.watch(tProvider);
    return ValueListenableBuilder<int>(
      valueListenable: sync.sending,
      builder: (context, n, _) => n == 0
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(children: [
                const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 8),
                Expanded(child: Text(t('safebox.syncing'), style: Theme.of(context).textTheme.bodySmall)),
              ]),
            ),
    );
  }
}
