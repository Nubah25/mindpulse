import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart' show ApiException;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import 'music_api.dart';
import 'music_screen.dart' show TrackMenu;
import 'player.dart';

/// The large catalogue on the Music screen (phase 2 of the Music update): home rows, See all pages,
/// search, and the song row every list uses (cover · name · artist · Play · ♡ · ⋯). Same words, icons and
/// order as the web.

/// A calm, short message for any list error (never raw error text).
String listError(Translate t, Object e) {
  if (e is ApiException) {
    if (e.code == 0) return t('music.home.offline');
    if (e.code == 429) return t('music.home.busy');
    if (e.code == 503) return t('music.home.allDown');
  }
  return t('music.home.rowError');
}

bool _onlyBundled(List<Item> items) => items.isNotEmpty && items.every((x) => x.isBundled);

/// The song now being prepared to play (spinner on its Play button).
final musicPreparingProvider = StateProvider<String?>((_) => null);

/// Play [items] from [start] on (that song and the ones after it, at most 50).
Future<void> playItems(WidgetRef ref, BuildContext context, List<Item> items, Item start) async {
  final t = ref.read(tProvider);
  final from = items.indexWhere((x) => x.ref == start.ref).clamp(0, items.length);
  final refs = [for (final x in items.skip(from).take(50)) x.ref];
  final messenger = ScaffoldMessenger.maybeOf(context);
  ref.read(musicPreparingProvider.notifier).state = start.ref;
  try {
    final tracks = await ref.read(musicRepoProvider).resolve(refs);
    if (tracks.isEmpty) {
      messenger?.showSnackBar(SnackBar(content: Text(t('music.home.unavailable'))));
    } else {
      // The songs after the first 50 follow, 50 at a time, as the queue nears its end.
      var next = from + refs.length;
      final repo = ref.read(musicRepoProvider);
      Future<List<Track>> more() async {
        final batch = [for (final x in items.skip(next).take(50)) x.ref];
        next += batch.length;
        return batch.isEmpty ? const [] : repo.resolve(batch);
      }
      ref.read(musicPlayerProvider.notifier).play(tracks, more: more);
    }
  } catch (e) {
    messenger?.showSnackBar(SnackBar(content: Text(e is ApiException && e.code == 429 ? t('music.home.busy') : t('music.home.unavailable'))));
  } finally {
    if (ref.read(musicPreparingProvider) == start.ref) ref.read(musicPreparingProvider.notifier).state = null;
  }
}

/// The cover, or a soft gradient in the app's colours when there is none or it fails to load.
class ItemCover extends StatelessWidget {
  const ItemCover(this.item, {super.key, this.size = 56});
  final Item item;
  final double size;
  static const _tones = [
    [MpColors.sageLight, Color(0xFFDDEFF8)],
    [Color(0xFFFBEFD5), Color(0xFFFDE5D3)],
    [Color(0xFFDDEFF8), Color(0xFFDDF3E6)],
  ];

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(size > 100 ? 20 : 14);
    final tone = _tones[item.ref.codeUnits.fold<int>(0, (n, c) => n + c) % 3];
    final placeholder = ExcludeSemantics(
      child: Container(
        width: size, height: size,
        decoration: BoxDecoration(borderRadius: r, gradient: LinearGradient(colors: tone, begin: Alignment.topLeft, end: Alignment.bottomRight)),
        alignment: Alignment.center,
        child: Icon(Icons.music_note_rounded, size: size * 0.4, color: MpColors.sage),
      ),
    );
    final url = item.artworkUrl;
    if (url == null || url.isEmpty) return placeholder;
    return ClipRRect(
      borderRadius: r,
      child: Image.network(url, width: size, height: size, fit: BoxFit.cover, cacheWidth: (size * 2).round(), errorBuilder: (_, __, ___) => placeholder),
    );
  }
}

/// ♡ / ♥ for a catalogue song, shown at once and rolled back if saving fails.
class LibraryHeart extends ConsumerStatefulWidget {
  const LibraryHeart({super.key, required this.item});
  final Item item;
  @override
  ConsumerState<LibraryHeart> createState() => _LibraryHeartState();
}

class _LibraryHeartState extends ConsumerState<LibraryHeart> {
  /// Tapped here and not yet confirmed by a fresh read of My Library.
  bool? _mine;

