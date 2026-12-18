import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import 'safebox_add.dart';
import 'safebox_item.dart';
import 'safebox_store.dart';
import 'safebox_sync.dart';

const _tileColors = [[Color(0xFFB9D7CE), MpColors.sage], [Color(0xFFE8DFCF), Color(0xFF649F90)], [Color(0xFFFAE1DE), Color(0xFFC4564B)]];

/// Items an older version saved on this phone that don't belong to an account yet, after asking the server.
final _unclaimedProvider = FutureProvider.autoDispose<int>((ref) async {
  ref.watch(safeboxItemsProvider);
  final me = ref.watch(sessionProvider.select((s) => s.valueOrNull?.id));
  if (me == null || ref.read(prefsProvider).getBool('mp.safebox.notMine.$me') == true) return 0;
  final store = ref.watch(safeboxStoreProvider);
  final sync = ref.watch(safeboxSyncProvider);
  if (await store.unclaimed() == 0) return 0;
  await sync.run(force: true);
  return store.unclaimed();
});

/// The patient's private Safe Box (spec §7.5): stored encrypted on this phone, works offline.
class SafeBoxScreen extends ConsumerStatefulWidget {
  const SafeBoxScreen({super.key, this.initialTab});
  final String? initialTab;

  @override
  ConsumerState<SafeBoxScreen> createState() => _SafeBoxScreenState();
}

class _SafeBoxScreenState extends ConsumerState<SafeBoxScreen> {
  late String _tab = safeboxKinds.contains(widget.initialTab) ? widget.initialTab! : 'photo';

  @override
  void initState() {
    super.initState();
    unawaited(_tidyAndRestore());
  }

  /// Removes opened voice notes that versions up to build 44 left in the temporary folder, and picks up a photo that
  /// was being chosen when Android closed the app to free memory.
  Future<void> _tidyAndRestore() async {
    if (kIsWeb || !Platform.isAndroid) return;
    Uint8List? photo;
    try {
      await for (final f in (await getTemporaryDirectory()).list()) {
        if (f is File && RegExp(r'^sb-[0-9a-f]{32}$').hasMatch(f.uri.pathSegments.last)) await f.delete();
      }
      final x = (await ImagePicker().retrieveLostData()).files?.firstOrNull;
      if (x != null) {
        photo = await x.readAsBytes();
        await removeTempCopy(x.path);
      }
      await removePickerCopies(); // also the ones left by earlier versions
    } catch (e) {
      debugPrint('MindPulse: Safe Box clean-up (${e.runtimeType})');
    }
    if (photo != null && photo.isNotEmpty && mounted) await _add(photo: photo);
  }

  Future<void> _add({Uint8List? photo}) async {
    final saved = await showSafeboxSheet<SafeboxSaved>(context, SafeboxSheet(initialKind: photo != null ? 'photo' : _tab, photo: photo));
    if (saved == null || !mounted) return;
    setState(() => _tab = saved.kind);
    safeboxMessage(context, ref.read(tProvider)(saved.message));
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
            for (final k in safeboxKinds)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: Text(t('safebox.tabs.$k')), selected: _tab == k, showCheckmark: false, onSelected: (_) => setState(() => _tab = k)),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        const SafeboxSendingNote(),
        const _OlderItems(),
        ...items.when(
          loading: () => const [Center(child: CircularProgressIndicator())],
          error: (e, _) {
            debugPrint('MindPulse: the Safe Box could not be listed (${e.runtimeType})');
            return const [SafeboxLoadError()];
          },
          data: (all) {
            final shown = all.where((e) => e.kind == _tab).toList();
            return [
              if (shown.isEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(t('safebox.empty'))),
              if (_tab == 'photo')
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: [
                    for (var i = 0; i < shown.length; i++) _PhotoTile(key: ValueKey(shown[i].id), entry: shown[i], colors: _tileColors[i % _tileColors.length]),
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
                )
              else
                for (final e in shown) _ItemRow(key: ValueKey(e.id), entry: e),
            ];
          },
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _add, child: Text(t('safebox.add'))),
      ]),
    );
  }
}

