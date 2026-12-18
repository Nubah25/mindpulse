import 'dart:async';
import 'dart:math';

import 'package:audio_service/audio_service.dart' show AudioProcessingState, MediaAction, MediaControl, MediaItem, PlaybackState;
import 'package:audioplayers/audioplayers.dart' hide PlayerState;
import 'package:audioplayers/audioplayers.dart' as ap show PlayerState;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindpulse_api/api.dart' show ApiException;
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n.dart';
import '../../core/support_button.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'media_session.dart';
import 'music_api.dart';
import 'music_screen.dart' show TrackMenu;

// ───────────── Queue (pure; unit-tested) ─────────────

enum Repeat { off, all, one }

class Queue {
  const Queue(this.tracks, this.order, this.pos, {this.shuffle = false, this.repeat = Repeat.off});
  final List<Track> tracks;
  final List<int> order;
  final int pos;
  final bool shuffle;
  final Repeat repeat;

  Track get current => tracks[order[pos]];
  bool get atEnd => pos + 1 >= order.length;
  /// The songs after this one, in play order.
  List<Track> get upNext => [for (var i = pos + 1; i < order.length; i++) tracks[order[i]]];
  Queue copy({List<int>? order, int? pos, bool? shuffle, Repeat? repeat}) =>
      Queue(tracks, order ?? this.order, pos ?? this.pos, shuffle: shuffle ?? this.shuffle, repeat: repeat ?? this.repeat);

  /// Only tracks with their own audio go in a queue (YouTube opens in YouTube). Null when nothing can play.
  static Queue? create(List<Track> all, {String? startId, bool shuffle = false, Random? random}) {
    final tracks = all.where((t) => t.playable).toList();
    if (tracks.isEmpty) return null;
    final r = random ?? Random();
    var start = startId == null ? 0 : tracks.indexWhere((t) => t.id == startId);
    if (start < 0) start = 0;
    if (shuffle && startId == null) start = r.nextInt(tracks.length);
    if (!shuffle) return Queue(tracks, [for (var i = 0; i < tracks.length; i++) i], start);
    return Queue(tracks, _shuffled(tracks.length, start, r), 0, shuffle: true);
  }

  static List<int> _shuffled(int n, int first, Random r) => [first, ...([for (var i = 0; i < n; i++) if (i != first) i]..shuffle(r))];

  /// More songs at the end (a long list keeps going); ones already queued or unplayable are left out.
  Queue append(List<Track> more, [Random? random]) {
    final have = {for (final t in tracks) t.id};
    final add = [for (final t in more) if (t.playable && have.add(t.id)) t];
    if (add.isEmpty) return this;
    final idx = [for (var i = 0; i < add.length; i++) tracks.length + i];
    if (shuffle) idx.shuffle(random ?? Random());
    return Queue([...tracks, ...add], [...order, ...idx], pos, shuffle: shuffle, repeat: repeat);
  }

  /// Play the song at [to] in play order (Up next).
  Queue jumpTo(int to) => copy(pos: to.clamp(0, order.length - 1));

  /// [auto]: the track ended on its own (repeat-one replays it). Null at the end with repeat off.
  Queue? next({bool auto = false}) {
    if (auto && repeat == Repeat.one) return this;
    if (!atEnd) return copy(pos: pos + 1);
    return repeat == Repeat.off ? null : copy(pos: 0);
  }

  Queue prev() => pos > 0 ? copy(pos: pos - 1) : (repeat == Repeat.all ? copy(pos: order.length - 1) : this);

  Queue toggleShuffle([Random? random]) {
    final now = order[pos];
    if (shuffle) return copy(shuffle: false, order: [for (var i = 0; i < tracks.length; i++) i], pos: now);
    return copy(shuffle: true, order: _shuffled(tracks.length, now, random ?? Random()), pos: 0);
  }

  Queue cycleRepeat() => copy(repeat: Repeat.values[(repeat.index + 1) % 3]);

  /// Skip a track that won't load; null when every remaining track has failed.
  Queue? skipFailed(Set<String> failed) {
    Queue? q = this;
    for (var i = 0; i < order.length; i++) {
      q = q!.next();
      if (q == null) return null;
      if (!failed.contains(q.current.id)) return q;
    }
    return null;
  }
}

// ───────────── Audio backend (swappable in tests) ─────────────

