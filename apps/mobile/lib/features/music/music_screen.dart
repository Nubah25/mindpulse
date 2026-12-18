import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n.dart';
import '../../core/realtime.dart' show dataVersionProvider;
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'catalogue.dart';
import 'music_api.dart';
import 'player.dart';

String songs(Translate t, int n) => t('music.songs_other', {'count': n});

/// Music: the search bar (always there), then Home (mood picker, Continue listening, Recommended, categories,
/// rows, Recently Played, My Library) · My Library (Songs · Playlists · Recently Played). Same order and words
/// as the web. Old links (?tab=1 favourites, ?tab=2 playlists) open the matching library tab.
/// Which My Library tab to show (0 Songs, 1 Playlists, 2 Recently Played) — set by the home shortcuts.
final musicLibTabProvider = StateProvider.autoDispose<int?>((_) => null);

class MusicScreen extends ConsumerStatefulWidget {
  const MusicScreen({super.key, this.initialTab = 0, this.initialMood});
  /// 0 Home; 1 My Library (Songs); 2 My Library (Playlists); 3 My Library (Recently Played).
  final int initialTab;
  /// e.g. "tired" from a Weekly Progress next step (wind-down mix).
  final String? initialMood;

  @override
  ConsumerState<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends ConsumerState<MusicScreen> with WidgetsBindingObserver {
  final _q = TextEditingController();
  BuildContext? _tabs;
  final _focus = FocusNode();
  Timer? _typing, _pause, _check;
  String? _mark;
  /// Search starts at 2 characters, 350 ms after typing stops; "settled" after Enter or a 1 s pause.
  String term = '';
  bool settled = false;
  List<String> recent = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Both devices open at once: a light check every 20 s; the lists reload only when something changed.
    _check = Timer.periodic(const Duration(seconds: 20), (_) => _checkOtherDevices());
    unawaited(_checkOtherDevices());
    _focus.addListener(() async {
      if (_focus.hasFocus) {
        final r = await readRecentSearches();
        if (mounted) setState(() => recent = r);
      } else if (mounted) {
        setState(() {});
      }
    });
  }

