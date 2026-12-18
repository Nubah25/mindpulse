import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n.dart';
import '../../core/support_button.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../journal/voice_recorder.dart' show pauseMusicProvider;
import 'safebox_add.dart';
import 'safebox_store.dart';
import 'safebox_sync.dart';

/// This account's items, newest first; kept up to date after every change.
final safeboxItemsProvider = FutureProvider.autoDispose<List<SafeboxEntry>>((ref) {
  final store = ref.watch(safeboxStoreProvider);
  final sub = store.changes.listen((_) => ref.invalidateSelf());
  ref.onDispose(sub.cancel);
  return store.list();
});

final safeboxContentProvider = FutureProvider.autoDispose.family<Uint8List, String>((ref, id) => ref.watch(safeboxStoreProvider).content(id));

/// What the grid shows: the small picture, or the photo itself when there is none.
final safeboxThumbProvider = FutureProvider.autoDispose.family<Uint8List, String>((ref, id) async {
  final store = ref.watch(safeboxStoreProvider);
  return await store.thumbnail(id) ?? await store.content(id);
});

String safeboxDate(BuildContext context, DateTime d) => MaterialLocalizations.of(context).formatShortDate(d);

String safeboxTitle(SafeboxEntry e, Translate t) => e.title.isEmpty ? t('safebox.locked') : e.title;

String safeboxLength(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

bool isSafeboxLink(String? s) {
  final u = Uri.tryParse(s ?? '');
  return u != null && (u.scheme == 'http' || u.scheme == 'https') && u.host.contains('.');
}

void safeboxMessage(BuildContext context, String text) => ScaffoldMessenger.maybeOf(context)
  ?..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

Future<void> openSafeboxLink(BuildContext context, WidgetRef ref, String link) async {
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
  } catch (e) {
    debugPrint('MindPulse: a Safe Box link could not be opened (${e.runtimeType})');
  }
  if (!ok && context.mounted) safeboxMessage(context, ref.read(tProvider)('safebox.openFailed'));
}

/// Asks once, then removes the item from the phone (the server hears about it as soon as it can). True when removed.
Future<bool> removeSafeboxItem(BuildContext context, WidgetRef ref, SafeboxEntry e) async {
  final t = ref.read(tProvider);
  final store = ref.read(safeboxStoreProvider);
  final sync = ref.read(safeboxSyncProvider);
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
  if (ok != true) return false;
  try {
    await store.delete(e.id);
  } catch (err) {
    debugPrint('MindPulse: a Safe Box item could not be removed (${err.runtimeType})');
    if (context.mounted) safeboxMessage(context, t('safebox.removeFailed'));
    return false;
  }
  unawaited(sync.run(force: true));
  return true;
}

/// Opens one item over whatever is showing, so Back returns there.
Future<void> showSafeboxItem(BuildContext context, SafeboxEntry e) =>
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(builder: (_) => SafeboxItemScreen(entry: e, showSupport: !supportIsOpen(context))));

/// One item in full: the photo, the recording, the link or the whole note.
class SafeboxItemScreen extends ConsumerStatefulWidget {
  const SafeboxItemScreen({super.key, required this.entry, this.showSupport = true});
  /// Left out when the item was opened from the support screen itself.
  final bool showSupport;
  final SafeboxEntry entry;

  @override
  ConsumerState<SafeboxItemScreen> createState() => _SafeboxItemScreenState();
}

class _SafeboxItemScreenState extends ConsumerState<SafeboxItemScreen> {
  late SafeboxEntry e = widget.entry;

  Future<void> _edit() async {
    final changed = await showSafeboxSheet<SafeboxSaved>(context, SafeboxSheet(initialKind: e.kind, edit: e));
    if (changed?.entry == null || !mounted) return;
    setState(() => e = changed!.entry!);
    safeboxMessage(context, ref.read(tProvider)(changed!.message));
  }

  Future<void> _remove() async {
    if (await removeSafeboxItem(context, ref, e) && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final style = Theme.of(context).textTheme;
    final locked = [
      const SizedBox(height: 24),
      const Icon(Icons.lock_outline, size: 40, color: MpColors.sage),
      const SizedBox(height: 12),
      Text(t('safebox.locked'), style: style.titleMedium, textAlign: TextAlign.center),
      const SizedBox(height: 4),
      Text('${t('safebox.lockedBody')} ${t('safebox.lockedHint')}', textAlign: TextAlign.center),
    ];
    final body = e.locked
        ? locked
        : switch (e.kind) {
            'photo' => ref.watch(safeboxContentProvider(e.id)).when(
                  loading: () => const [SizedBox(height: 60), Center(child: CircularProgressIndicator())],
                  error: (_, __) => locked,
                  data: (b) => [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: InteractiveViewer(
                        maxScale: 5,
                        child: Image.memory(b, fit: BoxFit.contain, semanticLabel: e.title, errorBuilder: (_, __, ___) => Column(children: locked)),
                      ),
                    ),
                    if (e.caption != null) ...[const SizedBox(height: 12), Text(e.caption!, textAlign: TextAlign.center)],
                  ],
                ),
            'voice' => [
                const SizedBox(height: 24),
                Center(child: SafeboxPlayButton(entry: e, large: true)),
                if (e.durationSec != null) ...[const SizedBox(height: 8), Text(safeboxLength(e.durationSec!), textAlign: TextAlign.center)],
                if (e.caption != null) ...[const SizedBox(height: 12), Text('“${e.caption}”', style: style.titleMedium, textAlign: TextAlign.center)],
              ],
            'playlist' => [
                SelectableText(e.text ?? '', style: style.bodyLarge),
                if (isSafeboxLink(e.text)) ...[
                  const SizedBox(height: 16),
                  FilledButton.icon(onPressed: () => openSafeboxLink(context, ref, e.text!), icon: const Icon(Icons.open_in_new_rounded), label: Text(t('safebox.open'))),
                ],
              ],
            _ => [SelectableText(e.text ?? '', style: style.bodyLarge)],
          };
    return Scaffold(
      appBar: AppBar(
        title: Text(safeboxTitle(e, t)),
        actions: [
          if (!e.locked) IconButton(tooltip: t('safebox.edit'), onPressed: _edit, icon: const Icon(Icons.edit_outlined)),
          IconButton(tooltip: t('safebox.remove'), onPressed: _remove, icon: const Icon(Icons.delete_outline)),
          if (widget.showSupport) supportAction,
        ],
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
          Text(safeboxDate(context, e.createdAt), style: style.bodySmall),
          const SizedBox(height: 12),
          ...body,
        ]),
      ),
    );
  }
}