abstract class AudioBackend {
  Future<void> playAsset(String path);
  /// [at]: start from there (a fresh link for a song that was already playing).
  Future<void> playUrl(String url, {Duration? at});
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
  Future<void> seek(Duration d);
  Future<void> setVolume(double v);
  Stream<Duration> get position;
  Stream<Duration> get duration;
  Stream<void> get completed;
  Stream<String> get errors;
  /// The phone paused or resumed the music by itself (a call, another app taking the sound).
  Stream<bool> get playingChanges;
  /// Headphones unplugged or Bluetooth dropped: pause rather than play out loud.
  Stream<void> get becomingNoisy;
}

class AudioPlayersBackend implements AudioBackend {
  AudioPlayersBackend() {
    // Music: take audio focus (other apps pause; calls pause us), keep playing with the screen off.
    unawaited(_p.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.gain, stayAwake: true).build()).catchError((_) {}));
    _p.onLog.listen((m) {}, onError: (Object e) => _errors.add('$e'));
  }
  final _p = AudioPlayer();
  final _errors = StreamController<String>.broadcast();
  @override
  Future<void> playAsset(String path) => _p.play(AssetSource(path)).catchError((Object e) => _errors.add('$e'));
  @override
  Future<void> playUrl(String url, {Duration? at}) => _p.play(UrlSource(url), position: at).catchError((Object e) => _errors.add('$e'));
  @override
  Future<void> pause() => _p.pause();
  @override
  Future<void> resume() => _p.resume();
  @override
  Future<void> stop() => _p.stop();
  @override
  Future<void> seek(Duration d) => _p.seek(d);
  @override
  Future<void> setVolume(double v) => _p.setVolume(v);
  @override
  Stream<Duration> get position => _p.onPositionChanged;
  @override
  Stream<Duration> get duration => _p.onDurationChanged;
  @override
  Stream<void> get completed => _p.onPlayerComplete;
  @override
  Stream<String> get errors => _errors.stream;
  @override
  Stream<bool> get playingChanges => _p.onPlayerStateChanged
      .where((s) => s == ap.PlayerState.playing || s == ap.PlayerState.paused)
      .map((s) => s == ap.PlayerState.playing);
  @override
  Stream<void> get becomingNoisy =>
      const EventChannel('mindpulse/music_noisy').receiveBroadcastStream().map((_) {}).handleError((_) {});
}

final audioBackendProvider = Provider<AudioBackend>((ref) => AudioPlayersBackend());

// ───────────── Player state ─────────────

class PlayerState {
  const PlayerState({this.queue, this.playing = false, this.buffering = false, this.stalled = false, this.position = Duration.zero, this.duration = Duration.zero, this.error, this.sleepAt, this.askMood, this.volume = 1});
  final Queue? queue;
  final bool playing;
  /// Getting the song ready (asking for its link, loading the first seconds).
  final bool buffering;
  /// Three songs in a row couldn't play: stopped, with Retry.
  final bool stalled;
  final Duration position, duration;
  /// An i18n key ("music.home.unavailable", "music.home.busy").
  final String? error;
  final DateTime? sleepAt;
  /// Set when it's time to ask "How do you feel now?" (the mood they started with).
  final String? askMood;
  final double volume;
  Track? get track => queue?.current;

  PlayerState copy({Queue? queue, bool clearQueue = false, bool? playing, bool? buffering, bool? stalled, Duration? position, Duration? duration, String? error, bool clearError = false, DateTime? sleepAt, bool clearSleep = false, String? askMood, bool clearAsk = false, double? volume}) =>
      PlayerState(
        queue: clearQueue ? null : queue ?? this.queue,
        playing: playing ?? this.playing,
        buffering: buffering ?? this.buffering,
        stalled: stalled ?? this.stalled,
        position: position ?? this.position,
        duration: duration ?? this.duration,
        error: clearError ? null : error ?? this.error,
        sleepAt: clearSleep ? null : sleepAt ?? this.sleepAt,
        askMood: clearAsk ? null : askMood ?? this.askMood,
        volume: volume ?? this.volume,
      );
}

class _Session {
  _Session(this.mood);
  final String mood;
  Future<String?>? id;
  final played = <String>{};
  double seconds = 0;
  bool asked = false;
}

/// After this much listening, gently ask how they feel now.
const askAfterSeconds = 10 * 60;
/// Stop after this many songs in a row fail, and offer Retry.
const maxFailsInRow = 3;
/// A link this close to expiring is renewed before resuming.
const _expiryMargin = Duration(seconds: 30);

/// The larger cover for the full player (Audius 150x150 → 480x480; Jamendo width= → 600).
String largeArt(String url) => url
    .replaceFirstMapped(RegExp(r'/150x150\.(jpg|png|webp)'), (m) => '/480x480.${m[1]}')
    .replaceFirstMapped(RegExp(r'([?&]width=)\d+'), (m) => '${m[1]}600');