  /// Back in the app: what changed on the other device (a new playlist, a saved song) shows up.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) syncMusic(ref);
  }

  Future<void> _checkOtherDevices() async {
    if (WidgetsBinding.instance.lifecycleState case final s? when s != AppLifecycleState.resumed) return;
    try {
      final mark = await ref.read(musicRepoProvider).changeMark();
      if (!mounted) return;
      if (_mark != null && mark != _mark) syncMusic(ref);
      _mark = mark;
    } catch (_) {
      // Offline or the server is busy: the next check, or coming back to the app, catches up.
    }
  }

  /// "Find music": back to Home with the search box ready.
  void _findMusic() {
    final c = _tabs;
    if (c != null) DefaultTabController.of(c).animateTo(0);
    _focus.requestFocus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _check?.cancel();
    _typing?.cancel();
    _pause?.cancel();
    _q.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changed(String v) {
    _typing?.cancel();
    _pause?.cancel();
    final text = v.trim();
    _typing = Timer(const Duration(milliseconds: 350), () => setState(() { term = text; settled = false; }));
    _pause = Timer(const Duration(seconds: 1), () => setState(() { term = text; settled = true; }));
    setState(() {});
  }

  void _submit(String v) {
    _typing?.cancel();
    _pause?.cancel();
    setState(() { term = v.trim(); settled = true; });
  }

  void _search(String v) {
    _q.text = v;
    _submit(v);
  }

  void _clear() {
    _q.clear();
    _changed('');
  }

  void _pick(String category) {
    _clear();
    _focus.unfocus();
    openCategory(context, category);
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final searching = term.length >= 2 && _q.text.trim().length >= 2;
    final beforeTyping = _focus.hasFocus && _q.text.trim().isEmpty;
    // A change saved on another device (when live sync is on) refreshes the personal lists.
    ref.listen(dataVersionProvider, (_, __) => syncMusic(ref));
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTab == 0 ? 0 : 1,
      child: Builder(builder: (tabsContext) {
        _tabs = tabsContext;
        return LayoutBuilder(builder: (context, box) {
        // Little room (a small phone, large text, the keyboard open): the songs matter more than the subtitle.
        final tight = box.maxHeight < 620 || MediaQuery.textScalerOf(context).scale(14) > 22;
        final ideas = Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (recent.isNotEmpty) ...[
              Row(children: [
                Expanded(child: Text(t('music.home.recentSearches'), style: const TextStyle(fontWeight: FontWeight.w600))),
                TextButton(onPressed: () async { await clearRecentSearches(); setState(() => recent = const []); }, child: Text(t('music.home.clear'))),
              ]),
              Wrap(spacing: 8, runSpacing: 8, children: [for (final r in recent) ActionChip(label: Text(r), onPressed: () => _search(r))]),
              const SizedBox(height: 12),
            ],
            CategoryChips(onPick: _pick),
          ]),
        );
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: EdgeInsets.fromLTRB(20, tight ? 8 : 20, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('music.title'), style: Theme.of(context).textTheme.headlineSmall),
            if (!tight) ...[const SizedBox(height: 4), Text(t('music.subtitle'))],
            SizedBox(height: tight ? 8 : 12),
            TextField(
              controller: _q,
              focusNode: _focus,
              maxLength: 100,
              textInputAction: TextInputAction.search,
              onChanged: _changed,
              onSubmitted: _submit,
              decoration: InputDecoration(
                labelText: t('music.home.searchLabel'),
                hintText: t('music.home.searchPlaceholder'),
                counterText: '',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _q.text.isEmpty ? null : IconButton(tooltip: t('music.home.clear'), icon: const Icon(Icons.close_rounded), onPressed: _clear),
              ),
            ),
          ]),
        ),
        if (beforeTyping && !tight) ideas,
        if (searching)
          Expanded(child: SearchResults(key: const ValueKey('search'), term: term, settled: settled, onPick: _pick))
        else if (beforeTyping && tight)
          Expanded(child: SingleChildScrollView(child: ideas))
        else ...[
          TabBar(isScrollable: false, tabs: [
            Tab(text: t('music.tabs.home')),
            Tab(text: t('music.tabs.library')),
          ]),
          Expanded(
            child: TabBarView(children: [
              ForYouTab(initialMood: widget.initialMood),
              LibraryTab(initialIndex: (widget.initialTab - 1).clamp(0, 2), onFindMusic: _findMusic),
            ]),
          ),
        ],
      ]);
      });
      }),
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
  const TrackRow({super.key, required this.track, required this.onPlay, this.mood, this.trailing, this.onHeart});
  final Track track;
  final VoidCallback onPlay;
  final String? mood;
  final Widget? trailing;
  /// My Library: ♥ removes the song (with Undo) instead of the usual toggle.
  final VoidCallback? onHeart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final now = ref.watch(musicPlayerProvider.select((s) => s.track?.id)) == track.id;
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
          if (onHeart != null)
            IconButton(
              tooltip: t('music.track.unfavourite', {'title': track.title}),
              icon: Icon(Icons.favorite_rounded, color: MpColors.roseText(context)),
              onPressed: onHeart,
            )
          else
            _FavouriteHeart(track: track),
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

/// ♥ on a saved-shape song: changes at once where it is shown, without re-making the mix (that would
/// reshuffle it under the person); rolled back if saving fails.
class _FavouriteHeart extends ConsumerStatefulWidget {
  const _FavouriteHeart({required this.track});
  final Track track;
  @override
  ConsumerState<_FavouriteHeart> createState() => _FavouriteHeartState();
}

class _FavouriteHeartState extends ConsumerState<_FavouriteHeart> {
  late bool on = widget.track.favourite;

