import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import 'music_api.dart';
import 'player.dart';

String songs(Translate t, int n) => t('music.songs_other', {'count': n});

/// Music for your mood: For you · Favourites · Playlists.
class MusicScreen extends ConsumerWidget {
  const MusicScreen({super.key, this.initialTab = 0, this.initialMood});
  final int initialTab;
  /// e.g. "tired" from a Weekly Progress next step (wind-down mix).
  final String? initialMood;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    return DefaultTabController(
      length: 3,
      initialIndex: initialTab,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('music.title'), style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(t('music.subtitle')),
          ]),
        ),
        TabBar(isScrollable: false, tabs: [
          Tab(text: t('music.tabs.forYou')),
          Tab(text: t('music.tabs.favourites')),
          Tab(text: t('music.tabs.playlists')),
        ]),
        Expanded(child: TabBarView(children: [ForYouTab(initialMood: initialMood), const FavouritesTab(), const PlaylistsTab()])),
      ]),
    );
  }
}

void _toast(BuildContext context, String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

void playFrom(WidgetRef ref, List<Track> list, Track t, {String? mood, bool fallback = false}) {
  final p = ref.read(musicPlayerProvider.notifier);
  if (t.isYoutube) {
    p.openYoutube(t);
  } else {
    p.play(list, startId: t.id, mood: mood, fallback: fallback);
  }
}

// ───────────── Track row ─────────────

class TrackRow extends ConsumerWidget {
  const TrackRow({super.key, required this.track, required this.onPlay, this.mood, this.trailing});
  final Track track;
  final VoidCallback onPlay;
  final String? mood;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final now = ref.watch(musicPlayerProvider.select((s) => s.track?.id)) == track.id;
    final repo = ref.read(musicRepoProvider);
    final sub = [
      track.artist,
      if (track.isYoutube) t('music.playsOnYoutube') else if (track.durationSec != null) fmtDuration(Duration(seconds: track.durationSec!)),
    ].join(' · ');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onPlay,
              child: Semantics(
                button: true,
                label: track.isYoutube ? '${t('music.openYoutube')}: ${track.title}' : t('music.track.play', {'title': track.title}),
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Row(children: [
                    TrackArt(track, size: 44),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(track.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontWeight: FontWeight.w600, color: now ? MpColors.sage : null)),
                        Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
          if (trailing != null) trailing!,
          IconButton(
            tooltip: track.favourite ? t('music.track.unfavourite', {'title': track.title}) : t('music.track.favourite', {'title': track.title}),
            icon: Icon(track.favourite ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: track.favourite ? MpColors.roseText(context) : null),
            onPressed: () async {
              await repo.setFavourite(track, !track.favourite).catchError((_) {});
              refreshMusic(ref);
            },
          ),
          IconButton(
            tooltip: t('music.track.more', {'title': track.title}),
            icon: const Icon(Icons.more_vert_rounded),
            onPressed: () => showModalBottomSheet<void>(context: context, showDragHandle: true, builder: (_) => TrackMenu(track: track, mood: mood)),
          ),
        ]),
      ),
    );
  }
}

/// Helped / not for me, add to a playlist, source and licence.
class TrackMenu extends ConsumerStatefulWidget {
  const TrackMenu({super.key, required this.track, this.mood});
  final Track track;
  final String? mood;
  @override
  ConsumerState<TrackMenu> createState() => _TrackMenuState();
}