  @override
  void didUpdateWidget(LibraryHeart old) {
    super.didUpdateWidget(old);
    if (old.item.ref != widget.item.ref) _mine = null;
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final title = widget.item.title;
    // My Library as the server has it now (a change on another device shows here); until it is read,
    // what the list said when it loaded.
    final refs = ref.watch(musicLibraryRefsProvider).valueOrNull;
    ref.listen(musicLibraryRefsProvider, (_, next) {
      if (next.hasValue && !next.isLoading && _mine != null && mounted) setState(() => _mine = null);
    });
    final on = _mine ?? refs?.contains(widget.item.ref) ?? widget.item.inLibrary;
    return IconButton(
      tooltip: on ? t('music.home.inLibrary', {'title': title}) : t('music.home.addLibrary', {'title': title}),
      isSelected: on,
      icon: Icon(on ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: on ? MpColors.roseText(context) : null),
      onPressed: () async {
        final next = !on;
        setState(() => _mine = next);
        try {
          await ref.read(musicRepoProvider).setInLibrary(widget.item.ref, next);
          ref.invalidate(musicFavouritesProvider);
          ref.invalidate(musicLibraryRefsProvider);
        } catch (_) {
          if (!mounted) return;
          setState(() => _mine = !next);
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(t('music.home.unavailable'))));
        }
      },
    );
  }
}

/// A search or category result: cover · name · artist · Play · ♡ · ⋯ More options.
class ItemTile extends ConsumerWidget {
  const ItemTile({super.key, required this.item, required this.list});
  final Item item;
  final List<Item> list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final busy = ref.watch(musicPreparingProvider) == item.ref;
    final sub = [item.artist, if (item.durationSec > 0) fmtDuration(Duration(seconds: item.durationSec))].join(' · ');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Row(children: [
          ItemCover(item),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          IconButton.filled(
            tooltip: t('music.track.play', {'title': item.title}),
            onPressed: busy ? null : () => playItems(ref, context, list, item),
            icon: busy
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.play_arrow_rounded),
          ),
          LibraryHeart(item: item),
          IconButton(
            tooltip: t('music.track.more', {'title': item.title}),
            icon: const Icon(Icons.more_vert_rounded),
            onPressed: () => showModalBottomSheet<void>(context: context, showDragHandle: true, builder: (_) => ItemMenu(item: item)),
          ),
        ]),
      ),
    );
  }
}

/// More options: add to playlist, view on the provider, copy link, credits.
class ItemMenu extends ConsumerWidget {
  const ItemMenu({super.key, required this.item});
  final Item item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(item.title, style: Theme.of(context).textTheme.titleMedium)),
          ListTile(
            leading: const Icon(Icons.playlist_add_rounded),
            title: Text(t('music.addToPlaylist')),
            onTap: () async {
              final nav = Navigator.of(context);
              final tracks = await ref.read(musicRepoProvider).resolve([item.ref]).catchError((_) => <Track>[]);
              nav.pop();
              if (tracks.isEmpty || !nav.context.mounted) return;
              await showModalBottomSheet<void>(context: nav.context, isScrollControlled: true, showDragHandle: true, builder: (_) => TrackMenu(track: tracks.first));
            },
          ),
          if (item.providerUrl.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.open_in_new_rounded),
              title: Text(t('music.home.viewOn', {'provider': item.providerName})),
              onTap: () => launchUrl(Uri.parse(item.providerUrl), mode: LaunchMode.externalApplication),
            ),
          if (item.providerUrl.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.link_rounded),
              title: Text(t('music.home.share')),
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: item.providerUrl));
                if (!context.mounted) return;
                Navigator.of(context).pop();
                ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(t('music.home.copied'))));
              },
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              [t('music.home.credits', {'artist': item.artist, 'provider': item.providerName}), if (item.licenceLabel != null) item.licenceLabel!].join(' · '),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ]),
      ),
    );
  }
}

/// Category chips (home, empty search, before typing).
class CategoryChips extends ConsumerWidget {
  const CategoryChips({super.key, required this.onPick});
  final void Function(String id) onPick;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final c in musicCategories) ActionChip(label: Text(t('music.home.chip.$c')), onPressed: () => onPick(c)),
    ]);
  }
}

void openCategory(BuildContext context, String id) => context.push('/music/category/$id');

// ───────────── Home rows ─────────────