  @override
  void didUpdateWidget(_FavouriteHeart old) {
    super.didUpdateWidget(old);
    if (old.track.favourite != widget.track.favourite || old.track.id != widget.track.id) on = widget.track.favourite;
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final title = widget.track.title;
    return IconButton(
      tooltip: on ? t('music.track.unfavourite', {'title': title}) : t('music.track.favourite', {'title': title}),
      icon: Icon(on ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: on ? MpColors.roseText(context) : null),
      onPressed: () async {
        final next = !on;
        setState(() => on = next);
        try {
          await ref.read(musicRepoProvider).setFavourite(widget.track, next);
        } catch (_) {
          if (mounted) setState(() => on = !next);
        }
        ref.invalidate(musicFavouritesProvider);
        ref.invalidate(musicPlaylistProvider);
      },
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
    final lists = ref.watch(musicPlaylistsForProvider(tr.ref));
    Future<void> create(String raw) async {
      final name = raw.trim();
      if (name.isEmpty) return;
      try {
        await repo.createPlaylist(name, trackIds: [tr.id]);
        if (!mounted) return;
        _name.clear();
        setState(() => msg = t('music.added', {'name': name}));
      } catch (e) {
        if (!mounted) return;
        setState(() => msg = friendlyError(e, t));
      }
      refreshMusic(ref);
    }

    Future<void> opinion(String o) async {
      try {
        await repo.opinion(tr, tr.opinion == o ? null : o, mood: widget.mood);
      } catch (e) {
        if (mounted) setState(() => msg = friendlyError(e, t));
        return;
      }
      if (!context.mounted) return;
      refreshMusic(ref);
      Navigator.of(context).pop();
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + sheetBottomInset(context)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr.title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilterChip(selected: tr.opinion == 'helped', label: Text('🌱 ${t('music.track.helped')}'), onSelected: (_) => opinion('helped')),
          FilterChip(selected: tr.opinion == 'not_for_me', label: Text('🙅 ${t('music.track.notForMe')}'), onSelected: (_) => opinion('not_for_me')),
        ]),
        const SizedBox(height: 16),
        Text(t('music.addToPlaylist'), style: const TextStyle(fontWeight: FontWeight.w600)),
        if (msg != null) Padding(padding: const EdgeInsets.only(top: 4), child: Semantics(liveRegion: true, child: Text(msg!, style: const TextStyle(color: MpColors.sage)))),
        const SizedBox(height: 4),
        Row(children: [
          Expanded(child: TextField(controller: _name, maxLength: 60, decoration: InputDecoration(labelText: t('music.newPlaylist'), counterText: ''))),
          const SizedBox(width: 8),
          FilledButton.tonal(onPressed: () => create(_name.text), child: Text(t('common.add'))),
        ]),
        lists.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => Text(t('common.error')),
          data: (l) {
            final taken = {for (final pl in l.mine) pl.name.toLowerCase()};
            final ideas = [for (final k in playlistSuggestions) t('music.playlist.suggest.$k')].where((n) => !taken.contains(n.toLowerCase())).toList();
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (ideas.isNotEmpty) ...[
                Text(t('music.playlist.suggestions'), style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 4),
                Wrap(spacing: 8, runSpacing: 8, children: [for (final n in ideas) ActionChip(label: Text(n), onPressed: () => create(n))]),
                const SizedBox(height: 8),
              ],
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final pl in l.mine)
                  Semantics(
                    label: pl.hasSong ? '${pl.name}, ${t('music.playlist.hasSong')}' : null,
                    child: ActionChip(
                      avatar: pl.hasSong ? const Icon(Icons.check_rounded, size: 18, color: MpColors.sage) : null,
                      label: Text('${pl.coverEmoji ?? '🎵'} ${pl.name}'),
                      onPressed: () async {
                        if (pl.hasSong) {
                          setState(() => msg = t('music.alreadyThere', {'name': pl.name}));
                          return;
                        }
                        String result;
                        try {
                          final added = await repo.addToPlaylist(pl.id, tr.id);
                          result = added ? t('music.added', {'name': pl.name}) : t('music.alreadyThere', {'name': pl.name});
                        } catch (e) {
                          result = friendlyError(e, t);
                        }
                        if (!mounted) return;
                        setState(() => msg = result);
                        refreshMusic(ref);
                      },
                    ),
                  ),
              ]),
            ]);
          },
        ),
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
  bool all = false;

  static String? _known(String? m) => const ['low', 'anxious', 'angry', 'tired', 'neutral', 'happy'].contains(m) ? m : null;

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final moods = ref.watch(musicMoodsProvider);
    return moods.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(friendlyError(e, t))),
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
                    all = false;
                  }),
                ),
            ]),
            const SizedBox(height: 12),
            const ContinueListening(),
            mix.when(
              loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
              error: (e, _) => Text(friendlyError(e, t)),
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
                  for (final tr in all ? m.tracks : m.tracks.take(10)) TrackRow(track: tr, mood: chosen, onPlay: () => playFrom(ref, m.tracks, tr, mood: chosen, fallback: m.fallback)),
                  if (!all && m.tracks.length > 10)
                    Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => setState(() => all = true), child: Text(t('music.home.showAll', {'count': m.tracks.length})))),
                ]);
              },
            ),
            const SizedBox(height: 24),
            Semantics(header: true, child: Text(t('music.home.browse'), style: Theme.of(context).textTheme.titleMedium)),
            const SizedBox(height: 8),
            CategoryChips(onPick: (c) => openCategory(context, c)),
            const AllDownNote(),
            for (final id in musicRows) HomeRow(id: id),
            const RecentRow(),
            const SizedBox(height: 24),
            const _LibraryShortcut(),
          ],
        );
      },
    );
  }
}