class _TrackMenuState extends ConsumerState<TrackMenu> {
  final _name = TextEditingController();
  String? msg;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final repo = ref.read(musicRepoProvider);
    final tr = widget.track;
    final lists = ref.watch(musicPlaylistsProvider);
    Future<void> opinion(String o) async {
      await repo.opinion(tr, tr.opinion == o ? null : o, mood: widget.mood).catchError((_) {});
      refreshMusic(ref);
      if (context.mounted) Navigator.of(context).pop();
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr.title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilterChip(selected: tr.opinion == 'helped', label: Text('🌱 ${t('music.track.helped')}'), onSelected: (_) => opinion('helped')),
          FilterChip(selected: tr.opinion == 'not_for_me', label: Text('🙅 ${t('music.track.notForMe')}'), onSelected: (_) => opinion('not_for_me')),
        ]),
        const SizedBox(height: 16),
        Text(t('music.addToPlaylist'), style: const TextStyle(fontWeight: FontWeight.w600)),
        if (msg != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(msg!, style: const TextStyle(color: MpColors.sage))),
        const SizedBox(height: 4),
        lists.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => Text(t('common.error')),
          data: (l) => Wrap(spacing: 8, runSpacing: 8, children: [
            for (final pl in l.mine)
              ActionChip(
                label: Text('${pl.coverEmoji ?? '🎵'} ${pl.name}'),
                onPressed: () async {
                  final added = await repo.addToPlaylist(pl.id, tr.id).catchError((_) => false);
                  setState(() => msg = added ? t('music.added', {'name': pl.name}) : t('music.alreadyThere', {'name': pl.name}));
                  refreshMusic(ref);
                },
              ),
          ]),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: TextField(controller: _name, maxLength: 60, decoration: InputDecoration(labelText: t('music.newPlaylist'), counterText: ''))),
          const SizedBox(width: 8),
          FilledButton.tonal(
            onPressed: () async {
              final name = _name.text.trim();
              if (name.isEmpty) return;
              await repo.createPlaylist(name, trackIds: [tr.id]).catchError((_) => PlaylistInfo(id: '', name: name, trackCount: 0));
              _name.clear();
              setState(() => msg = t('music.added', {'name': name}));
              refreshMusic(ref);
            },
            child: Text(t('common.add')),
          ),
        ]),
        const SizedBox(height: 16),
        Text(
          '${t('music.source', {'source': t('music.sources.${tr.source}')})}${tr.licence != null && !tr.isYoutube ? ' · ${tr.licence}' : ''}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (tr.pageUrl != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: () => launchUrl(Uri.parse(tr.pageUrl!), mode: LaunchMode.externalApplication), child: Text(t('music.sourceLink'))),
          ),
      ]),
    );
  }
}

// ───────────── For you ─────────────

class ForYouTab extends ConsumerStatefulWidget {
  const ForYouTab({super.key, this.initialMood});
  final String? initialMood;
  @override
  ConsumerState<ForYouTab> createState() => _ForYouTabState();
}

class _ForYouTabState extends ConsumerState<ForYouTab> {
  late String? mood = _known(widget.initialMood);
  bool? instrumental;

  static String? _known(String? m) => const ['low', 'anxious', 'angry', 'tired', 'neutral', 'happy'].contains(m) ? m : null;

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final moods = ref.watch(musicMoodsProvider);
    return moods.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(friendlyError(e, t('common.error')))),
      data: (info) {
        final chosen = mood ?? info.suggested ?? 'neutral';
        final instr = instrumental ?? info.instrumentalByMood[chosen] ?? false;
        final mix = ref.watch(musicMixProvider((chosen, instr)));
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
          children: [
            Text(t('music.howFeeling'), style: Theme.of(context).textTheme.titleMedium),
            if (mood == null && info.suggested != null) Text(t('music.fromLastPick'), style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final m in musicMoods)
                ChoiceChip(
                  selected: chosen == m,
                  label: Text('${moodEmoji[m]} ${t('music.moods.$m')}'),
                  onSelected: (_) => setState(() {
                    mood = m;
                    instrumental = null;
                  }),
                ),
            ]),
            const SizedBox(height: 12),
            mix.when(
              loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
              error: (e, _) => Text(friendlyError(e, t('common.error'))),
              data: (m) {
                if (m.supportEventId != null) return _SupportFirst(eventId: m.supportEventId!);
                final p = ref.read(musicPlayerProvider.notifier);
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(t('music.moodGoal.$chosen')),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    FilledButton.icon(
                      onPressed: m.tracks.isEmpty ? null : () => p.play(m.tracks, mood: chosen, fallback: m.fallback),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(t('music.playAll')),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: m.tracks.isEmpty ? null : () => p.play(m.tracks, mood: chosen, shuffle: true, fallback: m.fallback),
                      icon: const Icon(Icons.shuffle_rounded),
                      label: Text(t('music.shuffle')),
                    ),
                    TextButton.icon(
                      onPressed: m.tracks.isEmpty
                          ? null
                          : () async {
                              await ref.read(musicRepoProvider).createPlaylist('${moodEmoji[chosen]} ${t('music.moods.$chosen')}',
                                  mood: chosen, coverEmoji: moodEmoji[chosen], trackIds: [for (final x in m.tracks) x.id]);
                              refreshMusic(ref);
                              if (context.mounted) _toast(context, t('music.saved'));
                            },
                      icon: const Icon(Icons.playlist_add_rounded),
                      label: Text(t('music.saveMix')),
                    ),
                  ]),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(t('music.instrumental')),
                    value: instr,
                    onChanged: (v) => setState(() => instrumental = v),
                  ),
                  if (m.fallback && m.tracks.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t('music.mixFallback'), style: Theme.of(context).textTheme.bodySmall)),
                  if (m.tracks.isEmpty) Text(t('music.empty')),
                  for (final tr in m.tracks) TrackRow(track: tr, mood: chosen, onPlay: () => playFrom(ref, m.tracks, tr, mood: chosen, fallback: m.fallback)),
                ]);
              },
            ),
          ],
        );
      },
    );
  }
}

