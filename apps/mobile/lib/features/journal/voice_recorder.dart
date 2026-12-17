import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:record/record.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../games/games_api.dart' show newClientId;
import '../music/player.dart' show musicPlayerProvider;
import 'voice_queue.dart';

/// Records the voice note: AAC-LC in .m4a, mono, 44.1 kHz, ~96 kbps, with the voice left natural.
abstract class VoiceRecorderBackend {
  /// Asks for the microphone if needed; false when the patient said no.
  Future<bool> hasPermission();
  Future<void> start(String path);
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
  Future<void> cancel();

  /// The microphone level, 0–1, about ten times a second.
  Stream<double> get levels;
  void dispose();
}

class RecordPackageBackend implements VoiceRecorderBackend {
  final _r = AudioRecorder();

  @override
  Future<bool> hasPermission() => _r.hasPermission();
  @override
  Future<void> start(String path) => _r.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          sampleRate: 44100,
          bitRate: 96000,
          numChannels: 1,
          autoGain: false,
          echoCancel: false,
          noiseSuppress: false,
        ),
        path: path,
      );
  @override
  Future<void> pause() => _r.pause();
  @override
  Future<void> resume() => _r.resume();
  @override
  Future<void> stop() async => _r.stop();
  @override
  Future<void> cancel() => _r.cancel();
  @override
  Stream<double> get levels => _r.onAmplitudeChanged(const Duration(milliseconds: 100)).map((a) => ((a.current + 50) / 50).clamp(0.0, 1.0));
  @override
  void dispose() => unawaited(_r.dispose());
}

/// Plays a file kept on the phone (the review step, and notes waiting to upload).
abstract class LocalPlayer {
  Stream<bool> get playing;
  Stream<Duration> get position;
  Future<void> play(String path);
  Future<void> pause();
  void dispose();
}

class AudioplayersLocalPlayer implements LocalPlayer {
  final _p = AudioPlayer();
  @override
  Stream<bool> get playing => _p.onPlayerStateChanged.map((s) => s == PlayerState.playing);
  @override
  Stream<Duration> get position => _p.onPositionChanged;
  @override
  Future<void> play(String path) => _p.play(DeviceFileSource(path));
  @override
  Future<void> pause() => _p.pause();
  @override
  void dispose() => unawaited(_p.dispose());
}

/// What the journal records and plays with (tests swap in fakes).
class VoiceDeps {
  const VoiceDeps({required this.recorder, required this.player, required this.pauseMusic});
  final VoiceRecorderBackend Function() recorder;
  final LocalPlayer Function() player;
  final void Function(Ref ref) pauseMusic;
}

final voiceDepsProvider = Provider<VoiceDeps>((ref) => VoiceDeps(
      recorder: RecordPackageBackend.new,
      player: AudioplayersLocalPlayer.new,
      pauseMusic: (ref) {
        // The microphone would pick music up; it resumes only if the patient chooses.
        if (ref.exists(musicPlayerProvider) && ref.read(musicPlayerProvider).playing) unawaited(ref.read(musicPlayerProvider.notifier).pause());
      },
    ));

final pauseMusicProvider = Provider<void Function()>((ref) => () => ref.read(voiceDepsProvider).pauseMusic(ref));

/// The longest voice note, from the server (VOICE_JOURNAL_MAX_SECONDS), so it can change without an app release.
final journalMaxSecondsProvider = FutureProvider<int>((ref) async {
  try {
    return (await ref.read(apiProvider).journal.getJournalSettings())?.maxSeconds ?? 60;
  } catch (_) {
    return 60;
  }
});

const moodFaces = ['😢', '😕', '😐', '🙂', '😊'];

String mmss(int ms) {
  final s = (ms ~/ 1000).clamp(0, 1 << 30);
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

const _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _monthsBn = ['জানু', 'ফেব্রু', 'মার্চ', 'এপ্রি', 'মে', 'জুন', 'জুলা', 'আগ', 'সেপ্টে', 'অক্টো', 'নভে', 'ডিসে'];
String _bnDigits(String s) => s.replaceAllMapped(RegExp('[0-9]'), (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m[0]!)]);