/// My Library: song and playlist counts; each opens its tab.
class _LibraryShortcut extends ConsumerWidget {
  const _LibraryShortcut();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final saved = ref.watch(musicLibraryCountProvider).valueOrNull ?? 0;
    final lists = ref.watch(musicPlaylistsProvider).valueOrNull?.mine.length ?? 0;
    final tabs = DefaultTabController.maybeOf(context);
    void open(int lib) {
      ref.read(musicLibTabProvider.notifier).state = lib;
      tabs?.animateTo(1);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(header: true, child: Text(t('music.home.library'), style: Theme.of(context).textTheme.titleMedium)),
      const SizedBox(height: 8),
      Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          minVerticalPadding: 12,
          leading: CircleAvatar(backgroundColor: MpColors.sageLight, child: Icon(Icons.favorite_rounded, color: MpColors.roseText(context))),
          title: Text(t('music.library.songs'), style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(songs(t, saved)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => open(0),
        ),
      ),
      Card(
        child: ListTile(
          minVerticalPadding: 12,
          leading: const CircleAvatar(backgroundColor: MpColors.sageLight, child: Text('🎵')),
          title: Text(t('music.tabs.playlists'), style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(t('music.home.playlistCount_other', {'count': lists})),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => open(1),
        ),
      ),
    ]);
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

// ───────────── My Library ─────────────

/// My Library: Songs · Playlists · Recently Played.
class LibraryTab extends ConsumerStatefulWidget {
  const LibraryTab({super.key, this.initialIndex = 0, required this.onFindMusic});
  final int initialIndex;
  final VoidCallback onFindMusic;
  @override
  ConsumerState<LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends ConsumerState<LibraryTab> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this, initialIndex: ref.read(musicLibTabProvider) ?? widget.initialIndex);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    ref.listen(musicLibTabProvider, (_, i) {
      if (i != null) _tabs.animateTo(i);
    });
    // Large text: the tabs scroll sideways instead of wrapping out of the bar.
    final large = MediaQuery.textScalerOf(context).scale(14) > 18;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TabBar(controller: _tabs, isScrollable: large, tabAlignment: large ? TabAlignment.start : null, tabs: [
        Tab(text: t('music.library.songs')),
        Tab(text: t('music.library.playlists')),
        Tab(text: t('music.library.recent')),
      ]),
      Expanded(
        child: TabBarView(controller: _tabs, children: [
          SongsView(onFindMusic: widget.onFindMusic),
          const PlaylistsTab(),
          const RecentView(),
        ]),
      ),
    ]);
  }
}

const _undoTime = Duration(seconds: 10);

/// A list whose song rows are built only as they come into view (smooth with hundreds of songs).
ListView _rowList({required EdgeInsets padding, List<Widget> head = const [], required int count, required Widget Function(int i) row, List<Widget> tail = const []}) =>
    ListView.builder(
      padding: padding,
      itemCount: head.length + count + tail.length,
      itemBuilder: (_, i) {
        if (i < head.length) return head[i];
        i -= head.length;
        return i < count ? row(i) : tail[i - count];
      },
    );

/// Saved songs: sort, filter, pages of 50 while scrolling, remove with a 10-second Undo, unavailable songs
/// greyed with Remove.
class SongsView extends ConsumerStatefulWidget {
  const SongsView({super.key, required this.onFindMusic});
  final VoidCallback onFindMusic;
  @override
  ConsumerState<SongsView> createState() => _SongsViewState();
}

