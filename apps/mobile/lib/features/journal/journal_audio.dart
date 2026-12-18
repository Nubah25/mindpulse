import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:mindpulse_api/api.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/session.dart';
import '../../core/support_button.dart';
import 'voice_recorder.dart' show pauseMusicProvider;

/// Plays saved voice notes. Uses the app's existing audio package (audioplayers, as Music and Safe Box do) rather
/// than adding a second player.
abstract class JournalAudioBackend {
  Future<void> playFile(String path);
  Future<void> playUrl(String url);
  Future<void> pause();
  Future<void> resume();
  Future<void> seek(Duration d);
  Future<void> setRate(double r);
  Future<void> stop();
  Stream<bool> get playing;
  Stream<Duration> get position;
  Stream<Duration> get duration;
  Stream<void> get completed;
  Stream<String> get errors;
  void dispose();
}

class AudioplayersJournalBackend implements JournalAudioBackend {
  AudioplayersJournalBackend() {
    // Take audio focus like Music: other apps pause, and a phone call pauses the voice note.
    unawaited(_p.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.gain).build()).catchError((_) {}));
    _p.onLog.listen((_) {}, onError: (Object e) => _errors.add('$e'));
  }
  final _p = AudioPlayer();
  final _errors = StreamController<String>.broadcast();
  @override
  Future<void> playFile(String path) => _p.play(DeviceFileSource(path)).catchError((Object e) => _errors.add('$e'));
  @override
  Future<void> playUrl(String url) => _p.play(UrlSource(url)).catchError((Object e) => _errors.add('$e'));
  @override
  Future<void> pause() => _p.pause();
  @override
  Future<void> resume() => _p.resume();
  @override
  Future<void> seek(Duration d) => _p.seek(d);
  @override
  Future<void> setRate(double r) => _p.setPlaybackRate(r);
  @override
  Future<void> stop() => _p.stop();
  @override
  Stream<bool> get playing => _p.onPlayerStateChanged.map((s) => s == PlayerState.playing);
  @override
  Stream<Duration> get position => _p.onPositionChanged;
  @override
  Stream<Duration> get duration => _p.onDurationChanged;
  @override
  Stream<void> get completed => _p.onPlayerComplete;
  @override
  Stream<String> get errors => _errors.stream;
  @override
  void dispose() => unawaited(_p.dispose());
}

final journalAudioBackendProvider = Provider<JournalAudioBackend Function()>((_) => AudioplayersJournalBackend.new);

/// Recordings already played, kept in app-private storage (up to 100 MB) so they replay offline.
/// Cleared for an entry when it is deleted, and completely on sign-out.
class JournalAudioCache {
  JournalAudioCache({Directory? root, this.capBytes = 100 * 1024 * 1024, http.Client? client})
      : _root = root,
        _http = client ?? http.Client();
  final Directory? _root;
  final int capBytes;
  final http.Client _http;

  Future<Directory> _dir() async {
    final d = _root ?? Directory('${(await getApplicationSupportDirectory()).path}/journal_cache');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// The cached file for this entry, if it is here.
  Future<String?> pathFor(String entryId) async {
    final d = await _dir();
    await for (final f in d.list()) {
      if (f is File && f.uri.pathSegments.last.startsWith('$entryId.') && !f.path.endsWith('.part')) {
        await f.setLastModified(DateTime.now()).catchError((_) {}); // most recently used stays longest
        return f.path;
      }
    }
    return null;
  }

  /// Downloads the playback file once (in the background) and keeps the cache under its cap.
  Future<void> store(String entryId, String url, String mimeType) async {
    final ext = mimeType.contains('webm') ? 'webm' : mimeType.contains('ogg') ? 'ogg' : 'm4a';
    final d = await _dir();
    final part = File('${d.path}/$entryId.$ext.part');
    final res = await _http.get(Uri.parse(url));
    if (res.statusCode != 200) return;
    await part.writeAsBytes(res.bodyBytes, flush: true);
    await part.rename('${d.path}/$entryId.$ext');
    await _trim();
  }

  Future<void> _trim() async {
    final files = [for (final f in await (await _dir()).list().toList()) if (f is File) f];
    final stats = {for (final f in files) f: await f.stat()};
    var total = stats.values.fold<int>(0, (a, s) => a + s.size);
    final oldest = files..sort((a, b) => stats[a]!.modified.compareTo(stats[b]!.modified));
    for (final f in oldest) {
      if (total <= capBytes) break;
      total -= stats[f]!.size;
      await f.delete().catchError((_) => f);
    }
  }

  Future<void> remove(String entryId) async {
    final d = await _dir();
    await for (final f in d.list()) {
      if (f is File && f.uri.pathSegments.last.startsWith('$entryId.')) await f.delete().catchError((_) => f);
    }
  }

  Future<void> clear() async {
    final d = await _dir();
    if (await d.exists()) await d.delete(recursive: true);
  }
}

final journalAudioCacheProvider = Provider<JournalAudioCache>((_) => JournalAudioCache());

/// Headphones unplugged (Android): pause, as every audio app does.
final audioNoisyProvider = Provider<Stream<void>>((_) {
  if (!Platform.isAndroid) return const Stream.empty(); // iOS pauses on unplug by itself
  try {
    return const EventChannel('mindpulse/audio_noisy').receiveBroadcastStream().map((_) {}).handleError((_) {});
  } catch (_) {
    return const Stream.empty();
  }
});

class JournalPlayback {
  const JournalPlayback({this.entryId, this.playing = false, this.loading = false, this.error = false, this.position = Duration.zero, this.duration = Duration.zero, this.rate = 1});
  final String? entryId;
  final bool playing, loading, error;
  final Duration position, duration;
  final double rate;