class MusicPlayer extends Notifier<PlayerState> implements MusicControls {
  late AudioBackend _audio;
  final _failed = <String>{};
  int _failsInRow = 0;
  _Session? _session;
  String? _askSessionId;
  Timer? _sleepTimer;
  Timer? _busyTimer;
  final _subs = <StreamSubscription<Object?>>[];
  /// Bumped for every new song; a link that arrives for an older one is dropped.
  int _loadSeq = 0;
  /// Bumped for every new list; more songs that arrive for an older one are dropped.
  int _listSeq = 0;
  DateTime? _expiresAt;
  bool _refreshed = false;
  Future<List<Track>> Function()? _more;
  bool _loadingMore = false;
  /// Listening time for Recently Played: 30 s, or half of a song shorter than a minute, records it once.
  String? _heardId;
  double _heard = 0;
  bool _heardSent = false;

  @override
  PlayerState build() {
    _audio = ref.watch(audioBackendProvider);
    // Quiet before the support screen opens; it stays paused on return.
    ref.onDispose(SupportAudio.register(() async {
      if (state.playing) await pause();
    }));
    _subs
      ..add(_audio.position.listen(_onPosition))
      ..add(_audio.duration.listen((d) => state = state.copy(duration: d)))
      ..add(_audio.completed.listen((_) => _onComplete()))
      ..add(_audio.errors.listen((_) => _onError()))
      ..add(_audio.playingChanges.listen(_onPlayingChanged))
      ..add(_audio.becomingNoisy.listen((_) {
        if (state.playing) unawaited(pause());
      }));
    ref.onDispose(() {
      for (final s in _subs) {
        s.cancel();
      }
      _sleepTimer?.cancel();
      _busyTimer?.cancel();
    });
    listenSelf(_publish);
    return const PlayerState();
  }

  MusicRepo get _repo => ref.read(musicRepoProvider);

  // ── The phone's media controls ──

  @override
  bool get playing => state.playing;
  @override
  void mediaPlay() {
    if (!state.playing) unawaited(toggle());
  }
  @override
  void next() => skip();
  @override
  void previous() => back();

  /// Tell the lock screen and notification what is playing (only when something they show changes).
  void _publish(PlayerState? prev, PlayerState next) {
    final m = ref.read(musicMediaProvider)();
    if (m == null) return;
    m.controls = this;
    final t = next.track;
    if (t == null) {
      if (prev?.track != null) {
        m.playbackState.add(PlaybackState(processingState: AudioProcessingState.idle, playing: false));
        m.mediaItem.add(null);
      }
      return;
    }
    final art = t.artworkUrl == null || t.isBundled ? null : Uri.tryParse(largeArt(t.artworkUrl!));
    if (prev?.track != t || prev?.duration != next.duration) {
      m.mediaItem.add(MediaItem(id: t.ref, title: t.title, artist: t.artist, artUri: art, duration: next.duration > Duration.zero ? next.duration : null));
    }
    final jumped = prev == null || (next.position - prev.position).abs() > const Duration(seconds: 2);
    if (prev?.track != t || prev?.playing != next.playing || prev?.buffering != next.buffering || jumped) {
      m.playbackState.add(PlaybackState(
        controls: [MediaControl.skipToPrevious, next.playing ? MediaControl.pause : MediaControl.play, MediaControl.skipToNext],
        systemActions: const {MediaAction.seek},
        androidCompactActionIndices: const [0, 1, 2],
        processingState: next.buffering ? AudioProcessingState.buffering : AudioProcessingState.ready,
        playing: next.playing,
        updatePosition: next.position,
      ));
    }
  }

  // ── Events from the audio ──

  /// The listening clock follows the playback position (so pauses and seeks don't count).
  void _onPosition(Duration p) {
    final last = state.position;
    if (state.buffering && p > Duration.zero) {
      _failsInRow = 0; // it really plays
      state = state.copy(position: p, buffering: false);
    } else {
      state = state.copy(position: p);
    }
    final d = (p - last).inMilliseconds / 1000;
    if (state.playing && d > 0 && d <= 2) _countHeard(d);
    final s = _session;
    if (s == null || !state.playing) return;
    if (d > 0 && d <= 2) s.seconds += d;
    if (!s.asked && s.seconds >= askAfterSeconds) {
      s.asked = true;
      _save(s, ended: false);
      _ask(s);
    }
  }