/// "16 Dec, 4:55 PM" in the patient's language and the phone's time zone, for "Voice note · …".
String noteWhen(BuildContext context, DateTime d, String lang) {
  final l = d.toLocal();
  final time = MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(l));
  if (lang == 'bn') return '${_bnDigits('${l.day}')} ${_monthsBn[l.month - 1]}, ${_bnDigits(time)}';
  return '${l.day} ${_monthsEn[l.month - 1]}, $time';
}

/// The five mood faces (1 lowest – 5).
class MoodFaces extends ConsumerWidget {
  const MoodFaces({super.key, required this.value, required this.onChanged});
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    return Wrap(spacing: 8, children: [
      for (var i = 1; i <= 5; i++)
        Semantics(
          inMutuallyExclusiveGroup: true,
          checked: value == i,
          button: true,
          label: t('journal.faces.$i'),
          excludeSemantics: true,
          child: InkResponse(
            onTap: () => onChanged(value == i ? null : i),
            radius: 28,
            child: Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value == i ? MpColors.sageLight : Theme.of(context).colorScheme.surfaceContainerHighest,
                border: value == i ? Border.all(color: MpColors.sage, width: 2) : null,
              ),
              child: Text(moodFaces[i - 1], style: const TextStyle(fontSize: 26)),
            ),
          ),
        ),
    ]);
  }
}