class _SupportFirst extends ConsumerWidget {
  const _SupportFirst({required this.eventId});
  final String eventId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t('music.supportFirst.title'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(t('music.supportFirst.body')),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => context.push('/support?event=$eventId'), child: Text(t('music.supportFirst.cta'))),
        ]),
      ),
    );
  }
}

// ───────────── Favourites ─────────────

class FavouritesTab extends ConsumerStatefulWidget {
  const FavouritesTab({super.key});
  @override
  ConsumerState<FavouritesTab> createState() => _FavouritesTabState();
}

class _FavouritesTabState extends ConsumerState<FavouritesTab> {
  final _q = TextEditingController();
  final _link = TextEditingController();
  List<Track>? results;
  bool searching = false;
  String? linkError;

  @override
  void dispose() {
    _q.dispose();
    _link.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final q = _q.text.trim();
    if (q.isEmpty) return;
    setState(() => searching = true);
    final r = await ref.read(musicRepoProvider).search(q).catchError((_) => <Track>[]);
    if (mounted) setState(() { results = r; searching = false; });
  }

  Future<void> _addLink() async {
    final t = ref.read(tProvider);
    setState(() => linkError = null);
    try {
      await ref.read(musicRepoProvider).addYoutube(_link.text.trim());
      _link.clear();
      refreshMusic(ref);
      if (mounted) _toast(context, t('music.youtube.added'));
    } catch (e) {
      setState(() => linkError = friendlyError(e, t('music.youtube.invalid')).contains('YouTube') ? t('music.youtube.invalid') : friendlyError(e, t('common.error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final favs = ref.watch(musicFavouritesProvider);
    final p = ref.read(musicPlayerProvider.notifier);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
      children: [
        Text(t('music.addSong'), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _q, maxLength: 100, textInputAction: TextInputAction.search, onSubmitted: (_) => _search(),
              decoration: InputDecoration(labelText: t('music.search'), hintText: t('music.searchPlaceholder'), counterText: ''),
            ),
          ),
          IconButton(onPressed: _search, tooltip: t('music.search'), icon: const Icon(Icons.search_rounded)),
        ]),
        if (searching) const LinearProgressIndicator(),
        if (results != null && results!.isEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(t('music.searchEmpty'))),
        for (final tr in results ?? const <Track>[]) TrackRow(track: tr, onPlay: () => playFrom(ref, results!, tr)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _link, keyboardType: TextInputType.url, maxLength: 500,
              decoration: InputDecoration(labelText: t('music.youtube.label'), hintText: t('music.youtube.placeholder'), counterText: '', errorText: linkError, errorMaxLines: 3),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonal(onPressed: _addLink, child: Text(t('music.youtube.add'))),
        ]),
        const SizedBox(height: 20),
        favs.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text(friendlyError(e, t('common.error'))),
          data: (list) => list.isEmpty
              ? Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(children: [const Text('🎧', style: TextStyle(fontSize: 36)), const SizedBox(height: 8), Text(t('music.favEmpty'), textAlign: TextAlign.center)])))
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton.icon(onPressed: list.any((x) => x.playable) ? () => p.play(list) : null, icon: const Icon(Icons.play_arrow_rounded), label: Text(t('music.playAll'))),
                    FilledButton.tonalIcon(onPressed: list.any((x) => x.playable) ? () => p.play(list, shuffle: true) : null, icon: const Icon(Icons.shuffle_rounded), label: Text(t('music.shuffle'))),
                  ]),
                  const SizedBox(height: 8),
                  for (final tr in list) TrackRow(track: tr, onPlay: () => playFrom(ref, list, tr)),
                ]),
        ),
      ],
    );
  }
}