  void _countHeard(double d) {
    final t = state.track;
    if (t == null || t.id != _heardId || _heardSent || t.isYoutube) return;
    _heard += d;
    final len = state.duration.inMilliseconds / 1000;
    if (_heard < (len > 0 && len < 60 ? len / 2 : 30)) return;
    _heardSent = true;
    _repo.recordRecent(t.ref).then((_) => ref.invalidate(musicRecentProvider), onError: (Object _) => _heardSent = false);
  }

  /// A call or another app paused us (or gave the sound back). Ignored while a song is getting ready.
  void _onPlayingChanged(bool on) {
    if (state.queue == null || state.buffering || state.playing == on) return;
    state = state.copy(playing: on);
  }

  void _onComplete() {
    final q = state.queue;
    if (q == null) return;
    final n = q.next(auto: true);
    if (n != null) {
      _load(n);
    } else {
      state = state.copy(playing: false);
      _endSession(ask: true);
    }
  }

  /// The audio stopped working. Mid-song (often an expired link): a fresh link once, from the same spot.
  void _onError() {
    final q = state.queue;
    if (q == null) return;
    final t = q.current;
    if (!_refreshed && !t.isBundled && state.position > const Duration(seconds: 1)) {
      _refreshed = true;
      _playFresh(t, at: state.position);
      return;
    }
    _onFail();
  }

  /// A song that can't play: say so, move on; after [maxFailsInRow] in a row, stop and offer Retry.
  void _onFail([Object? e]) {
    final q = state.queue;
    if (q == null) return;
    if (e is ApiException && e.code == 429) {
      // Too many requests: wait a moment and try the same song again.
      final seq = _loadSeq;
      _busyTimer?.cancel();
      _busyTimer = Timer(const Duration(seconds: 3), () {
        final cur = state.queue;
        if (seq == _loadSeq && cur != null) _load(cur);
      });
      state = state.copy(error: 'music.home.busy', buffering: false);
      return;
    }
    _failsInRow++;
    _failed.add(q.current.id);
    final n = _failsInRow >= maxFailsInRow ? null : q.skipFailed(_failed);
    if (n == null) {
      _loadSeq++;
      unawaited(_audio.stop());
      state = state.copy(playing: false, buffering: false, stalled: true, error: 'music.home.unavailable');
      return;
    }
    _load(n);
    state = state.copy(error: 'music.home.unavailable'); // after _load(), which clears the previous message
  }

  // ── Loading a song ──

  void _load(Queue q) {
    final t = q.current;
    _busyTimer?.cancel();
    _refreshed = false;
    _expiresAt = null;
    // Songs inside the app start at once; others wait for their link.
    state = state.copy(queue: q, playing: true, buffering: t.assetPath == null, stalled: false, position: Duration.zero, duration: Duration(seconds: t.durationSec ?? 0), clearError: true);
    _session?.played.add(t.id);
    _heardId = t.id;
    _heard = 0;
    _heardSent = false;
    _topUp(q);
    if (t.assetPath != null) {
      _loadSeq++;
      unawaited(_audio.playAsset(t.assetPath!));
    } else {
      unawaited(_audio.pause()); // the last song stops while this one's link is on its way
      _playFresh(t);
    }
  }

  /// Ask the API for a link (they expire) and play it, from [at] if given.
  void _playFresh(Track t, {Duration? at}) {
    final seq = ++_loadSeq;
    state = state.copy(buffering: true, playing: true);
    _repo.playbackLink(t.ref).then((link) {
      if (seq != _loadSeq) return; // a newer song was picked meanwhile
      _expiresAt = link.expiresAt;
      unawaited(_audio.playUrl(link.url, at: at));
    }, onError: (Object e) {
      if (seq == _loadSeq) _onFail(e);
    });
  }

  /// Near the end of the queue, ask for more songs (search results and categories keep going).
  void _topUp(Queue q) {
    final fetch = _more;
    if (fetch == null || _loadingMore || q.pos < q.order.length - 2) return;
    _loadingMore = true;
    final list = _listSeq;
    fetch().then((more) {
      if (list != _listSeq) return;
      if (more.isEmpty) _more = null;
      final cur = state.queue;
      if (cur != null) state = state.copy(queue: cur.append(more));
    }, onError: (Object _) {
      if (list == _listSeq) _more = null;
    }).whenComplete(() => _loadingMore = false);
  }

