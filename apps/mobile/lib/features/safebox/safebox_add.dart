import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../journal/voice_recorder.dart' show pauseMusicProvider;
import 'safebox_item.dart' show isSafeboxLink, safeboxLength;
import 'safebox_store.dart';
import 'safebox_sync.dart';

const safeboxKinds = ['photo', 'voice', 'playlist', 'note'];
/// The server takes files up to 4 MB; photos are made smaller when they are picked.
const _maxFile = safeboxMaxUpload;
const _maxRecording = 60;

/// Opens in the nearest navigator: on the tabs it sits below the top bar, so Get Support stays visible and tappable.
/// Dragging it down would close it without asking, so only Cancel, Back and a tap outside close it.
/// What the add / edit sheet returns. [synced]: the server has it too ("Saved to your Safe Box"); otherwise it is safely
/// on this phone and will be sent when the phone is online.
class SafeboxSaved {
  const SafeboxSaved(this.kind, this.synced, {this.entry});
  final String kind;
  final bool synced;
  final SafeboxEntry? entry;
  String get message => synced ? 'safebox.saved' : 'safebox.savedOffline';
}

Future<T?> showSafeboxSheet<T>(BuildContext context, Widget sheet) =>
    showModalBottomSheet<T>(context: context, isScrollControlled: true, useSafeArea: true, enableDrag: false, builder: (_) => sheet);

/// Removes the app's own temporary copy of a picked file. The person's original is elsewhere and is never touched.
Future<void> removeTempCopy(String? path) async {
  if (kIsWeb || path == null) return;
  try {
    final temp = (await getTemporaryDirectory()).path;
    if (path.startsWith(temp) && await File(path).exists()) await File(path).delete();
  } catch (e) {
    debugPrint('MindPulse: a temporary copy could not be removed (${e.runtimeType})');
  }
}