/// One home row: ~10 songs and "See all". Loads, fails and retries on its own; it starts loading when the
/// list builds it, i.e. as it comes near the screen.
class HomeRow extends ConsumerWidget {
  const HomeRow({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final row = ref.watch(musicRowProvider(id));
    final name = t('music.home.row.$id');
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Semantics(header: true, child: Text(name, style: Theme.of(context).textTheme.titleMedium))),
          TextButton(
            onPressed: () => openCategory(context, id),
            child: Semantics(label: t('music.home.seeAllOf', {'name': name}), excludeSemantics: true, child: Text(t('music.home.seeAll'))),
          ),
        ]),
        const SizedBox(height: 4),
        row.when(
          loading: () => SizedBox(height: 196, child: ListView.separated(
            scrollDirection: Axis.horizontal, itemCount: 4, physics: const NeverScrollableScrollPhysics(),
            separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, __) => const _CardSkeleton(),
          )),
          error: (e, _) => Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(children: [
                Expanded(child: Text(listError(t, e))),
                TextButton(onPressed: () => ref.invalidate(musicRowProvider(id)), child: Text(t('music.home.retry'))),
              ]),
            ),
          ),
          data: (page) => SizedBox(
            height: 196,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: page.items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) => _ItemCard(item: page.items[i], list: page.items),
            ),
          ),
        ),
      ]),
    );
  }
}

/// The note shown once (above the rows) when every provider is down and rows show our own calm tracks.
class AllDownNote extends ConsumerWidget {
  const AllDownNote({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final down = musicRows.any((id) => _onlyBundled(ref.watch(musicRowProvider(id)).valueOrNull?.items ?? const []));
    if (!down) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(top: 16), child: Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(t('music.home.allDown')))));
  }
}

class _ItemCard extends ConsumerWidget {
  const _ItemCard({required this.item, required this.list});
  final Item item;
  final List<Item> list;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final busy = ref.watch(musicPreparingProvider) == item.ref;
    return SizedBox(
      width: 140,
      child: Semantics(
        button: true,
        label: t('music.track.play', {'title': item.title}),
        excludeSemantics: true,
        onTap: busy ? null : () => playItems(ref, context, list, item),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: busy ? null : () => playItems(ref, context, list, item),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              ItemCover(item, size: 140),
              if (busy) const Positioned(right: 8, bottom: 8, child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5))),
            ]),
            const SizedBox(height: 6),
            Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(item.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
      ),
    );
  }
}

class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.surfaceContainerHighest;
    return ExcludeSemantics(
      child: SizedBox(width: 140, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 140, height: 140, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(20))),
        const SizedBox(height: 8),
        Container(width: 100, height: 12, color: c),
        const SizedBox(height: 6),
        Container(width: 60, height: 10, color: c),
      ])),
    );
  }
}

class _RowSkeleton extends StatelessWidget {
  const _RowSkeleton();
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.surfaceContainerHighest;
    return ExcludeSemantics(
      child: Column(children: [
        for (var i = 0; i < 6; i++)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Row(children: [
                Container(width: 56, height: 56, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(14))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(width: 160, height: 12, color: c),
                  const SizedBox(height: 8),
                  Container(width: 90, height: 10, color: c),
                ])),
              ]),
            ),
          ),
      ]),
    );
  }
}

// ───────────── Endless lists ─────────────

/// Pages of songs that load more as the person scrolls; a newer request always wins over an older one.
class _Pager {
  _Pager(this.fetch);
  final Future<ItemPage> Function(String? cursor) fetch;
  final items = <Item>[];
  final _seen = <String>{};
  String? cursor;
  bool done = false, loading = false, support = false, started = false;
  Object? error;
  int _gen = 0;

  Future<void> more(VoidCallback changed) async {
    if (loading || done) return;
    final gen = _gen;
    loading = true;
    error = null;
    changed();
    try {
      final p = await fetch(started ? cursor : null);
      if (gen != _gen) return;
      if (!started) support = p.support;
      started = true;
      for (final x in p.items) {
        if (_seen.add(x.ref)) items.add(x);
      }
      cursor = p.nextCursor;
      done = p.nextCursor == null;
    } catch (e) {
      if (gen != _gen) return;
      error = e;
    } finally {
      if (gen == _gen) {
        loading = false;
        changed();
      }
    }
  }

  void reset() {
    _gen++;
    items.clear();
    _seen.clear();
    cursor = null;
    done = loading = support = started = false;
    error = null;
  }
}