  void _save(_Session s, {required bool ended}) {
    unawaited(s.id?.then((id) {
      if (id != null) return _repo.updateSession(id, trackIds: s.played.toList(), seconds: s.seconds.round(), ended: ended);
    }).catchError((_) {}));
  }

  void _ask(_Session s) {
    unawaited(s.id?.then((id) {
      if (id != null) {
        _askSessionId = id;
        state = state.copy(askMood: s.mood);
      }
    }).catchError((_) {}));
  }

  void _endSession({required bool ask}) {
    final s = _session;
    if (s == null) return;
    _save(s, ended: true);
    _session = null;
    if (ask && s.seconds >= 20 && !s.asked) _ask(s);
  }

  // ── What the screens call ──

  /// Play a list. [mood] (a mood mix / mood playlist) starts a listening session. [more] gives the songs
  /// after the list (a long category or search keeps going); an empty answer means there are no more.
  void play(List<Track> tracks, {String? startId, bool shuffle = false, String? mood, bool fallback = false, Future<List<Track>> Function()? more}) {
    final q = Queue.create(tracks, startId: startId, shuffle: shuffle);
    if (q == null) return;
    _failed.clear();
    _failsInRow = 0;
    _listSeq++;
    _more = more;
    _loadingMore = false;
    _endSession(ask: false);
    if (mood != null) {
      final s = _Session(mood);
      s.id = _repo.startSession(mood, fallback).catchError((_) => null);
      _session = s;
    }
    _load(q);
  }

  Future<void> openYoutube(Track t) async {
    if (state.playing) await pause();
    await launchUrl(Uri.parse(t.pageUrl ?? 'https://www.youtube.com/watch?v=${t.externalId}'), mode: LaunchMode.externalApplication);
  }

  @override
  Future<void> pause() async {
    await _audio.pause();
    state = state.copy(playing: false);
  }

  Future<void> toggle() async {
    final q = state.queue;
    if (q == null) return;
    if (state.playing) return pause();
    if (state.stalled) return retry();
    final exp = _expiresAt;
    if (exp != null && !q.current.isBundled && DateTime.now().isAfter(exp.subtract(_expiryMargin))) {
      // The link has (nearly) expired while paused: a fresh one, from the same spot.
      _playFresh(q.current, at: state.position);
      return;
    }
    await _audio.resume();
    state = state.copy(playing: true);
  }

  /// After three songs failed in a row: try the current one again.
  void retry() {
    final q = state.queue;
    if (q == null) return;
    _failsInRow = 0;
    _failed.clear();
    _load(q);
  }

  void skip() {
    final n = state.queue?.next();
    if (n != null) _load(n);
  }

  void back() {
    final q = state.queue;
    if (q == null) return;
    if (state.position > const Duration(seconds: 3)) {
      seek(Duration.zero);
    } else {
      _load(q.prev());
    }
  }

  /// Play a song from Up next ([pos] in play order).
  void jump(int pos) {
    final q = state.queue;
    if (q != null) _load(q.jumpTo(pos));
  }

  @override
  void seek(Duration d) {
    unawaited(_audio.seek(d));
    state = state.copy(position: d);
  }

  void shuffle() => state = state.copy(queue: state.queue?.toggleShuffle());
  void repeat() => state = state.copy(queue: state.queue?.cycleRepeat());

  void setVolume(double v) {
    unawaited(_audio.setVolume(v));
    state = state.copy(volume: v);
  }

  @override
  Future<void> stop() async {
    _endSession(ask: true);
    await _halt();
  }

  /// Signed out: the music stops and the queue is forgotten (nothing is saved for the next person).
  Future<void> signedOut() async {
    _session = null;
    _askSessionId = null;
    await _halt();
    state = state.copy(clearAsk: true);
  }

  Future<void> _halt() async {
    _loadSeq++;
    _listSeq++;
    _more = null;
    _busyTimer?.cancel();
    _sleepTimer?.cancel();
    await _audio.stop();
    state = state.copy(clearQueue: true, playing: false, buffering: false, stalled: false, clearError: true, clearSleep: true, position: Duration.zero);
  }