/// The photo picker copies the photo in full into a folder of its own (named with a uuid) and hands over a second,
/// smaller copy. Neither may stay: the Safe Box keeps its own encrypted one.
Future<void> removePickerCopies([Directory? folder]) async {
  if (kIsWeb || (folder == null && !Platform.isAndroid)) return;
  try {
    await for (final f in (folder ?? await getTemporaryDirectory()).list()) {
      final name = f.path.split(Platform.pathSeparator).last;
      if (f is Directory && RegExp(r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$').hasMatch(name)) await f.delete(recursive: true);
      if (f is File && name.startsWith('scaled_')) await f.delete();
    }
  } catch (e) {
    debugPrint('MindPulse: the photo picker\'s copies could not be removed (${e.runtimeType})');
  }
}

/// Add an item (closes with its kind), or change one (closes with the changed item).
class SafeboxSheet extends ConsumerStatefulWidget {
  const SafeboxSheet({super.key, required this.initialKind, this.edit, this.photo});
  final String initialKind;
  final SafeboxEntry? edit;

  /// A photo taken just before Android closed the app to free memory.
  final Uint8List? photo;

  @override
  ConsumerState<SafeboxSheet> createState() => _SafeboxSheetState();
}

class _SafeboxSheetState extends ConsumerState<SafeboxSheet> {
  late String _kind = widget.initialKind;
  late final _title = TextEditingController(text: widget.edit?.title);
  late final _caption = TextEditingController(text: widget.edit?.caption);
  late final _text = TextEditingController(text: widget.edit?.text);
  final _recorder = AudioRecorder();
  late Uint8List? _bytes = widget.photo;
  late String? _mime = widget.photo == null ? null : 'image/jpeg';
  String? _error;
  int? _duration;
  bool _recording = false, _busy = false, _tried = false, _failed = false, _starting = false;
  DateTime? _recStart;
  String? _recPath;
  Timer? _tick;

  bool get _editing => widget.edit != null;

  bool get _dirty => _editing
      ? _title.text != widget.edit!.title || _text.text != (widget.edit!.text ?? '') || _caption.text != (widget.edit!.caption ?? '')
      : _recording || _bytes != null || [_title, _caption, _text].any((c) => c.text.trim().isNotEmpty);

  @override
  void dispose() {
    _tick?.cancel();
    final path = _recPath;
    unawaited(_recorder.dispose().then((_) => removeTempCopy(path)).catchError((Object e) => debugPrint('MindPulse: recorder (${e.runtimeType})')));
    for (final c in [_title, _caption, _text]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _setKind(String k) async {
    if (_recording) await _stop(keep: false);
    if (!mounted) return;
    setState(() {
      _kind = k;
      _bytes = null;
      _mime = null;
      _duration = null;
      _text.clear();
      _error = null;
      _tried = _failed = false;
    });
  }

  void _problem(String key) {
    if (mounted) setState(() => _error = ref.read(tProvider)('safebox.$key'));
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final x = await ImagePicker().pickImage(source: source, maxWidth: 1600, imageQuality: 85);
      if (x == null) return;
      final b = await x.readAsBytes();
      await removeTempCopy(kIsWeb ? null : x.path);
      await removePickerCopies();
      if (b.length > _maxFile) return _problem('tooBig');
      if (b.isEmpty) return _problem('photoFailed');
      if (!mounted) return;
      setState(() {
        _bytes = b;
        _mime = x.mimeType ?? 'image/jpeg';
        _error = null;
      });
    } catch (e) {
      debugPrint('MindPulse: no photo for the Safe Box (${e is PlatformException ? e.code : e.runtimeType})');
      _problem(e is PlatformException && e.code.contains('denied') ? 'cameraBlocked' : 'photoFailed');
    }
  }

  Future<void> _toggleRecord() async {
    if (_starting) return;
    if (_recording) return _stop();
    _starting = true;
    try {
      if (!await _recorder.hasPermission()) {
        if (mounted) setState(() => _error = ref.read(tProvider)('journal.rec.deniedPhone'));
        return;
      }
      ref.read(pauseMusicProvider)();
      final path = kIsWeb ? '' : '${(await getTemporaryDirectory()).path}/sb-rec-${SafeboxEntry.newId()}.m4a';
      await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
      if (!mounted) return;
      setState(() {
        _recPath = path;
        _recording = true;
        _recStart = DateTime.now();
        _bytes = null;
        _duration = null;
        _error = null;
      });
      _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
        if (!mounted) return;
        setState(() {});
        if (DateTime.now().difference(_recStart!).inSeconds >= _maxRecording) unawaited(_stop());
      });
    } catch (e) {
      debugPrint('MindPulse: recording for the Safe Box did not start (${e.runtimeType})');
      _problem('recordFailed');
    } finally {
      _starting = false;
    }
  }

  Future<void> _stop({bool keep = true}) async {
    if (!_recording) return;
    _tick?.cancel();
    _recording = false;
    final secs = DateTime.now().difference(_recStart!).inSeconds.clamp(0, _maxRecording);
    Uint8List? b;
    try {
      final path = await _recorder.stop();
      if (keep && !kIsWeb && path != null) b = await File(path).readAsBytes();
      await removeTempCopy(path);
      _recPath = null;
    } catch (e) {
      debugPrint('MindPulse: the Safe Box recording could not be read (${e.runtimeType})');
    }
    if (!mounted) return;
    setState(() {
      if (!keep) return;
      if (b == null || b.isEmpty) {
        _error = ref.read(tProvider)('safebox.audioFailed');
        return;
      }
      _bytes = b;
      _mime = 'audio/mp4';
      _duration = secs;
    });
  }

  Future<void> _pickAudio() async {
    try {
      final res = await FilePicker.pickFiles(type: FileType.audio, withData: true);
      final f = res?.files.firstOrNull;
      if (f == null) return;
      await removeTempCopy(kIsWeb ? null : f.path);
      if (f.size > _maxFile) return _problem('tooBig');
      if (f.bytes == null || f.bytes!.isEmpty) return _problem('audioFailed');
      if (!mounted) return;
      setState(() {
        _bytes = f.bytes;
        _mime = 'audio/${(f.extension ?? 'mpeg').toLowerCase()}';
        _duration = null;
        _error = null;
      });
    } catch (e) {
      debugPrint('MindPulse: no audio for the Safe Box (${e is PlatformException ? e.code : e.runtimeType})');
      _problem('audioFailed');
    }
  }

  /// "open.spotify.com/…" is a link too.
  String get _link {
    final s = _text.text.trim();
    return s.isEmpty || s.contains('://') ? s : 'https://$s';
  }

  String? _titleProblem(Translate t) => _title.text.trim().isEmpty ? t('safebox.needTitle') : null;
  String? _contentProblem(Translate t) => switch (_kind) {
        'photo' => _editing || _bytes != null ? null : t('safebox.needPhoto'),
        'voice' => _editing || _bytes != null ? null : t('safebox.needVoice'),
        'playlist' => isSafeboxLink(_link) ? null : t('safebox.needLink'),
        _ => _text.text.trim().isNotEmpty ? null : t('safebox.needNote'),
      };

  Future<void> _save() async {
    if (_busy) return;
    final t = ref.read(tProvider);
    if (_recording) await _stop();
    if (!mounted || _busy) return;
    if (_titleProblem(t) != null || _contentProblem(t) != null) return setState(() => _tried = true);
    setState(() {
      _busy = true;
      _failed = false;
      _error = null;
    });
    String? orNull(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final text = _kind == 'playlist' ? _link : orNull(_text);
    final Object done;
    try {
      if (_editing) {
        final e = widget.edit!;
        final changed = SafeboxEntry(
          id: e.id, kind: e.kind, title: _title.text.trim(), createdAt: e.createdAt, caption: orNull(_caption), text: text,
          bytes: e.bytes, mime: e.mime, durationSec: e.durationSec, hasContent: e.hasContent,
        );
        final sync = ref.read(safeboxSyncProvider);
        await ref.read(safeboxStoreProvider).update(changed);
        done = SafeboxSaved(changed.kind, await sync.confirm(changed.id), entry: changed);
      } else {
        final synced = await saveToSafebox(
          ref,
          SafeboxEntry(
            id: SafeboxEntry.newId(), kind: _kind, title: _title.text.trim(), createdAt: DateTime.now(),
            caption: orNull(_caption), text: text, bytes: _bytes, mime: _mime, durationSec: _duration,
          ),
        );
        done = SafeboxSaved(_kind, synced);
      }
    } catch (e) {
      debugPrint('MindPulse: a Safe Box item could not be saved (${e is FileSystemException ? 'file error ${e.osError?.errorCode}' : e.runtimeType})');
      if (!mounted) return;
      return setState(() {
        _busy = false;
        _failed = true;
        _error = t(e is FileSystemException && e.osError?.errorCode == 28 ? 'safebox.noSpace' : 'safebox.saveFailed');
      });
    }
    if (mounted) Navigator.pop(context, done);
  }

  Future<void> _leave() async {
    if (_busy) return;
    final t = ref.read(tProvider);
    if (_dirty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(t('safebox.discard')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, true), child: Text(t('safebox.discardYes'))),
            FilledButton(onPressed: () => Navigator.pop(c, false), child: Text(t('safebox.keepEditing'))),
          ],
        ),
      );
      if (ok != true) return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    void changed(String _) => setState(() {});
    final contentProblem = _tried ? _contentProblem(t) : null;
    final elapsed = _recording ? DateTime.now().difference(_recStart!).inSeconds.clamp(0, _maxRecording) : _duration;
    final needed = [
      if (contentProblem != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Semantics(liveRegion: true, child: Text(contentProblem, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ),
    ];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + sheetBottomInset(context)),
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(t(_editing ? 'safebox.editTitle' : 'safebox.addTitle'), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (!_editing) ...[
              Text(t('safebox.kind')),
              const SizedBox(height: 6),
              Wrap(spacing: 8, children: [
                for (final k in safeboxKinds) ChoiceChip(label: Text(t('safebox.kinds.$k')), selected: _kind == k, showCheckmark: false, onSelected: _busy ? null : (_) => _setKind(k)),
              ]),
              const SizedBox(height: 14),
            ],
            TextField(
              controller: _title, enabled: !_busy, maxLength: 120, onChanged: changed,
              decoration: InputDecoration(labelText: t('safebox.itemTitle'), hintText: t('safebox.titlePlaceholder'), errorText: _tried ? _titleProblem(t) : null),
            ),
            if (_kind == 'photo' && !_editing) ...[
              Row(children: [
                Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : () => _pickPhoto(ImageSource.gallery), icon: const Icon(Icons.photo_library_outlined), label: Text(t('safebox.photo')))),
                if (!kIsWeb) ...[
                  const SizedBox(width: 8),
                  IconButton.outlined(tooltip: t('safebox.camera'), onPressed: _busy ? null : () => _pickPhoto(ImageSource.camera), icon: const Icon(Icons.photo_camera_outlined)),
                ],
              ]),
              ...needed,
              if (_bytes != null)
                Padding(padding: const EdgeInsets.only(top: 10), child: ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.memory(_bytes!, height: 140, fit: BoxFit.cover, cacheHeight: 420))),
            ],
            if (_kind == 'voice') ...[
              if (!_editing) ...[
                Row(children: [
                  FilledButton.tonalIcon(
                    onPressed: _busy ? null : _toggleRecord,
                    icon: Icon(_recording ? Icons.stop_rounded : Icons.fiber_manual_record_rounded, color: MpColors.rose),
                    label: Text(_recording ? t('safebox.stop') : t('safebox.record')),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(elapsed != null ? safeboxLength(elapsed) : t('safebox.maxLength'))),
                  if (_bytes != null && !_recording) const Icon(Icons.check_circle, color: MpColors.sage),
                ]),
                ...needed,
                TextButton(onPressed: _busy || _recording ? null : _pickAudio, child: Text(t('safebox.orUpload'))),
              ],
              TextField(controller: _caption, enabled: !_busy, maxLength: 140, onChanged: changed, decoration: InputDecoration(labelText: t('safebox.caption'), hintText: t('safebox.captionPlaceholder'))),
            ],
            if (_kind == 'playlist')
              TextField(
                controller: _text, enabled: !_busy, keyboardType: TextInputType.url, onChanged: changed,
                decoration: InputDecoration(labelText: t('safebox.link'), hintText: t('safebox.linkPlaceholder'), errorText: contentProblem, errorMaxLines: 2),
              ),
            if (_kind == 'note')
              TextField(
                controller: _text, enabled: !_busy, minLines: 3, maxLines: 6, maxLength: 2000, onChanged: changed,
                decoration: InputDecoration(labelText: t('safebox.note'), hintText: t('safebox.notePlaceholder'), errorText: contentProblem),
              ),
            if (_error != null) ...[const SizedBox(height: 8), ErrorBanner(_error!)],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: Text(_busy ? t('common.saving') : _failed ? t('safebox.tryAgain') : t(_editing ? 'safebox.saveChanges' : 'safebox.save')),
            ),
            TextButton(onPressed: _busy ? null : _leave, child: Text(t('common.cancel'))),
          ]),
        ),
      ),
    );
  }
}