class _SongsViewState extends ConsumerState<SongsView> {
  final _filter = TextEditingController();
  Timer? _typing;
  String sort = 'newest';
  String q = '';
  final items = <Track>[];
  final hidden = <String>{};
  String? cursor;
  bool loading = false, started = false, done = false;
  Object? error;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _typing?.cancel();
    _filter.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final seq = ++_seq;
    setState(() {
      items.clear();
      hidden.clear();
      loading = false; // an older request still running is ignored (see _seq)
      cursor = null;
      done = false;
      error = null;
      started = false;
    });
    await _more(seq);
  }

  Future<void> _more([int? seq]) async {
    final mine = seq ?? _seq;
    if (loading || done) return;
    setState(() => loading = true);
    try {
      final page = await ref.read(musicRepoProvider).library(sort: sort, q: q, cursor: cursor);
      if (mine != _seq || !mounted) return;
      setState(() {
        final have = {for (final x in items) x.id};
        items.addAll(page.items.where((x) => have.add(x.id)));
        cursor = page.nextCursor;
        done = page.nextCursor == null;
        started = true;
      });
    } catch (e) {
      if (mine == _seq && mounted) setState(() => error = e);
    } finally {
      if (mine == _seq && mounted) setState(() => loading = false);
    }
  }

  void _filterChanged(String v) {
    _typing?.cancel();
    _typing = Timer(const Duration(milliseconds: 300), () {
      q = v.trim();
      _reload();
    });
  }

  /// The row goes at once; the server follows. Undo saves it again; a failure puts it back.
  Future<void> _remove(Track tr) async {
    final t = ref.read(tProvider);
    final repo = ref.read(musicRepoProvider);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => hidden.add(tr.id));
    try {
      await repo.setInLibrary(tr.ref, false);
    } catch (_) {
      if (mounted) setState(() => hidden.remove(tr.id));
      messenger.showSnackBar(SnackBar(content: Text(t('music.library.saveFailed'))));
      return;
    }
    // The cursor counts rows: one fewer on the server, so the next page doesn't skip a song.
    final at = int.tryParse(cursor ?? '');
    if (at != null && at > 0) cursor = '${at - 1}';
    if (!mounted) return;
    ref.invalidate(musicFavouritesProvider);
    ref.invalidate(musicLibraryCountProvider);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      duration: _undoTime,
      content: Text(t('music.library.removed', {'title': tr.title})),
      action: SnackBarAction(
        label: t('music.library.undo'),
        onPressed: () async {
          try {
            await repo.setInLibrary(tr.ref, true);
          } catch (_) {
            messenger.showSnackBar(SnackBar(content: Text(t('music.library.saveFailed'))));
            return;
          }
          if (!mounted) return;
          if (items.any((x) => x.id == tr.id)) {
            setState(() => hidden.remove(tr.id));
          } else {
            _reload();
          }
          ref.invalidate(musicFavouritesProvider);
          ref.invalidate(musicLibraryCountProvider);
        },
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    ref.listen(musicLibraryVersionProvider, (_, __) => _reload());
    final p = ref.read(musicPlayerProvider.notifier);
    final list = [for (final x in items) if (!hidden.contains(x.id)) x];
    final playable = [for (final x in list) if (x.playable) x];
    final empty = started && done && q.isEmpty && list.isEmpty;

    final rows = !empty && started;
    final head = <Widget>[
      if (!started && error == null)
        const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
      else if (error != null && items.isEmpty)
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(listError(t, error!)),
          TextButton(onPressed: _reload, child: Text(t('music.home.retry'))),
        ])
      else if (empty)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              const ExcludeSemantics(child: Text('🎧', style: TextStyle(fontSize: 36))),
              const SizedBox(height: 8),
              Text(t('music.library.empty'), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: widget.onFindMusic, child: Text(t('music.library.findMusic'))),
            ]),
          ),
        )
      else ...[
        TextField(
          controller: _filter,
          maxLength: 100,
          onChanged: _filterChanged,
          decoration: InputDecoration(labelText: t('music.library.filter'), counterText: '', prefixIcon: const Icon(Icons.filter_list_rounded)),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text(t('music.library.sort')),
          for (final o in const ['newest', 'az'])
            ChoiceChip(
              label: Text(t(o == 'az' ? 'music.library.az' : 'music.library.newest')),
              selected: sort == o,
              onSelected: (_) {
                if (sort == o) return;
                sort = o;
                _reload();
              },
            ),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(onPressed: playable.isEmpty ? null : () => p.play(playable), icon: const Icon(Icons.play_arrow_rounded), label: Text(t('music.playAll'))),
          FilledButton.tonalIcon(onPressed: playable.isEmpty ? null : () => p.play(playable, shuffle: true), icon: const Icon(Icons.shuffle_rounded), label: Text(t('music.shuffle'))),
        ]),
        const SizedBox(height: 8),
        if (list.isEmpty && started) Text(t('music.library.noMatch', {'q': q})),
      ],
    ];
    Widget row(Track tr) => tr.available
        ? TrackRow(key: ValueKey(tr.id), track: tr.copyWith(favourite: true), onPlay: () => playFrom(ref, playable, tr), onHeart: () => _remove(tr))
        : UnavailableRow(key: ValueKey(tr.id), track: tr, onRemove: () => _remove(tr));
    final tail = <Widget>[
      if (rows) ...[
        if (loading) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
      ],
      const SizedBox(height: 20),
      const AddYoutubeCard(),
    ];
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < 600 && !done && !loading && error == null && started) _more();
        return false;
      },
      child: _rowList(padding: const EdgeInsets.fromLTRB(16, 16, 16, 120), head: head, count: rows ? list.length : 0, row: (i) => row(list[i]), tail: tail),
    );
  }
}