  /// Sleep timer: fades out over the last 30 s, then stops.
  void setSleep(int? minutes) {
    _sleepTimer?.cancel();
    unawaited(_audio.setVolume(state.volume));
    if (minutes == null) {
      state = state.copy(clearSleep: true);
      return;
    }
    final at = DateTime.now().add(Duration(minutes: minutes));
    state = state.copy(sleepAt: at);
    _sleepTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      final left = at.difference(DateTime.now());
      if (left <= Duration.zero) {
        timer.cancel();
        unawaited(_audio.pause().then((_) => _audio.setVolume(state.volume)));
        _endSession(ask: false);
        state = state.copy(playing: false, clearSleep: true);
      } else if (left < const Duration(seconds: 30)) {
        unawaited(_audio.setVolume(state.volume * left.inMilliseconds / 30000));
      }
    });
  }

  /// The answer to "How do you feel now?" (null = skipped).
  Future<void> answer(String? moodAfter) async {
    final id = _askSessionId;
    state = state.copy(clearAsk: true);
    _askSessionId = null;
    if (id != null && moodAfter != null) {
      await _repo.updateSession(id, moodAfter: moodAfter).catchError((_) {});
      ref.invalidate(musicInsightProvider);
    }
  }
}

final musicPlayerProvider = NotifierProvider<MusicPlayer, PlayerState>(MusicPlayer.new);

String fmtDuration(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

// ───────────── Widgets ─────────────

/// Cover art, or a soft tile whose colour follows the energy (calm blue → warm amber).
class TrackArt extends StatelessWidget {
  const TrackArt(this.track, {super.key, this.size = 48});
  final Track track;
  final double size;
  static const _tiles = [Color(0xFFDDEFF8), MpColors.sageLight, Color(0xFFDDF3E6), Color(0xFFFBEFD5), Color(0xFFFDE5D3)];
  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(size > 100 ? 24 : 12);
    if (track.artworkUrl != null && !track.isBundled) {
      Widget small() => Image.network(track.artworkUrl!, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _tile(r));
      final big = size > 100 ? largeArt(track.artworkUrl!) : null;
      return ClipRRect(
        borderRadius: r,
        child: big == null || big == track.artworkUrl
            ? small()
            : Image.network(big, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => small()),
      );
    }
    return _tile(r);
  }

  Widget _tile(BorderRadius r) => ExcludeSemantics(
        child: Container(
          width: size, height: size,
          decoration: BoxDecoration(color: _tiles[track.energy.clamp(0, 4)], borderRadius: r),
          alignment: Alignment.center,
          child: Icon(Icons.music_note_rounded, size: size * 0.45, color: MpColors.sage),
        ),
      );
}

/// Persistent mini-player (above the bottom navigation). Tap to open the full player.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final s = ref.watch(musicPlayerProvider);
    final p = ref.read(musicPlayerProvider.notifier);
    final track = s.track;
    if (s.askMood != null) return FeelNowCard(mood: s.askMood!);
    if (track == null) return const SizedBox.shrink();
    final progress = s.duration.inMilliseconds == 0 ? 0.0 : (s.position.inMilliseconds / s.duration.inMilliseconds).clamp(0.0, 1.0);
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        LinearProgressIndicator(value: progress, minHeight: 2),
        Row(children: [
          Expanded(
            child: InkWell(
              onTap: () => showFullPlayer(context),
              child: Semantics(
                button: true,
                label: t('music.player.open'),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
                  child: Row(children: [
                    TrackArt(track, size: 44),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(s.error != null ? t(s.error!) : track.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
          PlayerHeart(track: track),
          if (s.stalled)
            TextButton(onPressed: p.retry, child: Text(t('music.home.retry')))
          else
            PlayPauseButton(state: s, onPressed: p.toggle),
          IconButton(onPressed: s.queue!.atEnd && s.queue!.repeat == Repeat.off ? null : p.skip, tooltip: t('music.player.next'), icon: const Icon(Icons.skip_next_rounded)),
          const SizedBox(width: 4),
        ]),
      ]),
    );
  }
}

/// "How do you feel now?" — one optional tap after a session.
class FeelNowCard extends ConsumerWidget {
  const FeelNowCard({super.key, required this.mood});
  final String mood;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final p = ref.read(musicPlayerProvider.notifier);
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t('music.feelNow.title'), style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(t('music.feelNow.before', {'mood': t('music.moods.$mood')}), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final m in musicMoods)
              ActionChip(label: Text('${moodEmoji[m]} ${t('music.moods.$m')}'), onPressed: () => p.answer(m)),
            TextButton(onPressed: () => p.answer(null), child: Text(t('music.feelNow.skip'))),
          ]),
        ]),
      ),
    );
  }
}

Future<void> showFullPlayer(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const FullPlayer(),
    );

class FullPlayer extends ConsumerStatefulWidget {
  const FullPlayer({super.key});
  @override
  ConsumerState<FullPlayer> createState() => _FullPlayerState();
}

