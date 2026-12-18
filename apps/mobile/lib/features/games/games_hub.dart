import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';
import 'package:mindpulse_games/mindpulse_games.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/widgets.dart';
import 'games_api.dart';

final gameCatalogueProvider = FutureProvider.autoDispose<List<Game>>((ref) => ref.read(gamesRepoProvider).catalogue());

/// Saved progress for every game (for the Continue card).
final _hubProgressProvider = FutureProvider.autoDispose<List<GameProgress>>((ref) async {
  try {
    return await ref.read(apiProvider).games.listGameProgress() ?? const [];
  } catch (_) {
    return ref.read(gamesRepoProvider).localProgressAll(); // offline: what this phone has
  }
});

/// The sound setting shown in the hub header: the same one as every game's sound switch (saved and synced).
final gamesSoundProvider = FutureProvider.autoDispose<GameSettingsData>(
    (ref) async => (await ref.read(gamesRepoProvider).settings()).settings);

/// "How are you feeling?" → the games that suit that mood, best first. The first one that's available is suggested.
const moodSuggestions = <String, List<String>>{
  'stressed': ['mood_canvas', 'echoes_of_joy', 'candy_bloom'],
  'angry': ['fresh_slash', 'candy_bloom', 'echoes_of_joy'],
  'low': ['echoes_of_joy', 'mood_canvas', 'mindword'],
  'bored': ['candy_bloom', 'mindword', 'fresh_slash', 'echoes_of_joy'],
  'focus': ['mindword', 'candy_bloom', 'echoes_of_joy'],
  'relaxing': ['mood_canvas', 'candy_bloom', 'echoes_of_joy'],
};

/// The game to suggest for [mood] among the games that are available, or null.
String? suggestedGame(String? mood, Iterable<String> available) {
  if (mood == null) return null;
  return moodSuggestions[mood]?.where(available.contains).firstOrNull;
}

/// Modes that are no longer offered, and where an old link (or a saved link in a notification) to one goes instead:
/// - MindWord's retired Daily Word: MindWord's intro sheet;
/// - Candy Bloom's retired Zen Garden: the Garden Levels map;
/// - Fresh Slash's retired Release and Zen Orchard: Frenzy.
/// Null: the link is fine as it is.
String? retiredModeRedirect(String gameId, String? mode) => switch ((gameId, mode)) {
      ('mindword', 'daily') => '/games?intro=mindword',
      ('candy_bloom', 'zen') => '/games/candy_bloom?mode=levels',
      ('fresh_slash', 'release' || 'zen') => '/games/fresh_slash?mode=frenzy',
      _ => null,
    };

/// "Continue: Candy Bloom — the most recent game left part-way (its progress has a `resume` label).
({String gameId, String label})? continueFrom(List<GameProgress> progress, Iterable<String> available, String lang) {
  final open = progress.where((p) => available.contains(p.gameId) && p.state['resume'] is Map).toList()
    ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  if (open.isEmpty) return null;
  final r = Map<String, dynamic>.from(open.first.state['resume'] as Map);
  final label = (lang == 'bn' ? r['labelBn'] : null) ?? r['label'];
  return label is String && label.isNotEmpty ? (gameId: open.first.gameId, label: label) : null;
}

/// The Games hub: a calm header with the sound switch, "How are you feeling?" (which suggests a game), a Continue
/// card for a game left part-way, and the game cards. [retired]: arrived from a link to a retired game.
/// [intro]: a game whose intro sheet opens straight away (an old link to a mode that is no longer offered).
class GamesScreen extends ConsumerStatefulWidget {
  const GamesScreen({super.key, this.retired = false, this.intro});
  final bool retired;
  final String? intro;