  JournalPlayback copy({String? entryId, bool? playing, bool? loading, bool? error, Duration? position, Duration? duration, double? rate}) => JournalPlayback(
        entryId: entryId ?? this.entryId,
        playing: playing ?? this.playing,
        loading: loading ?? this.loading,
        error: error ?? this.error,
        position: position ?? this.position,
        duration: duration ?? this.duration,
        rate: rate ?? this.rate,
      );
}

const playbackRates = [1.0, 1.25, 1.5];

/// One voice note plays at a time. Starting one pauses Music. The link is asked for when play is pressed; an
/// expired link is renewed and playback continues from the same place. When nobody is showing the Journal any
/// more, the player stops and is released.
class JournalPlayer extends AutoDisposeNotifier<JournalPlayback> {
  JournalAudioBackend? _backend;
  final _subs = <StreamSubscription<Object?>>[];
  Duration _saved = Duration.zero;
  bool _fromUrl = false, _retried = false;

  /// The audio player is made when a note is first played, not when the Journal opens.
  JournalAudioBackend get _audio => _backend ??= () {
        final a = ref.read(journalAudioBackendProvider)();
        _subs
          ..add(a.playing.listen((p) => state = state.copy(playing: p, loading: p ? false : state.loading)))
          ..add(a.position.listen((p) => state = state.copy(position: p, loading: false)))
          ..add(a.duration.listen((d) => state = state.copy(duration: d > Duration.zero ? d : _saved)))
          ..add(a.completed.listen((_) => state = state.copy(playing: false, position: Duration.zero)))
          ..add(a.errors.listen((_) => unawaited(_onError())))
          ..add(ref.read(audioNoisyProvider).listen((_) => unawaited(pause())));
        return a;
      }();

  @override
  JournalPlayback build() {
    ref.onDispose(SupportAudio.register(() async {
      if (state.playing) await pause();
    }));
    ref.onDispose(() {
      for (final s in _subs) {
        s.cancel();
      }
      final b = _backend;
      if (b != null) {
        unawaited(b.stop().catchError((_) {}));
        b.dispose();
      }
    });
    return const JournalPlayback();
  }

  Future<void> toggle(JournalEntry e) async {
    if (state.entryId == e.id && state.playing) return pause();
    if (state.entryId == e.id && !state.error && state.position > Duration.zero) {
      ref.read(pauseMusicProvider)();
      return _audio.resume();
    }
    return play(e);
  }

  Future<void> play(JournalEntry e, {Duration from = Duration.zero}) async {
    final same = state.entryId == e.id;
    _saved = Duration(milliseconds: e.durationMs ?? 0);
    _retried = false;
    state = JournalPlayback(entryId: e.id, loading: true, position: from, duration: _saved, rate: same ? state.rate : 1);
    ref.read(pauseMusicProvider)();
    try {
      await _audio.stop();
      if (!same) await _audio.setRate(1); // a new recording always starts at 1×
      final cached = await ref.read(journalAudioCacheProvider).pathFor(e.id);
      if (cached != null) {
        _fromUrl = false;
        await _audio.playFile(cached);
      } else {
        _fromUrl = true;
        final link = (await ref.read(apiProvider).journal.getJournalAudioUrl(e.id, variant: 'playback'))!;
        await _audio.playUrl(link.url);
        unawaited(ref.read(journalAudioCacheProvider).store(e.id, link.url, link.mimeType).catchError((_) {}));
      }
      if (from > Duration.zero) await _audio.seek(from);
    } catch (_) {
      state = state.copy(loading: false, playing: false, error: true);
    }
  }

  /// Most often an expired link: get a fresh one once and carry on from the same place.
  Future<void> _onError() async {
    final id = state.entryId;
    if (id == null) return;
    if (_fromUrl && !_retried) {
      _retried = true;
      try {
        final link = (await ref.read(apiProvider).journal.getJournalAudioUrl(id, variant: 'playback'))!;
        await _audio.playUrl(link.url);
        if (state.position > Duration.zero) await _audio.seek(state.position);
        return;
      } catch (_) {}
    }
    state = state.copy(loading: false, playing: false, error: true);
  }

  Future<void> pause() async {
    await _backend?.pause();
    state = state.copy(playing: false);
  }

  Future<void> seek(Duration d) async {
    final total = state.duration > Duration.zero ? state.duration : _saved;
    final t = d < Duration.zero ? Duration.zero : (total > Duration.zero && d > total ? total : d);
    state = state.copy(position: t);
    await _audio.seek(t);
  }

  Future<void> skip(int seconds) => seek(state.position + Duration(seconds: seconds));

  Future<void> setRate(double r) async {
    state = state.copy(rate: r);
    await _audio.setRate(r);
  }

  /// The note was deleted: stop, and forget its cached copy.
  Future<void> forget(String entryId) async {
    if (state.entryId == entryId) {
      await _backend?.stop();
      state = const JournalPlayback();
    }
    await ref.read(journalAudioCacheProvider).remove(entryId);
  }
}

final journalPlayerProvider = AutoDisposeNotifierProvider<JournalPlayer, JournalPlayback>(JournalPlayer.new);

/// Only what the server should change (the generated request always sends both fields, which would clear the other).
Future<JournalEntry> patchJournalEntry(Api api, String id, Map<String, Object?> body) async {
  final res = await api.client.invokeAPI('/journal/$id', 'PATCH', const [], body, {}, {}, 'application/json');
  if (res.statusCode >= 300) throw ApiException(res.statusCode, res.body);
  return JournalEntry.fromJson(jsonDecode(utf8.decode(res.bodyBytes)))!;
}