class _FullPlayerState extends ConsumerState<FullPlayer> with SingleTickerProviderStateMixin {
  bool breathe = false;
  late final AnimationController _breath = AnimationController(vsync: this, duration: const Duration(seconds: 10));

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final s = ref.watch(musicPlayerProvider);
    final p = ref.read(musicPlayerProvider.notifier);
    final track = s.track;
    if (track == null) return const SizedBox(height: 120);
    final q = s.queue!;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final maxSec = max(1, s.duration.inSeconds).toDouble();
    // Get Support stays fixed at the top right while the player scrolls underneath.
    return Column(mainAxisSize: MainAxisSize.min, children: [
      const SupportTopRow(),
      Flexible(child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + sheetBottomInset(context)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LayoutBuilder(builder: (context, c) {
          final side = min(c.maxWidth, 280.0);
          return Center(
            child: breathe
                ? SizedBox(
                    width: side, height: side,
                    child: Stack(alignment: Alignment.center, children: [
                      if (!reduceMotion)
                        AnimatedBuilder(
                          animation: _breath,
                          builder: (_, __) {
                            final v = _breath.value;
                            // In for 4 s, hold, out for 5 s: 6 breaths a minute.
                            final scale = v < 0.4 ? 0.5 + v / 0.4 * 0.5 : v < 0.5 ? 1.0 : 1.0 - (v - 0.5) / 0.5 * 0.5;
                            return Container(width: side * scale, height: side * scale, decoration: BoxDecoration(shape: BoxShape.circle, color: MpColors.sage.withValues(alpha: 0.25)));
                          },
                        ),
                      Text(t('music.player.breatheHint'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
                    ]),
                  )
                : TrackArt(track, size: side),
          );
        }),
        const SizedBox(height: 16),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(track.title, style: Theme.of(context).textTheme.headlineSmall),
              Text(track.artist),
            ]),
          ),
          PlayerHeart(track: track),
        ]),
        if (s.error != null)
          Row(children: [
            Expanded(child: Text(t(s.error!), style: TextStyle(color: MpColors.roseText(context)))),
            if (s.stalled) TextButton(onPressed: p.retry, child: Text(t('music.home.retry'))),
          ]),
        Slider(
          value: s.position.inSeconds.clamp(0, maxSec).toDouble(),
          max: maxSec,
          label: fmtDuration(s.position),
          semanticFormatterCallback: (_) => '${fmtDuration(s.position)} / ${fmtDuration(s.duration)}',
          onChanged: (v) => p.seek(Duration(seconds: v.round())),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(fmtDuration(s.position)), Text(fmtDuration(s.duration))]),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton(onPressed: p.shuffle, isSelected: q.shuffle, tooltip: t('music.player.shuffle'), icon: const Icon(Icons.shuffle_rounded)),
          IconButton(onPressed: p.back, tooltip: t('music.player.previous'), icon: const Icon(Icons.skip_previous_rounded, size: 32)),
          PlayPauseButton(state: s, onPressed: p.toggle, large: true),
          IconButton(onPressed: p.skip, tooltip: t('music.player.next'), icon: const Icon(Icons.skip_next_rounded, size: 32)),
          IconButton(
            onPressed: p.repeat,
            isSelected: q.repeat != Repeat.off,
            tooltip: t('music.player.repeat_${q.repeat.name}'),
            icon: Icon(q.repeat == Repeat.one ? Icons.repeat_one_rounded : Icons.repeat_rounded),
          ),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          ActionChip(
            avatar: const Icon(Icons.queue_music_rounded, size: 18),
            label: Text(t('music.player.upNext')),
            onPressed: () => showModalBottomSheet<void>(context: context, showDragHandle: true, isScrollControlled: true, builder: (_) => const UpNextSheet()),
          ),
          ActionChip(
            avatar: const Icon(Icons.playlist_add_rounded, size: 18),
            label: Text(t('music.addToPlaylist')),
            onPressed: () => showModalBottomSheet<void>(context: context, showDragHandle: true, isScrollControlled: true, builder: (_) => TrackMenu(track: track)),
          ),
          PopupMenuButton<int>(
            tooltip: t('music.player.sleep'),
            onSelected: (m) => p.setSleep(m == 0 ? null : m),
            itemBuilder: (_) => [
              PopupMenuItem(value: 0, child: Text(t('music.player.sleepOff'))),
              for (final m in const [15, 30, 60]) PopupMenuItem(value: m, child: Text(t('music.player.minutes', {'n': m}))),
            ],
            child: Chip(
              avatar: const Icon(Icons.bedtime_outlined, size: 18),
              label: Text(s.sleepAt == null
                  ? t('music.player.sleep')
                  : t('music.player.sleepLeft', {'n': max(0, s.sleepAt!.difference(DateTime.now()).inMinutes)})),
            ),
          ),
          FilterChip(
            selected: breathe,
            avatar: const Icon(Icons.air_rounded, size: 18),
            label: Text(t('music.player.breathe')),
            onSelected: (v) {
              setState(() => breathe = v);
              if (v && !reduceMotion) {
                _breath.repeat();
              } else {
                _breath.stop();
              }
            },
          ),
        ]),
        const SizedBox(height: 8),
        Text(
          '${t('music.source', {'source': t('music.sources.${track.source}')})}${track.licence != null ? ' · ${track.licence}' : ''}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (track.pageUrl != null)
          Wrap(spacing: 8, children: [
            TextButton(onPressed: () => launchUrl(Uri.parse(track.pageUrl!), mode: LaunchMode.externalApplication), child: Text(t('music.sourceLink'))),
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: track.pageUrl!));
                if (context.mounted) ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(t('music.home.copied'))));
              },
              child: Text(t('music.home.share')),
            ),
          ]),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: () {
          p.stop();
          Navigator.of(context).pop();
        }, child: Text(t('music.player.stop'))),
      ]),
    )),
    ]);
  }
}