  @override
  ConsumerState<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends ConsumerState<GamesScreen> {
  String? mood;
  bool _introOpened = false;

  @override
  void initState() {
    super.initState();
    // Sessions played offline go up as soon as the person is back in Games.
    ref.read(gamesRepoProvider).flush();
    if (widget.retired) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ref.read(tProvider)('games.retired'))));
      });
    }
  }

  String _title(Game g, String lang) => lang == 'bn' && (g.titleBn ?? '').isNotEmpty ? g.titleBn! : g.title;

  void _open(Game g) => showGameIntro(context, ref, g);

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final games = ref.watch(gameCatalogueProvider);
    final progress = ref.watch(_hubProgressProvider).valueOrNull ?? const [];
    final text = Theme.of(context).textTheme;

    return games.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Padding(padding: const EdgeInsets.all(20), child: ErrorBanner(friendlyError(e, t), onRetry: () => ref.invalidate(gameCatalogueProvider)))),
      data: (list) {
        final introGame = widget.intro == null || _introOpened ? null : list.where((g) => g.id == widget.intro).firstOrNull;
        if (introGame != null) {
          _introOpened = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _open(introGame);
          });
        }
        final ids = list.map((g) => g.id);
        final suggestedId = suggestedGame(mood, ids);
        final suggested = list.where((g) => g.id == suggestedId).firstOrNull;
        final rest = list.where((g) => g.id != suggestedId).toList();
        final cont = continueFrom(progress, ids, lang);
        final contGame = cont == null ? null : list.where((g) => g.id == cont.gameId).firstOrNull;
        return LayoutBuilder(builder: (context, box) {
          // 3 columns on tablets, 2 on phones, 1 when large text would squeeze two cards.
          final textWidth = box.maxWidth / MediaQuery.textScalerOf(context).scale(1);
          final cols = box.maxWidth >= 600 ? 3 : (textWidth >= 300 ? 2 : 1);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Semantics(
                        header: true,
                        child:
                            Text(t('games.title'), style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
                    const SizedBox(height: 2),
                    Text(t('games.subtitle'), style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ]),
                ),
                const _SoundSwitch(),
              ]),
              const SizedBox(height: 16),
              Text(t('games.moodPrompt'), style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in moodSuggestions.keys)
                  ChoiceChip(
                    label: Text(t('games.moods.$m')),
                    selected: mood == m,
                    onSelected: (on) => setState(() => mood = on ? m : null),
                  ),
              ]),
              if (cont != null && contGame != null) ...[
                const SizedBox(height: 16),
                _ContinueCard(
                  look: GameLook.fromTokens(contGame.id, contGame.colorTokens),
                  id: contGame.id,
                  label: t('games.continue', {'game': _title(contGame, lang), 'label': cont.label}),
                  action: t('games.continueAction'),
                  onTap: () => context.push('/games/${contGame.id}'),
                ),
              ],
              const SizedBox(height: 16),
              if (suggested != null) ...[
                _GameCard(
                    game: suggested,
                    title: _title(suggested, lang),
                    wide: true,
                    reason: t('games.reason.${suggested.id}'),
                    suggestedLabel: t('games.suggested'),
                    onTap: () => _open(suggested)),
                const SizedBox(height: 12),
              ],
              // Rows that grow with their text (large text sizes, Bangla), cards in a row sharing one height.
              for (var i = 0; i < rest.length; i += cols)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: IntrinsicHeight(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      for (var j = i; j < i + cols; j++) ...[
                        if (j > i) const SizedBox(width: 12),
                        Expanded(
                            child: j < rest.length
                                ? _GameCard(game: rest[j], title: _title(rest[j], lang), onTap: () => _open(rest[j]))
                                : const SizedBox()),
                      ],
                    ]),
                  ),
                ),
            ],
          );
        });
      },
    );
  }
}

/// 🔊 / 🔇 — the global mute for every game, saved per person and synced.
class _SoundSwitch extends ConsumerWidget {
  const _SoundSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final s = ref.watch(gamesSoundProvider).valueOrNull ?? const GameSettingsData();
    return IconButton(
      tooltip: s.soundOn ? t('games.soundOn') : t('games.soundOff'),
      iconSize: 28,
      onPressed: () async {
        await ref.read(gamesRepoProvider).saveSettings(s.copyWith(soundOn: !s.soundOn));
        ref.invalidate(gamesSoundProvider);
      },
      icon: Icon(s.soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded),
    );
  }
}