/// A saved song the provider removed: its saved name, "Unavailable" and Remove (never removed by itself).
class UnavailableRow extends ConsumerWidget {
  const UnavailableRow({super.key, required this.track, this.onRemove, this.trailing});
  final Track track;
  final Widget? trailing;
  final VoidCallback? onRemove;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
        child: Row(children: [
          ExcludeSemantics(child: Icon(Icons.music_off_rounded, color: muted)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(track.title.isEmpty ? t('music.library.unavailable') : track.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, color: muted)),
              Text([if (track.artist.isNotEmpty) track.artist, t('music.library.unavailable')].join(' · '), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted)),
            ]),
          ),
          if (trailing != null) trailing!,
          if (onRemove != null)
            TextButton(onPressed: onRemove, child: Text(t('music.library.remove'), semanticsLabel: t('music.library.removeSong', {'title': track.title}))),
        ]),
      ),
    );
  }
}

/// Save a YouTube link (it plays in YouTube's own player).
class AddYoutubeCard extends ConsumerStatefulWidget {
  const AddYoutubeCard({super.key});
  @override
  ConsumerState<AddYoutubeCard> createState() => _AddYoutubeCardState();
}

class _AddYoutubeCardState extends ConsumerState<AddYoutubeCard> {
  final _link = TextEditingController();
  String? linkError;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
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
      final m = friendlyError(e, t);
      if (mounted) setState(() => linkError = m.contains('YouTube') || m == t('common.error') ? t('music.youtube.invalid') : m);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(t('music.addSong'), style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 4),
      Text(t('music.home.addSongHint'), style: Theme.of(context).textTheme.bodySmall),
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
    ]);
  }
}

/// Recently Played: the latest 50, Play all and Clear history.
class RecentView extends ConsumerWidget {
  const RecentView({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final recent = ref.watch(musicRecentProvider);
    final p = ref.read(musicPlayerProvider.notifier);
    return recent.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(listError(t, e))),
      data: (list) {
        if (list.isEmpty) return Padding(padding: const EdgeInsets.all(20), child: Text(t('music.library.recentEmpty')));
        final playable = [for (final x in list) if (x.playable) x];
        return _rowList(padding: const EdgeInsets.fromLTRB(16, 16, 16, 120), head: [
          Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.spaceBetween, children: [
            FilledButton.icon(onPressed: playable.isEmpty ? null : () => p.play(playable), icon: const Icon(Icons.play_arrow_rounded), label: Text(t('music.playAll'))),
            TextButton(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    content: Text(t('music.library.confirmClear')),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('common.cancel'))),
                      FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('music.library.clearHistory'))),
                    ],
                  ),
                );
                if (ok != true || !context.mounted) return;
                try {
                  await ref.read(musicRepoProvider).clearRecent();
                } catch (e) {
                  if (context.mounted) _toast(context, friendlyError(e, t));
                  return;
                }
                if (context.mounted) ref.invalidate(musicRecentProvider);
              },
              child: Text(t('music.library.clearHistory')),
            ),
          ]),
          const SizedBox(height: 8),
        ], count: list.length, row: (i) {
          final tr = list[i];
          return tr.available
              ? TrackRow(key: ValueKey(tr.id), track: tr, onPlay: () => playFrom(ref, playable, tr))
              : UnavailableRow(key: ValueKey(tr.id), track: tr);
        });
      },
    );
  }
}