/// Play / pause, with a small spinner while the song gets ready.
class PlayPauseButton extends ConsumerWidget {
  const PlayPauseButton({super.key, required this.state, required this.onPressed, this.large = false});
  final PlayerState state;
  final VoidCallback onPressed;
  final bool large;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final label = state.playing ? t('music.player.pause') : t('music.player.play');
    final icon = state.buffering && state.playing
        ? SizedBox(width: large ? 32 : 20, height: large ? 32 : 20, child: const CircularProgressIndicator(strokeWidth: 2.5))
        : Icon(state.playing ? Icons.pause_rounded : Icons.play_arrow_rounded);
    return large
        ? IconButton.filled(onPressed: onPressed, tooltip: label, iconSize: 40, icon: icon)
        : IconButton(onPressed: onPressed, tooltip: label, icon: icon);
  }
}

/// ♡ / ♥ for the playing song (the same list as Favourites), shown at once.
class PlayerHeart extends ConsumerStatefulWidget {
  const PlayerHeart({super.key, required this.track});
  final Track track;
  @override
  ConsumerState<PlayerHeart> createState() => _PlayerHeartState();
}

class _PlayerHeartState extends ConsumerState<PlayerHeart> {
  /// The tap not yet confirmed by a fresh Favourites list.
  final _pending = <String, bool>{};

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final tr = widget.track;
    final favs = ref.watch(musicFavouritesProvider).valueOrNull;
    final on = _pending[tr.id] ?? (favs == null ? tr.favourite : favs.any((f) => f.id == tr.id));
    return IconButton(
      tooltip: on ? t('music.track.unfavourite', {'title': tr.title}) : t('music.track.favourite', {'title': tr.title}),
      icon: Icon(on ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: on ? MpColors.roseText(context) : null),
      onPressed: () async {
        final next = !on;
        setState(() => _pending[tr.id] = next);
        try {
          await ref.read(musicRepoProvider).setFavourite(tr, next);
        } catch (_) {
          if (mounted) setState(() => _pending[tr.id] = !next);
        }
        ref.invalidate(musicFavouritesProvider);
        ref.invalidate(musicPlaylistProvider);
        await ref.read(musicFavouritesProvider.future).catchError((_) => <Track>[]);
        if (mounted) setState(() => _pending.remove(tr.id));
      },
    );
  }
}

/// The songs after this one; a tap plays it.
class UpNextSheet extends ConsumerWidget {
  const UpNextSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final q = ref.watch(musicPlayerProvider.select((s) => s.queue));
    final p = ref.read(musicPlayerProvider.notifier);
    final next = q?.upNext ?? const <Track>[];
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text(t('music.player.upNext'), style: Theme.of(context).textTheme.titleMedium)),
        if (next.isEmpty)
          Padding(padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + sheetBottomInset(context)), child: Text(t('music.player.queueEnd')))
        else
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: next.length,
              itemBuilder: (_, i) => ListTile(
                leading: TrackArt(next[i], size: 40),
                title: Text(next[i].title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(next[i].artist, maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () {
                  p.jump(q!.pos + 1 + i);
                  Navigator.of(context).pop();
                },
              ),
            ),
          ),
      ]),
    );
  }
}