/// Plays a voice note straight from memory: the opened recording is never written to a file.
abstract class SafeboxPlayer {
  Stream<bool> get playing;
  Future<void> play(Uint8List bytes, String? mime);
  Future<void> pause();
  void dispose();
}

class _AudioplayersSafeboxPlayer implements SafeboxPlayer {
  final _p = AudioPlayer();
  @override
  Stream<bool> get playing => _p.onPlayerStateChanged.map((s) => s == PlayerState.playing);
  @override
  Future<void> play(Uint8List bytes, String? mime) => _p.play(BytesSource(bytes, mimeType: mime));
  @override
  Future<void> pause() => _p.pause();
  @override
  void dispose() => unawaited(_p.dispose());
}

final safeboxPlayerProvider = Provider<SafeboxPlayer Function()>((_) => _AudioplayersSafeboxPlayer.new);

class SafeboxPlayButton extends ConsumerStatefulWidget {
  const SafeboxPlayButton({super.key, required this.entry, this.large = false});
  final SafeboxEntry entry;
  final bool large;

  @override
  ConsumerState<SafeboxPlayButton> createState() => _SafeboxPlayButtonState();
}

class _SafeboxPlayButtonState extends ConsumerState<SafeboxPlayButton> {
  SafeboxPlayer? _player;
  StreamSubscription<bool>? _sub;
  bool _playing = false, _loading = false;
  late final void Function() _offSupport = SupportAudio.register(() async {
    if (_playing) await _player?.pause();
  });

  @override
  void initState() {
    super.initState();
    _offSupport; // registers the pause for the support button
  }

  @override
  void dispose() {
    _offSupport();
    _sub?.cancel();
    _player?.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      if (_playing) {
        await _player?.pause();
      } else {
        final bytes = await ref.read(safeboxStoreProvider).content(widget.entry.id);
        if (!mounted) return;
        if (_player == null) {
          _player = ref.read(safeboxPlayerProvider)();
          _sub = _player!.playing.listen((p) => mounted ? setState(() => _playing = p) : null);
        }
        ref.read(pauseMusicProvider)();
        await _player!.play(bytes, widget.entry.mime);
      }
    } catch (e) {
      debugPrint('MindPulse: a Safe Box voice note could not be played (${e.runtimeType})');
      if (mounted) safeboxMessage(context, ref.read(tProvider)(e is SafeboxLocked ? 'safebox.locked' : 'safebox.playFailed'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final icon = Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: MpColors.sage, size: widget.large ? 48 : null);
    final tip = _playing ? t('safebox.pause') : t('safebox.play');
    return widget.large
        ? IconButton.filledTonal(tooltip: tip, onPressed: _toggle, icon: icon, padding: const EdgeInsets.all(20))
        : IconButton(tooltip: tip, onPressed: _toggle, icon: icon);
  }
}

/// "Something from your Safe Box" (Companion and Emergency Support): the newest item of the suggested [kind], or the
/// newest one of any kind, opened with a tap. With nothing to show it leads to the Safe Box.
class SafeboxSuggestionCard extends ConsumerWidget {
  const SafeboxSuggestionCard({super.key, this.kind, required this.emptyTitle, this.emptyBody});
  final String? kind;
  final String emptyTitle;
  final String? emptyBody;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final items = (ref.watch(safeboxItemsProvider).valueOrNull ?? const <SafeboxEntry>[]).where((e) => !e.locked);
    final e = items.where((e) => e.kind == kind).firstOrNull ?? items.firstOrNull;
    final thumb = e?.kind == 'photo' ? ref.watch(safeboxThumbProvider(e!.id)).valueOrNull : null;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: thumb == null
            ? const Icon(Icons.lock_outline)
            : ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(thumb, width: 48, height: 48, fit: BoxFit.cover, cacheWidth: 144, excludeFromSemantics: true, errorBuilder: (_, __, ___) => const Icon(Icons.lock_outline))),
        title: Text(e == null ? emptyTitle : t('chat.safeboxTitle')),
        subtitle: e != null ? Text(e.title) : emptyBody != null ? Text(emptyBody!) : null,
        trailing: const Icon(Icons.chevron_right),
        onTap: () => e != null ? showSafeboxItem(context, e) : context.go(kind == null ? '/safebox' : '/safebox?tab=$kind'),
      ),
    );
  }
}

/// An error with a Try again button.
class SafeboxLoadError extends ConsumerWidget {
  const SafeboxLoadError({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ErrorBanner(t('safebox.loadFailed')),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: () => ref.invalidate(safeboxItemsProvider), child: Text(t('safebox.tryAgain'))),
    ]);
  }
}