/// "Get support now": always in reach on the recording and review screens.
class GetSupportNowButton extends ConsumerWidget {
  const GetSupportNowButton({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => OutlinedButton.icon(
        style: OutlinedButton.styleFrom(foregroundColor: MpColors.roseText(context), minimumSize: const Size(48, 48)),
        onPressed: () => context.push('/support'),
        icon: const Icon(Icons.favorite_border),
        label: Text(ref.watch(tProvider)('nav.support')),
      );
}

enum _Stage { idle, recording, paused, review }

enum _Save { idle, saving, saved, local }

/// Journal → Voice: record, listen back, then save, record again or discard. The file is kept on the phone the
/// moment Save is pressed; "Saved" is shown only once the server confirms it.
class VoiceRecorderPanel extends ConsumerStatefulWidget {
  const VoiceRecorderPanel({super.key, required this.onWriteInstead, required this.onSaved});
  final VoidCallback onWriteInstead;

  /// The server's answer (with any support event), or null when the note is waiting on the phone.
  final void Function(Map<String, dynamic>? body) onSaved;

  @override
  ConsumerState<VoiceRecorderPanel> createState() => _VoiceRecorderPanelState();
}

class _VoiceRecorderPanelState extends ConsumerState<VoiceRecorderPanel> {
  late final VoiceRecorderBackend _rec = ref.read(voiceDepsProvider).recorder();
  late final LocalPlayer _player = ref.read(voiceDepsProvider).player();
  late final VoiceNoteStore _store = ref.read(voiceNoteStoreProvider);
  final _title = TextEditingController();
  final _watch = clock.stopwatch(); // fast-forwards in widget tests
  final _levels = <double>[];
  final _bars = <double>[];
  StreamSubscription<double>? _levelSub;
  final _playerSubs = <StreamSubscription<Object>>[];
  Timer? _tick;
  _Stage _stage = _Stage.idle;
  _Save _save = _Save.idle;
  String? _path, _error;
  DateTime? _recordedAt;
  int _durationMs = 0, _elapsedMs = 0;
  double _loudest = 0;
  bool _quiet = false, _hitLimit = false, _playing = false, _starting = false;
  Duration _pos = Duration.zero;
  int? _mood;

  int get _maxMs => (ref.read(journalMaxSecondsProvider).valueOrNull ?? 60) * 1000;

  @override
  void initState() {
    super.initState();
    _store; // read now: dispose() may need it after ref is gone
    _playerSubs
      ..add(_player.playing.listen((p) => mounted ? setState(() => _playing = p) : null))
      ..add(_player.position.listen((p) => mounted ? setState(() => _pos = p) : null));
  }

  @override
  void dispose() {
    _tick?.cancel();
    _levelSub?.cancel();
    for (final s in _playerSubs) {
      s.cancel();
    }
    if (_stage == _Stage.recording || _stage == _Stage.paused) unawaited(_rec.cancel());
    if (_stage == _Stage.review && _save != _Save.saving && _path != null) unawaited(_store.discardFile(_path!));
    _rec.dispose();
    _player.dispose();
    _title.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final t = ref.read(tProvider);
    if (_starting) return;
    setState(() {
      _starting = true;
      _error = null;
      _save = _Save.idle;
    });
    try {
      if (!await _rec.hasPermission()) {
        setState(() => _error = t('journal.rec.deniedPhone'));
        return;
      }
      ref.read(pauseMusicProvider)();
      await _player.pause();
      if (_path != null) await _store.discardFile(_path!); // Record again
      final path = await _store.newRecordingPath(newClientId());
      await _rec.start(path);
      _levels.clear();
      _bars.clear();
      _loudest = 0;
      _watch
        ..reset()
        ..start();
      _levelSub = _rec.levels.listen((l) {
        if (_stage != _Stage.recording) return;
        _levels.add(l);
        _loudest = l > _loudest ? l : _loudest;
        setState(() {
          _bars.add(l);
          if (_bars.length > 40) _bars.removeAt(0);
        });
      });
      _tick = Timer.periodic(const Duration(milliseconds: 200), (_) {
        final ms = _watch.elapsedMilliseconds;
        setState(() {
          _elapsedMs = ms;
          if (ms >= 3000) _quiet = _loudest < 0.08;
        });
        if (ms >= _maxMs) {
          _hitLimit = true;
          unawaited(_stop());
        }
      });
      setState(() {
        _path = path;
        _recordedAt = DateTime.now();
        _stage = _Stage.recording;
        _hitLimit = false;
        _quiet = false;
        _elapsedMs = 0;
        _title.clear();
        _mood = null;
      });
    } catch (e) {
      debugPrint('MindPulse: recording did not start (${e.runtimeType})');
      if (mounted) setState(() => _error = t('journal.rec.failed'));
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _pause() async {
    await _rec.pause();
    _watch.stop();
    if (mounted) setState(() => _stage = _Stage.paused);
  }

  Future<void> _resume() async {
    await _rec.resume();
    _watch.start();
    if (mounted) setState(() => _stage = _Stage.recording);
  }

  Future<void> _stop() async {
    if (_stage != _Stage.recording && _stage != _Stage.paused) return;
    _tick?.cancel();
    unawaited(_levelSub?.cancel());
    _levelSub = null;
    _watch.stop();
    await _rec.stop();
    if (!mounted) return;
    setState(() {
      _durationMs = _watch.elapsedMilliseconds.clamp(0, _maxMs);
      _elapsedMs = _durationMs;
      _stage = _Stage.review;
      _pos = Duration.zero;
    });
  }

  Future<void> _cancel() async {
    final t = ref.read(tProvider);
    if (_watch.elapsedMilliseconds > 3000) {
      final ok = await _confirm(t('journal.rec.cancelConfirm'), t('journal.rec.keep'), t('journal.review.discard'));
      if (ok != true) return;
    }
    _tick?.cancel();
    unawaited(_levelSub?.cancel());
    _levelSub = null;
    _watch.stop();
    await _rec.cancel();
    if (_path != null) await _store.discardFile(_path!);
    if (mounted) {
      setState(() {
        _stage = _Stage.idle;
        _path = null;
        _elapsedMs = 0;
      });
    }
  }

  Future<void> _discard() async {
    final t = ref.read(tProvider);
    final ok = await _confirm(t('journal.review.discardConfirm'), t('common.cancel'), t('journal.review.discard'));
    if (ok != true) return;
    await _player.pause();
    if (_path != null) await _store.discardFile(_path!);
    if (mounted) {
      setState(() {
        _stage = _Stage.idle;
        _path = null;
      });
    }
  }

  Future<bool?> _confirm(String text, String no, String yes) => showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(text),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(no)),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(yes)),
          ],
        ),
      );

  Future<void> _doSave() async {
    final t = ref.read(tProvider);
    final me = ref.read(sessionProvider).valueOrNull;
    final path = _path;
    if (me == null || path == null) return;
    setState(() {
      _save = _Save.saving;
      _error = null;
    });
    await _player.pause();
    final store = _store;
    final api = ref.read(apiProvider);
    final id = path.split(Platform.pathSeparator).last.split('/').last.replaceAll('.m4a', '');
    final UploadOutcome out;
    try {
      final note = PendingVoiceNote(
        clientEntryId: id,
        userId: me.id,
        path: path,
        durationMs: _durationMs,
        recordedAt: _recordedAt ?? DateTime.now(),
        sha256: await sha256Hex(await store.readBytes(path)),
        title: _title.text.trim().isEmpty ? null : _title.text.trim(),
        mood: _mood,
        waveform: downsamplePeaks(_levels),
      );
      await store.save(note); // safe on the phone before anything else
      out = await uploadNote(api, store, note).catchError((Object e) {
        debugPrint('MindPulse: a voice note is still waiting (${e.runtimeType})');
        return StillWaiting() as UploadOutcome; // it is on the phone already
      });
    } catch (e) {
      // The phone couldn't keep it (its storage is full, say). The recording is still here to save again.
      debugPrint('MindPulse: a voice note could not be kept (${e.runtimeType})');
      if (mounted) {
        setState(() {
          _save = _Save.idle;
          _error = t('journal.rec.saveFailed');
        });
      }
      return;
    }
    if (!mounted) return;
    switch (out) {
      case Uploaded(:final body):
        setState(() {
          _save = _Save.saved;
          _stage = _Stage.idle;
          _path = null;
        });
        widget.onSaved(body);
      case StillWaiting():
        setState(() {
          _save = _Save.local;
          _stage = _Stage.idle;
          _path = null;
        });
        widget.onSaved(null);
      case Refused(:final message):
        // It can never upload (the server said why); it stays in the waiting list for the patient to discard.
        setState(() {
          _save = _Save.idle;
          _error = message.isEmpty ? t('common.error') : message;
          _path = null;
          _stage = _Stage.idle;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    ref.watch(journalMaxSecondsProvider);
    final text = Theme.of(context).textTheme;
    final recording = _stage == _Stage.recording || _stage == _Stage.paused;
    final remaining = _maxMs - _elapsedMs;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(t('journal.rec.privacy'), textAlign: TextAlign.center, style: text.bodySmall),
      const SizedBox(height: 12),
      if (_stage == _Stage.idle) ...[
        Text(t('journal.rec.why'), textAlign: TextAlign.center),
        const SizedBox(height: 16),
        Center(
          child: Semantics(
            button: true,
            label: t('journal.rec.start'),
            excludeSemantics: true,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _starting ? null : _start,
              child: Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(shape: BoxShape.circle, color: MpColors.sage, boxShadow: [BoxShadow(color: MpColors.sage.withValues(alpha: 0.2), spreadRadius: 10)]),
                child: const Icon(Icons.mic_rounded, color: Colors.white, size: 44),
              ),
            ),
          ),
        ),
      ],
      if (recording) ...[
        Semantics(
          liveRegion: true,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(_stage == _Stage.recording ? Icons.fiber_manual_record : Icons.pause, color: _stage == _Stage.recording ? MpColors.rose : null, size: 18),
            const SizedBox(width: 6),
            Text(_stage == _Stage.recording ? t('journal.rec.recording') : t('journal.rec.paused'), style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
        ),
        const SizedBox(height: 12),
        ExcludeSemantics(
          child: SizedBox(
            height: 48,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < 40; i++)
                Container(
                  width: 4,
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  height: 6 + 42 * (i - (40 - _bars.length) >= 0 ? _bars[i - (40 - _bars.length)] : 0),
                  decoration: BoxDecoration(color: MpColors.sage, borderRadius: BorderRadius.circular(2)),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: '${t('journal.rec.elapsed')} ${mmss(_elapsedMs)}',
          excludeSemantics: true,
          child: Text('${mmss(_elapsedMs)} / ${mmss(_maxMs)}', textAlign: TextAlign.center, style: text.headlineSmall),
        ),
        const SizedBox(height: 12),
        Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
          if (_stage == _Stage.recording)
            OutlinedButton.icon(onPressed: _pause, icon: const Icon(Icons.pause), label: Text(t('journal.rec.pause')))
          else
            OutlinedButton.icon(onPressed: _resume, icon: const Icon(Icons.fiber_manual_record), label: Text(t('journal.rec.resume'))),
          FilledButton.icon(onPressed: _stop, icon: const Icon(Icons.stop_rounded), label: Text(t('journal.rec.stop'))),
          TextButton(onPressed: _cancel, child: Text(t('journal.rec.cancel'))),
        ]),
        if (remaining <= 10000 && remaining > 0) Padding(padding: const EdgeInsets.only(top: 8), child: Text(t('journal.rec.nearLimit'), textAlign: TextAlign.center)),
        if (_quiet) Padding(padding: const EdgeInsets.only(top: 8), child: Text(t('journal.rec.quiet'), textAlign: TextAlign.center)),
      ],
      if (_stage == _Stage.review) ...[
        Text(t('journal.review.heading'), style: text.titleMedium),
        if (_hitLimit) Padding(padding: const EdgeInsets.only(top: 6), child: Text(t('journal.rec.limitReached', {'seconds': '${_maxMs ~/ 1000}'}))),
        const SizedBox(height: 8),
        Row(children: [
          IconButton.filledTonal(
            iconSize: 32,
            tooltip: _playing ? t('music.player.pause') : t('music.player.play'),
            onPressed: () => _playing ? _player.pause() : _player.play(_path!),
            icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
          ),
          const SizedBox(width: 12),
          Expanded(child: LinearProgressIndicator(value: _durationMs == 0 ? 0 : (_pos.inMilliseconds / _durationMs).clamp(0.0, 1.0), semanticsLabel: t('journal.review.player'))),
          const SizedBox(width: 12),
          Text(mmss(_durationMs)),
        ]),
        const SizedBox(height: 12),
        TextField(
          controller: _title,
          maxLength: 80,
          decoration: InputDecoration(labelText: t('journal.review.title'), hintText: t('journal.review.defaultTitle', {'when': noteWhen(context, _recordedAt ?? DateTime.now(), lang)})),
        ),
        Text(t('journal.review.mood'), style: text.bodyMedium),
        const SizedBox(height: 8),
        MoodFaces(value: _mood, onChanged: (v) => setState(() => _mood = v)),
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton(onPressed: _save == _Save.saving ? null : _doSave, child: Text(_save == _Save.saving ? t('journal.saveState.saving') : t('journal.review.save'))),
          OutlinedButton(onPressed: _save == _Save.saving ? null : _start, child: Text(t('journal.review.again'))),
          TextButton(onPressed: _save == _Save.saving ? null : _discard, child: Text(t('journal.review.discard'))),
        ]),
      ],
      if (_error != null) ...[
        const SizedBox(height: 12),
        ErrorBanner(_error!),
        Align(child: TextButton(onPressed: widget.onWriteInstead, child: Text(t('journal.rec.writeInstead')))),
      ],
      if (_save == _Save.saved)
        Semantics(
          liveRegion: true,
          child: Card(
            margin: const EdgeInsets.only(top: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('journal.saveState.saved'), style: const TextStyle(fontWeight: FontWeight.w700, color: MpColors.sage)),
                Text(t('journal.saveState.warm')),
              ]),
            ),
          ),
        ),
      if (_save == _Save.local)
        Semantics(liveRegion: true, child: Padding(padding: const EdgeInsets.only(top: 12), child: Text(t('journal.saveState.local'), textAlign: TextAlign.center))),
      const SizedBox(height: 16),
      const Center(child: GetSupportNowButton()),
    ]);
  }
}