/// Asks about items saved before accounts were told apart. It shows how many there are and nothing about them.
class _OlderItems extends ConsumerWidget {
  const _OlderItems();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final n = ref.watch(_unclaimedProvider).valueOrNull ?? 0;
    if (n == 0) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('safebox.olderTitle'), style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(t('safebox.olderBody', {'count': n})),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            FilledButton(
              onPressed: () async {
                final sync = ref.read(safeboxSyncProvider);
                try {
                  await ref.read(safeboxStoreProvider).claimRest();
                  unawaited(sync.run(force: true));
                } catch (e) {
                  debugPrint('MindPulse: older Safe Box items could not be added (${e.runtimeType})');
                  if (context.mounted) safeboxMessage(context, t('common.error'));
                }
              },
              child: Text(t('safebox.olderYes')),
            ),
            TextButton(
              onPressed: () async {
                await ref.read(prefsProvider).setBool('mp.safebox.notMine.${ref.read(sessionProvider).valueOrNull?.id}', true);
                ref.invalidate(_unclaimedProvider);
              },
              child: Text(t('safebox.olderNo')),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _PhotoTile extends ConsumerWidget {
  const _PhotoTile({super.key, required this.entry, required this.colors});
  final SafeboxEntry entry;
  final List<Color> colors;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final thumb = entry.locked ? null : ref.watch(safeboxThumbProvider(entry.id));
    final locked = entry.locked || (thumb?.hasError ?? false);
    const white = TextStyle(color: Colors.white, fontWeight: FontWeight.w700);
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(fit: StackFit.expand, children: [
        DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors))),
        if (thumb?.valueOrNull != null)
          Image.memory(thumb!.value!, fit: BoxFit.cover, cacheWidth: 480, gaplessPlayback: true, excludeFromSemantics: true, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
        if (locked) const Center(child: Icon(Icons.lock_outline, color: Colors.white, size: 32)),
        Positioned(
          left: 0, right: 0, bottom: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 24, 10, 10),
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0xB3000000), Color(0x00000000)])),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(safeboxTitle(entry, t), maxLines: 2, overflow: TextOverflow.ellipsis, style: white),
              Text(
                locked && entry.title.isNotEmpty ? t('safebox.locked') : safeboxDate(context, entry.createdAt),
                maxLines: 2, overflow: TextOverflow.ellipsis, style: white.copyWith(fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ]),
          ),
        ),
        Positioned.fill(child: Material(type: MaterialType.transparency, child: InkWell(onTap: () => showSafeboxItem(context, entry)))),
        Positioned(
          left: 6, top: 6, right: 52,
          child: Align(alignment: Alignment.topLeft, child: SafeboxSyncMark(id: entry.id, light: true)),
        ),
        Positioned(
          right: 4, top: 4,
          child: IconButton.filledTonal(tooltip: MaterialLocalizations.of(context).deleteButtonTooltip, onPressed: () => removeSafeboxItem(context, ref, entry), icon: const Icon(Icons.close, size: 18)),
        ),
      ]),
    );
  }
}

class _ItemRow extends ConsumerWidget {
  const _ItemRow({super.key, required this.entry});
  final SafeboxEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final e = entry;
    final icon = e.locked ? Icons.lock_outline : switch (e.kind) { 'voice' => Icons.headphones_rounded, 'playlist' => Icons.queue_music_rounded, _ => Icons.sticky_note_2_outlined };
    final sub = e.locked
        ? (e.title.isEmpty ? t('safebox.lockedBody') : t('safebox.locked'))
        : switch (e.kind) {
            'voice' => [if (e.caption != null) '“${e.caption}”', if (e.durationSec != null) safeboxLength(e.durationSec!)].join(' · '),
            'note' => e.text ?? '',
            _ => e.caption ?? e.text ?? '',
          };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => showSafeboxItem(context, e),
        leading: CircleAvatar(backgroundColor: MpColors.sageLight, child: Icon(icon, color: MpColors.sage)),
        title: Text(safeboxTitle(e, t), style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (sub.isNotEmpty) Text(sub, maxLines: e.locked ? 2 : e.kind == 'note' ? 6 : 1, overflow: TextOverflow.ellipsis),
          Text(safeboxDate(context, e.createdAt), style: Theme.of(context).textTheme.bodySmall),
          SafeboxSyncMark(id: e.id),
        ]),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (e.kind == 'voice' && e.hasContent && !e.locked) SafeboxPlayButton(entry: e),
          if (e.kind == 'playlist' && isSafeboxLink(e.text))
            IconButton(tooltip: t('safebox.open'), onPressed: () => openSafeboxLink(context, ref, e.text!), icon: const Icon(Icons.open_in_new_rounded, color: MpColors.sage)),
          IconButton(tooltip: t('safebox.remove'), onPressed: () => removeSafeboxItem(context, ref, e), icon: const Icon(Icons.close)),
        ]),
      ),
    );
  }
}
