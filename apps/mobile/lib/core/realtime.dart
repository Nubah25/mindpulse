import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import 'session.dart';

/// Bumped whenever the server says this user's data changed on another client. Screens' data
/// providers `ref.watch` it, so they refetch on their own — no pull-to-refresh needed.
final dataVersionProvider = StateProvider<int>((_) => 0);

/// Realtime sync (spec §6): joins the Socket.IO room user:{id} while someone is signed in. Does
/// nothing when the server reports realtime as disabled (serverless hosting).
final realtimeProvider = Provider<void>((ref) {
  final me = ref.watch(sessionProvider).valueOrNull;
  if (me == null) return;
  final api = ref.read(apiProvider);
  io.Socket? socket;
  var disposed = false;
  ref.onDispose(() {
    disposed = true;
    socket?.dispose();
  });

  () async {
    final info = await api.realtime.getRealtimeInfo().catchError((_) => null);
    if (disposed || info == null || !info.enabled) return;
    final origin = Uri.parse(api.client.basePath).replace(path: '').toString();
    var retried = false;
    socket = io.io(
      origin,
      io.OptionBuilder()
          .setPath(info.path)
          .setTransports(['websocket'])
          .disableAutoConnect()
          // Read on every (re)connect, so an expired 15-minute token is replaced.
          .setAuthFn((cb) async => cb({'token': await api.accessToken() ?? ''}))
          .build(),
    );
    socket!
      ..onConnect((_) => retried = false)
      ..onConnectError((e) async {
        // A refused handshake isn't retried automatically: refresh once, then reconnect.
        if (retried || !'$e'.contains('unauthorized')) return;
        retried = true;
        if (await api.refresh() && !disposed) socket?.connect();
      })
      ..on(info.event, (_) => ref.read(dataVersionProvider.notifier).state++)
      ..connect();
  }();
});
