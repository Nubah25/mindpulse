import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mindpulse_api/api.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'safebox_store.dart';

final safeboxItemsProvider = FutureProvider.autoDispose<List<SafeboxEntry>>((ref) => ref.read(safeboxStoreProvider).list());

const _kinds = ['photo', 'voice', 'playlist', 'note'];
const _maxFile = 15 * 1024 * 1024;
const _tileColors = [[Color(0xFFB9D7CE), MpColors.sage], [Color(0xFFE8DFCF), Color(0xFF649F90)], [Color(0xFFFAE1DE), Color(0xFFC4564B)]];

/// The patient's private Safe Box (spec §7.5): stored encrypted on this phone, works offline.
class SafeBoxScreen extends ConsumerStatefulWidget {
  const SafeBoxScreen({super.key});

  @override
  ConsumerState<SafeBoxScreen> createState() => _SafeBoxScreenState();
}

class _SafeBoxScreenState extends ConsumerState<SafeBoxScreen> {
  String _tab = 'photo';

  Future<void> _remove(SafeboxEntry e) async {
    final t = ref.read(tProvider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text('${t('safebox.remove')}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('common.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('common.delete'))),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(safeboxStoreProvider).delete(e.id);
    try {
      final api = ref.read(apiProvider).safebox;
      final meta = (await api.listSafeboxMeta()) ?? const <SafeboxItem>[];
      for (final m in meta.where((m) => m.localItemId == e.id)) {
        await api.deleteSafeboxMeta(m.id);
      }
    } catch (_) {} // offline is fine — the item itself is already gone from the phone
    ref.invalidate(safeboxItemsProvider);
  }

  Future<void> _add() async {
    final saved = await showModalBottomSheet<String>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => _AddSheet(initialKind: _tab));
    if (saved != null) {
      setState(() => _tab = saved);
      ref.invalidate(safeboxItemsProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final items = ref.watch(safeboxItemsProvider);
    return Scaffold(
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 100), children: [
        Row(children: [
          Flexible(child: Text(t('safebox.title'), style: Theme.of(context).textTheme.headlineSmall)),
          const SizedBox(width: 8),
          const Icon(Icons.lock_rounded, size: 20, color: MpColors.sage),
        ]),
        const SizedBox(height: 4),
        Text(t('safebox.subtitle')),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final k in _kinds)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: Text(t('safebox.tabs.$k')), selected: _tab == k, showCheckmark: false, onSelected: (_) => setState(() => _tab = k)),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        ...items.when(
          loading: () => const [Center(child: CircularProgressIndicator())],
          error: (e, _) => [ErrorBanner(friendlyError(e, t('common.error')))],
          data: (all) {
            final shown = all.where((e) => e.kind == _tab).toList();
            if (_tab == 'photo') {
              return [
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: [
                    for (var i = 0; i < shown.length; i++) _PhotoTile(entry: shown[i], colors: _tileColors[i % _tileColors.length], onRemove: () => _remove(shown[i])),
                    Semantics(
                      button: true,
                      label: t('safebox.addTitle'),
                      child: InkWell(
                        onTap: _add,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: MpColors.sageLight, width: 2), color: const Color(0xFFF9F8FD)),
                          child: const Icon(Icons.add_rounded, size: 36, color: MpColors.sage),
                        ),
                      ),
                    ),
                  ],
                ),
              ];
            }
            return [
              if (shown.isEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(t('safebox.empty'))),
              for (final e in shown) _ItemRow(entry: e, onRemove: () => _remove(e)),
            ];
          },
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _add, child: Text(t('safebox.add'))),
      ]),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.entry, required this.colors, required this.onRemove});
  final SafeboxEntry entry;
  final List<Color> colors;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(fit: StackFit.expand, children: [
        DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors))),
        if (entry.bytes != null) Image.memory(entry.bytes!, fit: BoxFit.cover, semanticLabel: entry.title),
        Positioned(
          left: 0, right: 0, bottom: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 24, 10, 10),
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0x99000000), Color(0x00000000)])),
            child: Text(entry.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ),
        Positioned(
          right: 4, top: 4,
          child: Builder(builder: (context) => IconButton.filledTonal(tooltip: MaterialLocalizations.of(context).deleteButtonTooltip, onPressed: onRemove, icon: const Icon(Icons.close, size: 18))),
        ),
      ]),
    );
  }
}

class _ItemRow extends ConsumerStatefulWidget {
  const _ItemRow({required this.entry, required this.onRemove});
  final SafeboxEntry entry;
  final VoidCallback onRemove;