/// One game: its logo (64 dp, top-left), name, one line, and what it's good for, on a very light tint of the
/// game's gradient. The suggested game is a wide card with a soft glow and the reason.
class _GameCard extends ConsumerWidget {
  const _GameCard(
      {required this.game,
      required this.title,
      required this.onTap,
      this.wide = false,
      this.reason,
      this.suggestedLabel});
  final Game game;
  final String title;
  final VoidCallback onTap;
  final bool wide;
  final String? reason, suggestedLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final look = GameLook.fromTokens(game.id, game.colorTokens);
    final line = t('games.line.${game.id}');
    final goodFor = game.goodFor == null ? null : t('games.goodFor.${game.goodFor}');
    final details = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      if (wide && suggestedLabel != null)
        Text(suggestedLabel!, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: scheme.primary)),
      Text(title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      const SizedBox(height: 2),
      Text(wide && reason != null ? reason! : line,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant, height: 1.3)),
      if (goodFor != null) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: look.from.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(12)),
          child: Text(goodFor,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: dark ? Colors.white : look.ink)),
        ),
      ],
    ]);
    return Semantics(
      container: true,
      button: true,
      label: [
        if (wide && suggestedLabel != null) suggestedLabel,
        title,
        wide && reason != null ? reason : line,
        if (goodFor != null) goodFor
      ].join('. '),
      excludeSemantics: true,
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(gradient: look.tint(scheme.surfaceContainerLow, amount: dark ? 0.16 : 0.11)),
          child: InkWell(
            onTap: onTap,
            child: Container(
              decoration: wide
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: look.to, width: 2),
                      boxShadow: [BoxShadow(color: look.to.withValues(alpha: 0.5), blurRadius: 18, spreadRadius: 1)],
                    )
                  : null,
              padding: const EdgeInsets.all(14),
              child: wide
                  ? Row(children: [
                      GameLogo(game.id, size: 64),
                      const SizedBox(width: 14),
                      Expanded(child: details),
                    ])
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      GameLogo(game.id, size: 64),
                      const SizedBox(height: 12),
                      details,
                    ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard(
      {required this.look, required this.id, required this.label, required this.action, required this.onTap});
  final GameLook look;
  final String id, label, action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        button: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration:
                BoxDecoration(gradient: look.tint(Theme.of(context).colorScheme.surfaceContainerLow, amount: 0.2)),
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  GameLogo(id, size: 40),
                  const SizedBox(width: 12),
                  Expanded(child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                  Icon(Icons.play_circle_fill_rounded, size: 36, color: Theme.of(context).colorScheme.primary),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// A game's intro sheet: thumbnail, how to play, why it helps, and one button per mode.
Future<void> showGameIntro(BuildContext context, WidgetRef ref, Game g) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        final t = ref.read(tProvider);
        final lang = ref.read(localeProvider);
        final title = lang == 'bn' && (g.titleBn ?? '').isNotEmpty ? g.titleBn! : g.title;
        final modes = g.modes.isEmpty ? const ['classic'] : g.modes;
        final router = GoRouter.of(context);
        return ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
          const SizedBox(height: 4),
          Center(child: GameLogo(g.id, size: 96)),
          const SizedBox(height: 14),
          Semantics(
              header: true,
              child: Text(title, style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
          const SizedBox(height: 8),
          Text(t('games.intro.${g.id}.how'), style: const TextStyle(fontSize: 16, height: 1.5)),
          const SizedBox(height: 8),
          Text(t('games.intro.${g.id}.why'),
              style: TextStyle(fontSize: 15, height: 1.5, color: Theme.of(ctx).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 16),
          for (final (i, m) in modes.indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            (i == 0 ? FilledButton.icon : OutlinedButton.icon)(
              onPressed: () {
                Navigator.of(ctx).pop();
                // Always with the mode: Candy Bloom's single Play opens its path, not the garden left part-way
                // (that is what the Continue card is for).
                router.push('/games/${g.id}?mode=$m');
              },
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(modes.length == 1 ? t('games.play') : t('games.modes.${g.id}.$m')),
            ),
          ],
        ]);
      },
    );