/// The last song played, to pick up again (with the rest of Recently Played after it).
class ContinueListening extends ConsumerWidget {
  const ContinueListening({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final list = [for (final x in ref.watch(musicRecentProvider).valueOrNull ?? const <Track>[]) if (x.playable) x];
    final playingId = ref.watch(musicPlayerProvider.select((s) => s.track?.id));
    if (list.isEmpty || list.first.id == playingId) return const SizedBox.shrink();
    final last = list.first;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(header: true, child: Text(t('music.library.continue'), style: Theme.of(context).textTheme.titleMedium)),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            minVerticalPadding: 12,
            leading: TrackArt(last, size: 48),
            title: Text(last.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(last.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.play_circle_fill_rounded, color: MpColors.sage, size: 36),
            onTap: () => ref.read(musicPlayerProvider.notifier).play(list, startId: last.id),
          ),
        ),
      ]),
    );
  }
}

/// Home's Recently Played row (10, with See all).
class RecentRow extends ConsumerWidget {
  const RecentRow({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final all = ref.watch(musicRecentProvider).valueOrNull ?? const <Track>[];
    final shown = [for (final x in all) if (x.available) x].take(10).toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    final playable = [for (final x in all) if (x.playable) x];
    final name = t('music.library.recent');
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Semantics(header: true, child: Text(name, style: Theme.of(context).textTheme.titleMedium))),
          TextButton(
            onPressed: () {
              ref.read(musicLibTabProvider.notifier).state = 2;
              DefaultTabController.maybeOf(context)?.animateTo(1);
            },
            child: Text(t('music.home.seeAll'), semanticsLabel: t('music.home.seeAllOf', {'name': name})),
          ),
        ]),
        SizedBox(
          height: 190,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: shown.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final tr = shown[i];
              return SizedBox(
                width: 132,
                child: Semantics(
                  button: true,
                  label: tr.isYoutube ? '${t('music.openYoutube')}: ${tr.title}' : t('music.track.play', {'title': tr.title}),
                  excludeSemantics: true,
                  onTap: () => playFrom(ref, playable, tr),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => playFrom(ref, playable, tr),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      TrackArt(tr, size: 132),
                      const SizedBox(height: 6),
                      Text(tr.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(tr.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
      ]),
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
      error: (e, _) => Center(child: Text(friendlyError(e, t))),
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
                  if (context.mounted) _toast(context, friendlyError(e, t));
                }
                refreshMusic(ref);
              },
              child: Text(t('music.playlist.create')),
            ),
          ]),
          Builder(builder: (context) {
            final taken = {for (final pl in l.mine) pl.name.toLowerCase()};
            final ideas = [for (final k in playlistSuggestions) t('music.playlist.suggest.$k')].where((n) => !taken.contains(n.toLowerCase())).toList();
            if (ideas.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(t('music.playlist.suggestions'), style: Theme.of(context).textTheme.bodySmall),
                for (final n in ideas)
                  ActionChip(
                    label: Text(n),
                    onPressed: () => setState(() {
                      _name.text = n;
                      _name.selection = TextSelection.collapsed(offset: n.length);
                    }),
                  ),
              ]),
            );
          }),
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
                      try {
                        await repo.createPlaylist(lang == 'bn' ? s.nameBn : s.name, fromStarter: s.key);
                      } catch (e) {
                        if (context.mounted) _toast(context, friendlyError(e, t));
                        return;
                      }
                      if (!context.mounted) return;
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
    try {
      await ref.read(musicRepoProvider).moveItem(widget.id, x.id, to);
    } catch (_) {
      ref.invalidate(musicPlaylistProvider(widget.id));
    }
  }

  Future<void> _remove(Track tr) async {
    final t = ref.read(tProvider);
    final at = order!.indexWhere((x) => x.id == tr.id);
    final repo = ref.read(musicRepoProvider);
    final messenger = ScaffoldMessenger.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    final before = order;
    setState(() => order = order!.where((x) => x.id != tr.id).toList());
    try {
      await repo.removeFromPlaylist(widget.id, tr.id);
    } catch (e) {
      if (mounted) setState(() => order = before);
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(e, t))));
      return;
    }
    container.invalidate(musicPlaylistsProvider);
    if (!mounted) return;
    messenger.showSnackBar(SnackBar(
      content: Text(t('music.playlist.removed', {'title': tr.title})),
      action: SnackBarAction(
        label: t('music.playlist.undo'),
        onPressed: () async {
          try {
            await repo.addToPlaylist(widget.id, tr.id);
            await repo.moveItem(widget.id, tr.id, at);
          } catch (e) {
            messenger.showSnackBar(SnackBar(content: Text(friendlyError(e, t))));
          }
          container.invalidate(musicPlaylistProvider(widget.id));
          container.invalidate(musicPlaylistsProvider);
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
    if (name == null || name.isEmpty || !mounted) return;
    try {
      await ref.read(musicRepoProvider).renamePlaylist(widget.id, name);
    } catch (e) {
      if (mounted) _toast(context, friendlyError(e, t));
      return;
    }
    if (!mounted) return;
    ref.invalidate(musicPlaylistProvider(widget.id));
    ref.invalidate(musicPlaylistsProvider);
  }

  Future<void> _delete(PlaylistInfo info) async {
    final t = ref.read(tProvider);
    final messenger = ScaffoldMessenger.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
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
    final repo = ref.read(musicRepoProvider);
    try {
      await repo.deletePlaylist(widget.id);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(e, t))));
      return;
    }
    container.invalidate(musicPlaylistsProvider);
    messenger.showSnackBar(SnackBar(
      duration: _undoTime,
      content: Text(t('music.playlist.deleted', {'name': info.name})),
      action: SnackBarAction(
        label: t('music.playlist.undo'),
        onPressed: () async {
          try {
            await repo.restorePlaylist(info.id);
          } catch (e) {
            messenger.showSnackBar(SnackBar(content: Text(friendlyError(e, t))));
          }
          container.invalidate(musicPlaylistsProvider);
        },
      ),
    ));
    if (mounted) context.canPop() ? context.pop() : context.go('/music');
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
      error: (e, _) => Center(child: Text(friendlyError(e, t))),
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
            FilledButton.icon(onPressed: list.any((x) => x.playable) ? () => p.play([for (final x in list) if (x.playable) x], mood: d.info.mood) : null, icon: const Icon(Icons.play_arrow_rounded), label: Text(t('music.playAll'))),
            FilledButton.tonalIcon(onPressed: list.any((x) => x.playable) ? () => p.play([for (final x in list) if (x.playable) x], shuffle: true, mood: d.info.mood) : null, icon: const Icon(Icons.shuffle_rounded), label: Text(t('music.shuffle'))),
            OutlinedButton(onPressed: list.length < 2 ? null : () => setState(() => reorder = !reorder), child: Text(reorder ? t('music.playlist.done') : t('music.playlist.reorder'))),
            TextButton(onPressed: () => _rename(d.info), child: Text(t('music.playlist.rename'))),
            TextButton(onPressed: () => _delete(d.info), style: TextButton.styleFrom(foregroundColor: MpColors.roseText(context)), child: Text(t('music.playlist.delete'))),
          ]),
          const SizedBox(height: 8),
          if (list.isEmpty) Text(t('music.playlist.empty')),
        ]);

        Widget row(int i) {
          final tr = list[i];
          final trailing = reorder
                ? Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(onPressed: i == 0 ? null : () => _move(i, i - 1), tooltip: t('music.playlist.up', {'title': tr.title}), icon: const Icon(Icons.arrow_upward_rounded)),
                    IconButton(onPressed: i == list.length - 1 ? null : () => _move(i, i + 1), tooltip: t('music.playlist.down', {'title': tr.title}), icon: const Icon(Icons.arrow_downward_rounded)),
                  ])
                : IconButton(onPressed: () => _remove(tr), tooltip: t('music.playlist.remove', {'title': tr.title}), icon: const Icon(Icons.close_rounded));
          if (!tr.available) return UnavailableRow(key: ValueKey(tr.id), track: tr, trailing: trailing);
          return TrackRow(
            key: ValueKey(tr.id),
            track: tr,
            mood: d.info.mood,
            onPlay: () => playFrom(ref, [for (final x in list) if (x.playable || x.id == tr.id) x], tr, mood: d.info.mood),
            trailing: trailing,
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
        return _rowList(padding: const EdgeInsets.fromLTRB(16, 8, 16, 120), head: [header], count: list.length, row: row);
      },
    );
  }
}