class _EndlessList extends ConsumerWidget {
  const _EndlessList({required this.pager, required this.onMore, this.header = const [], this.empty});
  final _Pager pager;
  final VoidCallback onMore;
  final List<Widget> header;
  final Widget? empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final items = pager.items;
    final firstLoad = !pager.started && pager.error == null;
    final footer = <Widget>[
      if (_onlyBundled(items)) Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(t('music.home.allDown')))),
    ];
    final tail = firstLoad
        ? const _RowSkeleton()
        : pager.error != null
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(children: [
                  Expanded(child: Text(listError(t, pager.error!))),
                  TextButton(onPressed: onMore, child: Text(t('music.home.retry'))),
                ]),
              )
            : pager.loading
                ? Padding(padding: const EdgeInsets.all(16), child: Center(child: Semantics(label: t('music.home.loadingMore'), child: const CircularProgressIndicator())))
                : items.isEmpty
                    ? (empty ?? const SizedBox.shrink())
                    : const SizedBox.shrink();
    final count = header.length + footer.length + items.length + 1;
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < 800 && !pager.done && !pager.loading && pager.error == null) onMore();
        return false;
      },
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        itemCount: count,
        itemBuilder: (_, i) {
          if (i < header.length) return header[i];
          i -= header.length;
          if (i < footer.length) return footer[i];
          i -= footer.length;
          if (i < items.length) return ItemTile(key: ValueKey(items[i].ref), item: items[i], list: items);
          return tail;
        },
      ),
    );
  }
}

/// "See all": a category (or Trending) that keeps going as the person scrolls.
class CategoryScreen extends ConsumerStatefulWidget {
  const CategoryScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends ConsumerState<CategoryScreen> {
  late final _Pager pager = _Pager((c) => ref.read(musicRepoProvider).rowPage(widget.id, cursor: c));

  @override
  void initState() {
    super.initState();
    _more();
  }

  void _more() => pager.more(() { if (mounted) setState(() {}); });

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    return _EndlessList(pager: pager, onMore: _more, header: [
      Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back_rounded), label: Text(t('music.home.back')))),
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Semantics(header: true, child: Text(t('music.home.row.${widget.id}'), style: Theme.of(context).textTheme.headlineSmall)),
      ),
    ]);
  }
}

// ───────────── Search ─────────────

const musicFilters = ['all', 'calm', 'sleep', 'focus', 'happy', 'instrumental'];
const _recentKey = 'mindpulse.music.recentSearches';

/// Recent searches stay on this phone only.
Future<List<String>> readRecentSearches() async => (await SharedPreferences.getInstance()).getStringList(_recentKey) ?? const [];
Future<void> rememberSearch(String q) async {
  final p = await SharedPreferences.getInstance();
  final list = [q, ...(p.getStringList(_recentKey) ?? const <String>[]).where((x) => x.toLowerCase() != q.toLowerCase())].take(8).toList();
  await p.setStringList(_recentKey, list);
}
Future<void> clearRecentSearches() async => (await SharedPreferences.getInstance()).remove(_recentKey);

/// Results for [term] (already debounced). [settled]: Enter pressed or typing paused (Jamendo joins, the
/// server runs its crisis check). A changed term, filter or settled state starts over, dropping older answers.
class SearchResults extends ConsumerStatefulWidget {
  const SearchResults({super.key, required this.term, required this.settled, required this.onPick});
  final String term;
  final bool settled;
  final void Function(String category) onPick;
  @override
  ConsumerState<SearchResults> createState() => _SearchResultsState();
}

class _SearchResultsState extends ConsumerState<SearchResults> {
  String filter = 'all';
  late final _Pager pager = _Pager((c) => ref.read(musicRepoProvider).searchPage(widget.term, cursor: c, settled: widget.settled, filter: filter));

  @override
  void initState() {
    super.initState();
    _more();
  }

  @override
  void didUpdateWidget(SearchResults old) {
    super.didUpdateWidget(old);
    if (old.term != widget.term || old.settled != widget.settled) _restart();
  }

  void _restart() {
    pager.reset();
    _more();
  }

  Future<void> _more() async {
    await pager.more(() { if (mounted) setState(() {}); });
    if (widget.settled && pager.items.isNotEmpty) unawaited(rememberSearch(widget.term));
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    return _EndlessList(
      pager: pager,
      onMore: _more,
      header: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final f in musicFilters)
              ChoiceChip(
                label: Text(t('music.home.filter.$f')),
                selected: filter == f,
                onSelected: (_) {
                  setState(() => filter = f);
                  _restart();
                },
              ),
          ]),
        ),
        if (pager.support) const _SupportCard(),
        if (pager.started) Semantics(liveRegion: true, label: t('music.home.resultsCount_other', {'count': pager.items.length}), child: const SizedBox.shrink()),
      ],
      empty: pager.support
          ? null
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('music.home.noResults', {'q': widget.term})),
              const SizedBox(height: 12),
              CategoryChips(onPick: widget.onPick),
            ]),
    );
  }
}

class _SupportCard extends ConsumerWidget {
  const _SupportCard();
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
          FilledButton(onPressed: () => context.push('/support'), child: Text(t('music.supportFirst.cta'))),
        ]),
      ),
    );
  }
}