  @override
  ConsumerState<_ItemRow> createState() => _ItemRowState();
}

class _ItemRowState extends ConsumerState<_ItemRow> {
  AudioPlayer? _player;
  bool _playing = false;

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    final e = widget.entry;
    if (e.bytes == null) return;
    if (_playing) {
      await _player?.pause();
      return setState(() => _playing = false);
    }
    _player ??= AudioPlayer()..onPlayerComplete.listen((_) => mounted ? setState(() => _playing = false) : null);
    if (kIsWeb) {
      await _player!.play(BytesSource(e.bytes!, mimeType: e.mime));
    } else {
      // Decrypted only into the app's private temp folder while playing.
      final f = File('${(await getTemporaryDirectory()).path}/sb-${e.id}');
      if (!await f.exists()) await f.writeAsBytes(e.bytes!, flush: true);
      await _player!.play(DeviceFileSource(f.path, mimeType: e.mime));
    }
    setState(() => _playing = true);
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final e = widget.entry;
    final icon = switch (e.kind) { 'voice' => Icons.headphones_rounded, 'playlist' => Icons.queue_music_rounded, _ => Icons.sticky_note_2_outlined };
    final dur = e.durationSec == null ? null : '${e.durationSec! ~/ 60}:${(e.durationSec! % 60).toString().padLeft(2, '0')}';
    final sub = switch (e.kind) {
      'voice' => [if (e.caption != null) '“${e.caption}”', if (dur != null) dur].join(' · '),
      'note' => e.text ?? '',
      _ => e.caption ?? e.text ?? '',
    };
    final isLink = e.kind == 'playlist' && (e.text ?? '').startsWith(RegExp(r'https?://'));
    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: MpColors.sageLight, child: Icon(icon, color: MpColors.sage)),
        title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: sub.isEmpty ? null : Text(sub, maxLines: e.kind == 'note' ? 6 : 1, overflow: TextOverflow.ellipsis),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (e.kind == 'voice' && e.bytes != null)
            IconButton(tooltip: _playing ? t('safebox.pause') : t('safebox.play'), onPressed: _play, icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: MpColors.sage)),
          if (isLink)
            IconButton(tooltip: t('safebox.open'), onPressed: () => launchUrl(Uri.parse(e.text!), mode: LaunchMode.externalApplication), icon: const Icon(Icons.open_in_new_rounded, color: MpColors.sage)),
          IconButton(tooltip: t('safebox.remove'), onPressed: widget.onRemove, icon: const Icon(Icons.close)),
        ]),
      ),
    );
  }
}

class _AddSheet extends ConsumerStatefulWidget {
  const _AddSheet({required this.initialKind});
  final String initialKind;