// ───────────── Playlists ─────────────

class PlaylistsTab extends ConsumerStatefulWidget {
  const PlaylistsTab({super.key});
  @override
  ConsumerState<PlaylistsTab> createState() => _PlaylistsTabState();
}

class _PlaylistsTabState extends ConsumerState<PlaylistsTab> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final lists = ref.watch(musicPlaylistsProvider);
    final repo = ref.read(musicRepoProvider);
    return lists.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(friendlyError(e, t('common.error')))),
      data: (l) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          Text(t('music.yourPlaylists'), style: Theme.of(context).textTheme.titleMedium),
          Row(children: [
            Expanded(child: TextField(controller: _name, maxLength: 60, decoration: InputDecoration(labelText: t('music.newPlaylist'), counterText: ''))),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () async {
                final name = _name.text.trim();
                if (name.isEmpty) return;
                try {
                  await repo.createPlaylist(name);
                  _name.clear();
                } catch (e) {
                  if (context.mounted) _toast(context, friendlyError(e, t('common.error')));
                }
                refreshMusic(ref);
              },
              child: Text(t('music.playlist.create')),
            ),
          ]),
          const SizedBox(height: 8),
          if (l.mine.isEmpty) Text(t('music.playlistsEmpty')),
          for (final pl in l.mine)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                minVerticalPadding: 12,
                leading: CircleAvatar(backgroundColor: MpColors.sageLight, child: Text(pl.coverEmoji ?? '🎵')),
                title: Text(pl.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(songs(t, pl.trackCount)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/music/playlist/${pl.id}'),
              ),
            ),
          const SizedBox(height: 16),
          Text(t('music.starters'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final s in l.starters)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(children: [
                  Text(s.emoji, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(lang == 'bn' ? s.nameBn : s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(songs(t, s.tracks.length), style: Theme.of(context).textTheme.bodySmall),
                    ]),
                  ),
                  IconButton(
                    tooltip: '${t('music.playAll')}: ${lang == 'bn' ? s.nameBn : s.name}',
                    icon: const Icon(Icons.play_circle_fill_rounded, color: MpColors.sage, size: 32),
                    onPressed: () => ref.read(musicPlayerProvider.notifier).play(s.tracks, mood: s.mood),
                  ),
                  TextButton(
                    onPressed: () async {
                      await repo.createPlaylist(lang == 'bn' ? s.nameBn : s.name, fromStarter: s.key).catchError((_) => PlaylistInfo(id: '', name: '', trackCount: 0));
                      refreshMusic(ref);
                      if (context.mounted) _toast(context, t('music.copied'));
                    },
                    child: Text(t('music.copy')),
                  ),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}

/// One playlist: play, shuffle, rename, delete; reorder by dragging or with ↑/↓ buttons; remove with Undo.
class PlaylistScreen extends ConsumerStatefulWidget {
  const PlaylistScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends ConsumerState<PlaylistScreen> {
  List<Track>? order;
  bool reorder = false;

  Future<void> _move(int from, int to) async {
    final list = [...order!];
    if (to < 0 || to >= list.length || from == to) return;
    final x = list.removeAt(from);
    list.insert(to, x);
    setState(() => order = list);
    await ref.read(musicRepoProvider).reorder(widget.id, [for (final t in list) t.id]).catchError((_) {});
    ref.invalidate(musicPlaylistsProvider);
  }

  Future<void> _remove(Track tr) async {
    final t = ref.read(tProvider);
    final before = [for (final x in order!) x.id];
    final repo = ref.read(musicRepoProvider);
    setState(() => order = order!.where((x) => x.id != tr.id).toList());
    await repo.removeFromPlaylist(widget.id, tr.id).catchError((_) {});
    ref.invalidate(musicPlaylistsProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(t('music.playlist.removed', {'title': tr.title})),
      action: SnackBarAction(
        label: t('music.playlist.undo'),
        onPressed: () async {
          await repo.addToPlaylist(widget.id, tr.id).catchError((_) => false);
          await repo.reorder(widget.id, before).catchError((_) {});
          ref.invalidate(musicPlaylistProvider(widget.id));
          ref.invalidate(musicPlaylistsProvider);
        },
      ),
    ));
  }

  Future<void> _rename(PlaylistInfo info) async {
    final t = ref.read(tProvider);
    final c = TextEditingController(text: info.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('music.playlist.rename')),
        content: TextField(controller: c, autofocus: true, maxLength: 60, decoration: InputDecoration(labelText: t('music.playlist.name'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('common.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: Text(t('common.save'))),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    await ref.read(musicRepoProvider).renamePlaylist(widget.id, name).catchError((_) {});
    ref.invalidate(musicPlaylistProvider(widget.id));
    ref.invalidate(musicPlaylistsProvider);
  }

  Future<void> _delete(PlaylistInfo info) async {
    final t = ref.read(tProvider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(t('music.playlist.confirmDelete', {'name': info.name})),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('common.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('common.delete'))),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(musicRepoProvider).deletePlaylist(widget.id).catchError((_) {});
    ref.invalidate(musicPlaylistsProvider);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final detail = ref.watch(musicPlaylistProvider(widget.id));
    ref.listen(musicPlaylistProvider(widget.id), (_, next) {
      if (next.hasValue) setState(() => order = next.value!.tracks);
    });
    return detail.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(friendlyError(e, t('common.error')))),
      data: (d) {
        final list = order ?? d.tracks;
        final p = ref.read(musicPlayerProvider.notifier);
        final header = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back_rounded), label: Text(t('music.playlist.back')))),
          Row(children: [
            Text(d.info.coverEmoji ?? '🎵', style: const TextStyle(fontSize: 32)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(d.info.name, style: Theme.of(context).textTheme.headlineSmall),
                Text(songs(t, list.length)),
              ]),
            ),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(onPressed: list.any((x) => x.playable) ? () => p.play(list, mood: d.info.mood) : null, icon: const Icon(Icons.play_arrow_rounded), label: Text(t('music.playAll'))),
            FilledButton.tonalIcon(onPressed: list.any((x) => x.playable) ? () => p.play(list, shuffle: true, mood: d.info.mood) : null, icon: const Icon(Icons.shuffle_rounded), label: Text(t('music.shuffle'))),
            OutlinedButton(onPressed: list.length < 2 ? null : () => setState(() => reorder = !reorder), child: Text(reorder ? t('music.playlist.done') : t('music.playlist.reorder'))),
            TextButton(onPressed: () => _rename(d.info), child: Text(t('music.playlist.rename'))),
            TextButton(onPressed: () => _delete(d.info), style: TextButton.styleFrom(foregroundColor: MpColors.roseText(context)), child: Text(t('music.playlist.delete'))),
          ]),
          const SizedBox(height: 8),
          if (list.isEmpty) Text(t('music.playlist.empty')),
        ]);

        Widget row(int i) {
          final tr = list[i];
          return TrackRow(
            key: ValueKey(tr.id),
            track: tr,
            mood: d.info.mood,
            onPlay: () => playFrom(ref, list, tr, mood: d.info.mood),
            trailing: reorder
                ? Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(onPressed: i == 0 ? null : () => _move(i, i - 1), tooltip: t('music.playlist.up', {'title': tr.title}), icon: const Icon(Icons.arrow_upward_rounded)),
                    IconButton(onPressed: i == list.length - 1 ? null : () => _move(i, i + 1), tooltip: t('music.playlist.down', {'title': tr.title}), icon: const Icon(Icons.arrow_downward_rounded)),
                  ])
                : IconButton(onPressed: () => _remove(tr), tooltip: t('music.playlist.remove', {'title': tr.title}), icon: const Icon(Icons.close_rounded)),
          );
        }

        if (reorder) {
          // Long-press and drag, or use ↑/↓ (for screen readers and switch access).
          return ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            header: header,
            itemCount: list.length,
            onReorderItem: (from, to) => _move(from, to),
            itemBuilder: (_, i) => row(i),
          );
        }
        return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 120), children: [header, for (var i = 0; i < list.length; i++) row(i)]);
      },
    );
  }
}