  @override
  ConsumerState<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends ConsumerState<_AddSheet> {
  late String _kind = widget.initialKind;
  final _title = TextEditingController();
  final _caption = TextEditingController();
  final _text = TextEditingController();
  final _recorder = AudioRecorder();
  Uint8List? _bytes;
  String? _mime, _error;
  int? _duration;
  bool _recording = false, _busy = false;
  DateTime? _recStart;

  @override
  void dispose() {
    _recorder.dispose();
    for (final c in [_title, _caption, _text]) {
      c.dispose();
    }
    super.dispose();
  }

  void _setKind(String k) => setState(() {
        _kind = k;
        _bytes = null;
        _mime = null;
        _duration = null;
        _text.clear();
        _error = null;
      });

  Future<void> _pickPhoto(ImageSource source) async {
    final x = await ImagePicker().pickImage(source: source, maxWidth: 1600, imageQuality: 85);
    if (x == null) return;
    final b = await x.readAsBytes();
    if (b.length > _maxFile) return setState(() => _error = ref.read(tProvider)('safebox.tooBig'));
    setState(() {
      _bytes = b;
      _mime = x.mimeType ?? 'image/jpeg';
    });
  }

  Future<void> _toggleRecord() async {
    final t = ref.read(tProvider);
    if (_recording) {
      final path = await _recorder.stop();
      final secs = DateTime.now().difference(_recStart!).inSeconds;
      if (path == null) return setState(() => _recording = false);
      final b = kIsWeb ? null : await File(path).readAsBytes();
      if (!kIsWeb) await File(path).delete();
      return setState(() {
        _recording = false;
        _bytes = b;
        _mime = 'audio/mp4';
        _duration = secs;
      });
    }
    if (!await _recorder.hasPermission()) return setState(() => _error = t('journal.micBlocked'));
    final path = kIsWeb ? '' : '${(await getTemporaryDirectory()).path}/sb-rec-${SafeboxEntry.newId()}.m4a';
    await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
    setState(() {
      _recording = true;
      _recStart = DateTime.now();
      _error = null;
    });
  }

  Future<void> _pickAudio() async {
    final res = await FilePicker.pickFiles(type: FileType.audio, withData: true);
    final f = res?.files.firstOrNull;
    if (f == null || f.bytes == null) return;
    if (f.size > _maxFile) return setState(() => _error = ref.read(tProvider)('safebox.tooBig'));
    setState(() {
      _bytes = f.bytes;
      _mime = 'audio/${(f.extension ?? 'mpeg').toLowerCase()}';
    });
  }

  bool get _ready {
    if (_title.text.trim().isEmpty || _recording) return false;
    return _kind == 'photo' || _kind == 'voice' ? _bytes != null : _text.text.trim().isNotEmpty;
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final id = SafeboxEntry.newId();
    await ref.read(safeboxStoreProvider).put(SafeboxEntry(
          id: id, kind: _kind, title: _title.text.trim(), createdAt: DateTime.now(),
          caption: _caption.text.trim().isEmpty ? null : _caption.text.trim(),
          text: _text.text.trim().isEmpty ? null : _text.text.trim(),
          bytes: _bytes, mime: _mime, durationSec: _duration,
        ));
    // Only the title and kind go to the server — never the item. Offline is fine.
    try {
      await ref.read(apiProvider).safebox.createSafeboxMeta(SafeboxItemInput(localItemId: id, kind: SafeboxItemInputKindEnum.fromJson(_kind)!, title: _title.text.trim()));
    } catch (_) {}
    if (mounted) Navigator.pop(context, _kind);
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t('safebox.addTitle'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Text(t('safebox.kind')),
          const SizedBox(height: 6),
          Wrap(spacing: 8, children: [
            for (final k in _kinds) ChoiceChip(label: Text(t('safebox.kinds.$k')), selected: _kind == k, showCheckmark: false, onSelected: (_) => _setKind(k)),
          ]),
          const SizedBox(height: 14),
          TextField(controller: _title, maxLength: 120, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: t('safebox.itemTitle'), hintText: t('safebox.titlePlaceholder'))),
          if (_kind == 'photo') ...[
            Row(children: [
              Expanded(child: OutlinedButton.icon(onPressed: () => _pickPhoto(ImageSource.gallery), icon: const Icon(Icons.photo_library_outlined), label: Text(t('safebox.photo')))),
              if (!kIsWeb) ...[
                const SizedBox(width: 8),
                IconButton.outlined(tooltip: 'Camera', onPressed: () => _pickPhoto(ImageSource.camera), icon: const Icon(Icons.photo_camera_outlined)),
              ],
            ]),
            if (_bytes != null) Padding(padding: const EdgeInsets.only(top: 10), child: ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.memory(_bytes!, height: 140, fit: BoxFit.cover))),
          ],
          if (_kind == 'voice') ...[
            Row(children: [
              FilledButton.tonalIcon(onPressed: _toggleRecord, icon: Icon(_recording ? Icons.stop_rounded : Icons.fiber_manual_record_rounded, color: MpColors.rose), label: Text(_recording ? t('safebox.stop') : t('safebox.record'))),
              const SizedBox(width: 12),
              if (_bytes != null && _duration != null) Text('${_duration! ~/ 60}:${(_duration! % 60).toString().padLeft(2, '0')}'),
            ]),
            TextButton(onPressed: _pickAudio, child: Text(t('safebox.orUpload'))),
            TextField(controller: _caption, maxLength: 140, decoration: InputDecoration(labelText: t('safebox.caption'), hintText: t('safebox.captionPlaceholder'))),
          ],
          if (_kind == 'playlist') TextField(controller: _text, keyboardType: TextInputType.url, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: t('safebox.link'), hintText: t('safebox.linkPlaceholder'))),
          if (_kind == 'note') TextField(controller: _text, minLines: 3, maxLines: 6, maxLength: 2000, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: t('safebox.note'), hintText: t('safebox.notePlaceholder'))),
          if (_error != null) ...[const SizedBox(height: 8), ErrorBanner(_error!)],
          const SizedBox(height: 16),
          FilledButton(onPressed: _ready && !_busy ? _save : null, child: Text(_busy ? t('common.saving') : t('safebox.save'))),
          TextButton(onPressed: () => Navigator.pop(context), child: Text(t('common.cancel'))),
        ]),
      ),
    );
  }
}
