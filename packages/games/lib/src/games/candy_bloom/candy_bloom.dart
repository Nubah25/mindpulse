import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../common/shell.dart';
import '../../core.dart';
import 'engine.dart';
import 'pieces.dart';

export 'engine.dart' show Level;

const _modes = ['levels', 'zen'];

/// Extra moves offered once per attempt when a garden runs out of moves.
const extraMovesOffer = 5;

/// The 60 built-in gardens (bundled, so they play offline), loaded once per app run.
List<Level>? _bundled;

/// Reads a levels file (`{version, levels: [...]}`, or just the list). Levels that don't read are left out.
List<Level> parseLevels(Object? j) {
  final list = j is Map ? j['levels'] : j;
  if (list is! List) return const [];
  return [for (final l in list) ?Level.fromJson(l)];
}

/// Loads the built-in levels (the game also does this itself; tests call it first, outside the fake clock).
Future<List<Level>> loadCandyBloomLevels() async {
  final bytes = await rootBundle.load('packages/mindpulse_games/assets/candy_bloom/levels.json');
  return _bundled ??= parseLevels(jsonDecode(utf8.decode(bytes.buffer.asUint8List())));
}

/// A calm match-three garden. Garden Levels: 60 gardens along a path, each with a few moves and a gentle goal
/// (gather flowers, clear the dew, bring seed pods down). Zen Garden: endless, no moves, no score.
/// Never "game over": out of moves offers five more once, then a kind "try that garden again".
class CandyBloomGame extends StatelessWidget {
  const CandyBloomGame(this.ctx, {super.key});
  final GameContext ctx;

  String get mode {
    final m = ctx.mode ?? ctx.host.progress?['mode'];
    return _modes.contains(m) ? m as String : 'levels';
  }

  String _howTo(String mode) => mode == 'zen'
      ? ctx.t(
          'Swap two neighbouring flowers to make a line of three or more of the same flower. There are no moves to count and no score: just let the garden bloom for as long as you like.',
          'একই ধরনের তিন বা তার বেশি ফুলের সারি বানাতে পাশাপাশি দুটি ফুল অদলবদল করুন। এখানে কোনো চাল গোনা হয় না, কোনো স্কোর নেই: যতক্ষণ ইচ্ছা বাগানটিকে ফুটতে দিন।')
      : ctx.t(
          'Swap two neighbouring flowers (swipe, or tap one and then the other) to make a line of three or more. Four in a line makes a Breeze, an L or T makes a Full Blossom, five makes a Rainbow Seed. Each garden has a goal shown at the top; finish it within the moves. If you run out, you can have a few more moves.',
          'তিন বা তার বেশি ফুলের সারি বানাতে পাশাপাশি দুটি ফুল অদলবদল করুন (সোয়াইপ করুন, অথবা একটিতে ট্যাপ করে তারপর অন্যটিতে)। এক সারিতে চারটি মিলালে হাওয়া, L বা T আকারে মিলালে পূর্ণ ফুল, আর পাঁচটি মিলালে রংধনু বীজ তৈরি হয়। প্রতিটি বাগানের লক্ষ্য ওপরে দেখানো থাকে; চালগুলোর মধ্যে তা পূরণ করুন। চাল ফুরিয়ে গেলে আরও কয়েকটি চাল পেতে পারেন।');

  @override
  Widget build(BuildContext context) {
    final m = mode;
    return GameShell(
      ctx: ctx,
      gameId: 'candy_bloom',
      title: ctx.t('Candy Bloom', 'ক্যান্ডি ব্লুম'),
      mode: m,
      background: CB.background,
      howToPlay: _howTo(m),
      builder: (_, shell) => _CandyBloom(ctx, shell, mode: m),
    );
  }
}

enum _Screen { loading, path, play }

enum _Card { none, soClose, tryAgain, complete }

/// A piece on its way off the board (shrinks and fades where it was).
class _Leaving {
  _Leaving(this.piece, this.cell);
  final Piece piece;
  final int cell;
}

class _CandyBloom extends StatefulWidget {
  const _CandyBloom(this.ctx, this.shell, {required this.mode});
  final GameContext ctx;
  final ShellController shell;
  final String mode;

  @override
  State<_CandyBloom> createState() => _CandyBloomState();
}

class _CandyBloomState extends State<_CandyBloom> with TickerProviderStateMixin {
  late final GameContext c = widget.ctx;
  ShellController get shell => widget.shell;
  bool get zen => widget.mode == 'zen';

  _Screen screen = _Screen.loading;
  List<Level> levels = const [];

  // The path (saved).
  int reached = 0; // index of the furthest open garden
  final Map<String, int> starsById = {};

  // The garden in play.
  int levelIndex = 0;
  Level? level;
  Garden? garden;
  bool narrow = false;
  bool extraOffered = false;
  bool attemptLogged = true;
  _Card card = _Card.none;
  int finishedThisVisit = 0;

  // What the board shows (it trails the engine while a move plays out).
  List<Piece?> shown = const [];
  Set<int> shownDew = {};
  final Map<int, int> dropRow = {}; // new pieces: id → row above the board they start from
  final List<_Leaving> leaving = [];
  int? selected;
  bool busy = false;
  String? cheer;
  bool fresh = false;

  // Hints.
  Timer? _hintTimer;
  (int, int)? hint;
  int hintsShown = 0;
  late final AnimationController wiggle = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  // Timing between moves, for the session log.
  DateTime? _lastMove;
  final List<int> gaps = [];

  // Swipes.
  int? _dragFrom;
  Offset _dragStart = Offset.zero;

  final _rng = math.Random();

  @override
  void initState() {
    super.initState();
    shell.setPartial(_partial, stats: _softStats);
    shell.paused.addListener(_onPause);
    final configured = parseLevels(c.config);
    if (configured.isNotEmpty) {
      _ready(configured);
    } else if (_bundled != null) {
      _ready(_bundled!);
    } else {
      loadCandyBloomLevels().then((l) {
        if (mounted) setState(() => _ready(l));
      });
    }
  }

  void _ready(List<Level> l) {
    levels = l;
    final saved = shell.savedProgress ?? const {};
    reached = ((saved['reached'] as num?)?.toInt() ?? 0).clamp(0, math.max(0, levels.length - 1));
    final s = saved['stars'];
    if (s is Map) {
      for (final e in s.entries) {
        if (e.value is num) starsById['${e.key}'] = (e.value as num).toInt();
      }
    }
    if (zen) {
      _startZen();
      return;
    }
    screen = _Screen.path;
    // Continue (no mode picked): straight back into the garden left part-way.
    final current = saved['current'];
    if (c.mode == null && current is Map) _resume(current);
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    shell.paused.removeListener(_onPause);
    wiggle.dispose();
    super.dispose();
  }

  void _onPause() {
    if (shell.paused.value) {
      _hintTimer?.cancel();
    } else {
      _armHint();
    }
  }

  // ───────────── Starting a garden ─────────────

  bool _wantsNarrow() {
    final w = MediaQuery.maybeSizeOf(context)?.width ?? 400;
    return w < 360;
  }

  void _startLevel(int index) {
    final base = levels[index];
    narrow = _wantsNarrow();
    final l = narrow ? base.narrowed(7) : base;
    setState(() {
      levelIndex = index;
      level = l;
      garden = Garden.start(l);
      extraOffered = false;
      attemptLogged = false;
      card = _Card.none;
      hintsShown = 0;
      gaps.clear();
      _lastMove = null;
      _syncShown();
      screen = _Screen.play;
    });
    _save();
    _armHint();
  }

  void _resume(Map current) {
    final id = current['level'];
    final index = levels.indexWhere((l) => l.id == id);
    if (index < 0 || index > reached) return;
    narrow = current['narrow'] == true;
    final l = narrow ? levels[index].narrowed(7) : levels[index];
    final g = Garden.fromJson(l, current['garden']);
    if (g == null) return;
    levelIndex = index;
    level = l;
    garden = g;
    extraOffered = current['extraOffered'] == true;
    hintsShown = (current['hints'] as num?)?.toInt() ?? 0;
    attemptLogged = false;
    card = g.goalsMet ? _Card.none : (g.movesLeft <= 0 ? (extraOffered ? _Card.tryAgain : _Card.soClose) : _Card.none);
    _syncShown();
    screen = _Screen.play;
    _armHint();
  }

  void _startZen() {
    narrow = _wantsNarrowSafe();
    final size = narrow ? 7 : 8;
    final l = Level(id: 0, w: size, h: size, moves: 1 << 30, types: 5, seed: _rng.nextInt(1 << 31), goals: const [], stars: const [1, 2, 3]);
    level = l;
    garden = Garden.start(l);
    attemptLogged = false;
    _syncShown();
    screen = _Screen.play;
    _armHint();
  }

  /// In initState there is no MediaQuery yet for [_wantsNarrow]; use the window instead.
  bool _wantsNarrowSafe() {
    final view = WidgetsBinding.instance.platformDispatcher.views.firstOrNull;
    if (view == null) return false;
    return view.physicalSize.width / view.devicePixelRatio < 360;
  }

  void _syncShown() {
    final g = garden!;
    shown = List.of(g.cells);
    shownDew = {...g.dew};
    dropRow.clear();
    leaving.clear();
    selected = null;
    hint = null;
  }

  // ───────────── Saving and the session log ─────────────

  void _save() {
    if (zen) return; // Zen Garden starts fresh each time; the path's progress is kept as it is.
    final g = garden;
    final inGarden = screen == _Screen.play && g != null && level != null && card != _Card.complete;
    final n = (inGarden ? levelIndex : reached) + 1;
    shell.saveProgress({
      'mode': 'levels',
      'reached': reached,
      'stars': starsById,
      if (inGarden)
        'current': {'level': level!.id, 'narrow': narrow, 'garden': g.toJson(), 'extraOffered': extraOffered, 'hints': hintsShown},
      'resume': {'label': 'Level $n', 'labelBn': GameContext.bnDigits('লেভেল $n')},
    });
  }

  (double, double) _gapStats() {
    if (gaps.isEmpty) return (0, 0);
    final mean = gaps.reduce((a, b) => a + b) / gaps.length;
    final v = gaps.map((x) => (x - mean) * (x - mean)).reduce((a, b) => a + b) / gaps.length;
    return (mean, math.sqrt(v));
  }

  GameResult _result({required bool completed}) {
    final g = garden!;
    final (mean, std) = _gapStats();
    final common = <String, Object>{
      'mode': widget.mode,
      'movesUsed': g.movesUsed,
      'matches': g.matches,
      'cascadesMax': g.cascadesMax,
      'specialsCreated': g.specialsCreated,
      'invalidSwaps': g.invalidSwaps,
      'hintsShown': hintsShown,
      'timeBetweenMovesMsMean': mean.round(),
      'timeBetweenMovesMsStd': std.round(),
      'bloomsGrown': g.blooms,
    };
    if (zen) return GameResult(completed: g.movesUsed > 0, mode: 'zen', metrics: common);
    return GameResult(completed: completed, mode: 'levels', metrics: {
      ...common,
      'levelId': level!.id,
      'extraMovesUsed': g.extraMoves,
      'score': g.score,
      'stars': completed ? g.stars : 0,
    });
  }

  /// Leaving: the garden in play is logged (unfinished); on the path there is nothing to log.
  GameResult? _partial() {
    if (garden == null || attemptLogged || screen != _Screen.play) return null;
    return _result(completed: false);
  }

  List<SoftStat> _softStats() => zen
      ? [(c.t('Blooms grown', 'ফোটানো ফুল'), '${garden?.blooms ?? 0}')]
      : [if (finishedThisVisit > 0) (c.t('Gardens grown', 'বাগান ফোটানো হয়েছে'), '$finishedThisVisit')];

  void _logAttempt({required bool completed}) {
    if (attemptLogged || garden == null) return;
    attemptLogged = true;
    shell.logSession(_result(completed: completed));
  }

  // ───────────── Moves ─────────────

  void _armHint() {
    _hintTimer?.cancel();
    if (hint != null) {
      hint = null;
      wiggle.stop();
      if (mounted) setState(() {});
    }
    _hintTimer = Timer(const Duration(seconds: 6), () {
      final g = garden;
      if (!mounted || g == null || busy || card != _Card.none || screen != _Screen.play || shell.paused.value) return;
      final m = g.findMove();
      if (m == null) return;
      setState(() => hint = m);
      hintsShown++;
      wiggle.repeat();
    });
  }

  Duration _d(int ms) => MediaQuery.of(context).disableAnimations ? Duration(milliseconds: (ms * 0.3).round()) : Duration(milliseconds: ms);

  Future<void> _wait(int ms) => Future.delayed(_d(ms));

  void _tapCell(int cell) {
    if (busy || card != _Card.none || garden == null) return;
    if (shown[cell] == null) return;
    final s = selected;
    if (s == null || s == cell) {
      setState(() => selected = s == cell ? null : cell);
      shell.haptics.tick();
      return;
    }
    if (garden!.adjacent(s, cell)) {
      setState(() => selected = null);
      _trySwap(s, cell);
    } else {
      setState(() => selected = cell);
    }
  }

  Future<void> _trySwap(int a, int b) async {
    final g = garden!;
    if (busy || card != _Card.none || shown[a] == null || shown[b] == null || shown[a]!.isPod && shown[b]!.isPod) return;
    busy = true;
    _hintTimer?.cancel();
    setState(() {
      hint = null;
      wiggle.stop();
      selected = null;
      // Show the two trading places.
      final t = shown[a];
      shown[a] = shown[b];
      shown[b] = t;
    });
    shell.sound.play('fx_swish');
    shell.haptics.tick();
    await _wait(150);
    if (!mounted) return;
    final now = clock.now();
    final result = g.swap(a, b);
    if (!result.valid) {
      // Nothing lines up: they slip back. No move used.
      setState(() {
        final t = shown[a];
        shown[a] = shown[b];
        shown[b] = t;
      });
      await _wait(150);
      busy = false;
      _save();
      _armHint();
      return;
    }
    if (_lastMove != null) gaps.add(now.difference(_lastMove!).inMilliseconds);
    _lastMove = now;
    await _play(result);
    if (!mounted) return;
    busy = false;
    _afterMove();
  }

  Future<void> _play(MoveResult r) async {
    var cascades = 0;
    for (final step in r.steps) {
      if (!mounted) return;
      final pods = step.podsCollected.isNotEmpty && step.cleared.length == step.podsCollected.length;
      if (!pods) cascades++;
      // 1. Clear (and new specials appear where they were made).
      setState(() {
        for (final e in step.cleared.entries) {
          leaving.add(_Leaving(e.value, e.key));
          final c = shown.indexWhere((p) => p?.id == e.value.id);
          if (c >= 0) shown[c] = null;
        }
        for (final e in step.created.entries) {
          final old = shown[e.key];
          if (old != null && old.id != e.value.id) leaving.add(_Leaving(old, e.key));
          shown[e.key] = e.value;
        }
        shownDew.removeAll(step.dewCleared);
      });
      if (pods) {
        shell.sound.play('fx_pop');
        shell.haptics.bump();
      } else if (step.specialFired || step.created.isNotEmpty) {
        shell.sound.play('fx_shimmer');
        shell.haptics.bump();
      } else {
        shell.sound.play('fx_bloom${math.min(cascades, 5)}');
      }
      await _wait(200);
      if (!mounted) return;
      // 2. Fall: new pieces start above the board, then everything drops into place.
      setState(() {
        leaving.clear();
        for (final f in step.falls) {
          if (f.from < 0) dropRow[f.piece.id] = f.from;
        }
        for (final f in step.falls) {
          if (f.from >= 0 && shown[f.from]?.id == f.piece.id) shown[f.from] = null;
        }
        for (final f in step.falls) {
          shown[f.to] = f.piece;
        }
      });
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      setState(dropRow.clear);
      await _wait(240);
    }
    if (!mounted) return;
    if (cascades >= 3) _cheer();
    setState(_syncShown);
    if (r.reshuffled) {
      setState(() => fresh = true);
      Future.delayed(const Duration(milliseconds: 1600), () {
        if (mounted) setState(() => fresh = false);
      });
    }
  }

  void _cheer() {
    final words = c.bn ? ['চমৎকার!', 'অপূর্ব!', 'কী সুন্দর ফুল!', 'বাগান হাসছে!'] : ['Lovely!', 'Beautiful!', 'What a bloom!', 'The garden is smiling!'];
    final w = words[_rng.nextInt(words.length)];
    setState(() => cheer = w);
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (mounted && cheer == w) setState(() => cheer = null);
    });
  }

  void _afterMove() {
    final g = garden!;
    if (!zen) {
      if (g.goalsMet) {
        _complete();
        return;
      }
      if (g.movesLeft <= 0) {
        setState(() => card = extraOffered ? _Card.tryAgain : _Card.soClose);
        _save();
        return;
      }
    }
    _save();
    _armHint();
  }

  void _complete() {
    final g = garden!;
    final id = '${level!.id}';
    _logAttempt(completed: true);
    finishedThisVisit++;
    shell.sound.play('fx_garden');
    shell.haptics.bump();
    setState(() {
      starsById[id] = math.max(starsById[id] ?? 0, g.stars);
      if (levelIndex >= reached && levelIndex + 1 < levels.length) reached = levelIndex + 1;
      card = _Card.complete;
    });
    _save();
  }

  void _keepGoing() {
    setState(() {
      garden!.extraMoves += extraMovesOffer;
      extraOffered = true;
      card = _Card.none;
    });
    _save();
    _armHint();
  }

  void _retry() {
    _logAttempt(completed: false);
    _startLevel(levelIndex);
  }

  void _toPath() {
    _logAttempt(completed: false);
    _hintTimer?.cancel();
    setState(() {
      screen = _Screen.path;
      card = _Card.none;
      hint = null;
      wiggle.stop();
    });
    _save();
  }

  // ───────────── Building ─────────────

  @override
  Widget build(BuildContext context) => switch (screen) {
        _Screen.loading => const Center(child: CircularProgressIndicator(color: CB.lavender)),
        _Screen.path => _path(),
        _Screen.play => _play2(),
      };

  Widget _play2() {
    return Stack(children: [
      Column(children: [
        if (!zen) _header(),
        Expanded(child: Center(child: Padding(padding: const EdgeInsets.all(12), child: _board()))),
      ]),
      if (cheer != null || fresh)
        IgnorePointer(
          child: Align(
            alignment: const Alignment(0, -0.2),
            child: _bubble(fresh ? c.t('Fresh blooms!', 'নতুন ফুল!') : cheer!),
          ),
        ),
      if (card != _Card.none) Positioned.fill(child: Container(color: CB.ink.withValues(alpha: 0.25))),
      if (card != _Card.none) Align(alignment: Alignment.bottomCenter, child: _cardPanel()),
    ]);
  }

  Widget _bubble(String text) => Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), boxShadow: [BoxShadow(color: CB.ink.withValues(alpha: 0.12), blurRadius: 16)]),
          child: Text(text, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: CB.ink)),
        ),
      );

  Widget _header() {
    final g = garden!;
    final l = level!;
    final progress = g.goalProgress();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.t('Level ${levelIndex + 1}', 'লেভেল ${levelIndex + 1}'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: CB.soft)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 6, children: [
              for (var i = 0; i < l.goals.length; i++) _goalChip(l.goals[i], progress[i]),
            ]),
          ]),
        ),
        const SizedBox(width: 12),
        Semantics(
          label: c.t('${g.movesLeft} moves left', '${g.movesLeft}টি চাল বাকি'),
          excludeSemantics: true,
          child: Column(children: [
            Text(c.n(math.max(0, g.movesLeft)), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: CB.ink)),
            Text(c.t('moves', 'চাল'), style: const TextStyle(fontSize: 13, color: CB.soft)),
          ]),
        ),
      ]),
    );
  }

  Widget _goalChip(Goal goal, (int, int) p) {
    final (done, need) = p;
    final finished = done >= need;
    final (Widget icon, String what) = switch (goal.kind) {
      GoalKind.collect => (PieceView(goal.piece, size: 22), flowerName(goal.piece, bn: c.bn)),
      GoalKind.score => (const Icon(Icons.local_florist_rounded, size: 20, color: CB.lavender), c.t('points', 'পয়েন্ট')),
      GoalKind.dew => (const DewDrop(size: 20), c.t('dew drops', 'শিশির')),
      GoalKind.pods => (const PieceView(podType, size: 22), c.t('seed pods', 'বীজের খোসা')),
    };
    return Semantics(
      label: '$what: ${c.n(done)} ${c.t('of', 'এর মধ্যে')} ${c.n(need)}${finished ? c.t(', done', ', সম্পূর্ণ') : ''}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: finished ? const Color(0xFFE4F3EA) : Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: CB.tileLine)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          icon,
          const SizedBox(width: 6),
          Text(finished ? '✓' : '${c.n(done)}/${c.n(need)}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: CB.ink)),
        ]),
      ),
    );
  }

  Widget _board() {
    final g = garden!;
    final w = g.w, h = g.h;
    return LayoutBuilder(builder: (context, box) {
      final cell = math.min(box.maxWidth / w, box.maxHeight / h).floorToDouble();
      final reduce = MediaQuery.of(context).disableAnimations;
      return SizedBox(
        width: cell * w,
        height: cell * h,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          // Screen readers use the cells' own buttons (below), not the board's swipes.
          excludeFromSemantics: true,
          onPanStart: (d) {
            _dragFrom = _cellAt(d.localPosition, cell, w, h);
            _dragStart = d.localPosition;
          },
          onPanUpdate: (d) {
            final from = _dragFrom;
            if (from == null) return;
            final delta = d.localPosition - _dragStart;
            if (delta.distance < cell * 0.35) return;
            _dragFrom = null;
            final dx = delta.dx.abs() > delta.dy.abs() ? delta.dx.sign.toInt() : 0;
            final dy = dx == 0 ? delta.dy.sign.toInt() : 0;
            final nx = g.x(from) + dx, ny = g.y(from) + dy;
            if (g.inBoard(nx, ny)) _trySwap(from, g.at(nx, ny));
          },
          onPanEnd: (_) => _dragFrom = null,
          onTapUp: (d) {
            final at = _cellAt(d.localPosition, cell, w, h);
            if (at != null) _tapCell(at);
          },
          child: ClipRect(
            child: Stack(clipBehavior: Clip.hardEdge, children: [
              // Tiles (and dew), on their own layer: they stay still while flowers move over them.
              Positioned.fill(
                child: RepaintBoundary(
                  child: Stack(children: [
                    for (var i = 0; i < w * h; i++)
                      if (!g.isBlocked(i))
                        Positioned(
                          left: g.x(i) * cell,
                          top: g.y(i) * cell,
                          width: cell,
                          height: cell,
                          child: Container(
                            margin: const EdgeInsets.all(1.5),
                            decoration: BoxDecoration(
                              color: shownDew.contains(i) ? CB.dew : CB.tile,
                              borderRadius: BorderRadius.circular(cell * 0.18),
                              border: Border.all(color: selected == i ? CB.lavender : CB.tileLine, width: selected == i ? 3 : 1),
                            ),
                            child: shownDew.contains(i) ? Align(alignment: Alignment.topRight, child: Padding(padding: const EdgeInsets.all(2), child: DewDrop(size: cell * 0.22))) : null,
                          ),
                        ),
                  ]),
                ),
              ),
              // Pieces going away.
              for (final l in leaving)
                Positioned(
                  key: ValueKey('gone-${l.piece.id}'),
                  left: g.x(l.cell) * cell,
                  top: g.y(l.cell) * cell,
                  width: cell,
                  height: cell,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 1, end: 0),
                    duration: _d(180),
                    builder: (_, v, child) => Opacity(opacity: v, child: Transform.scale(scale: 0.6 + 0.4 * v, child: child)),
                    child: PieceView(l.piece.type, special: l.piece.special, size: cell),
                  ),
                ),
              // Pieces.
              for (var i = 0; i < shown.length; i++)
                if (shown[i] != null) _piece(shown[i]!, i, cell, g, reduce),
              // What screen readers can touch: one button per cell.
              for (var i = 0; i < w * h; i++)
                if (!g.isBlocked(i))
                  Positioned(
                    left: g.x(i) * cell,
                    top: g.y(i) * cell,
                    width: cell,
                    height: cell,
                    child: Semantics(
                      button: true,
                      selected: selected == i,
                      label: _cellLabel(i),
                      onTap: () => _tapCell(i),
                      excludeSemantics: true,
                      child: const SizedBox.expand(),
                    ),
                  ),
            ]),
          ),
        ),
      );
    });
  }

  Widget _piece(Piece p, int i, double cell, Garden g, bool reduce) {
    final row = dropRow[p.id];
    final top = (row ?? g.y(i)) * cell;
    Widget child = PieceView(p.type, special: p.special, size: cell);
    final h = hint;
    if (h != null && (h.$1 == i || h.$2 == i)) {
      child = AnimatedBuilder(
        animation: wiggle,
        builder: (_, ch) => Transform.rotate(angle: reduce ? 0 : math.sin(wiggle.value * 2 * math.pi) * 0.12, child: Transform.scale(scale: reduce ? 1.08 : 1, child: ch)),
        child: child,
      );
    }
    return AnimatedPositioned(
      key: ValueKey(p.id),
      duration: row != null ? Duration.zero : _d(row == null && busy ? 220 : 150),
      curve: Curves.easeIn,
      left: g.x(i) * cell,
      top: top,
      width: cell,
      height: cell,
      child: IgnorePointer(child: child),
    );
  }

  int? _cellAt(Offset o, double cell, int w, int h) {
    final x = (o.dx / cell).floor(), y = (o.dy / cell).floor();
    if (x < 0 || y < 0 || x >= w || y >= h) return null;
    final i = y * w + x;
    return garden!.isBlocked(i) ? null : i;
  }

  String _cellLabel(int i) {
    final g = garden!;
    final p = shown[i];
    final where = c.t('row ${g.y(i) + 1}, column ${g.x(i) + 1}', 'সারি ${g.y(i) + 1}, কলাম ${g.x(i) + 1}');
    final what = p == null ? c.t('empty', 'খালি') : '${flowerName(p.isRainbow ? rainbowType : p.type, bn: c.bn)}${specialName(p.special, bn: c.bn)}';
    final dew = shownDew.contains(i) ? c.t(', dew', ', শিশির') : '';
    final hinted = hint != null && (hint!.$1 == i || hint!.$2 == i) ? c.t(', try this one', ', এটি চেষ্টা করুন') : '';
    return '$what, $where$dew$hinted';
  }

  // ───────────── Cards ─────────────

  Widget _cardPanel() {
    final g = garden!;
    final (String title, String? line, List<Widget> buttons) = switch (card) {
      _Card.soClose => (
          c.t('So close! Here are $extraMovesOffer more moves 🌸', 'প্রায় হয়ে গেছে! এই নিন আরও $extraMovesOfferটি চাল 🌸'),
          null,
          [FilledButton(onPressed: _keepGoing, style: _primary, child: Text(c.t('Keep going', 'চালিয়ে যান')))],
        ),
      _Card.tryAgain => (
          c.t("Let's try that garden again", 'চলুন বাগানটি আবার চেষ্টা করি'),
          c.t('Every try helps the garden grow.', 'প্রতিটি চেষ্টায় বাগান একটু করে বাড়ে।'),
          [
            FilledButton(onPressed: _retry, style: _primary, child: Text(c.t('Try again', 'আবার চেষ্টা করুন'))),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: _toPath, style: _secondary, child: Text(c.t('Back to the path', 'পথে ফিরে যান'))),
          ],
        ),
      _ => (
          c.t('Garden ${levelIndex + 1} is in bloom!', 'বাগান ${levelIndex + 1} ফুটে উঠেছে!'),
          null,
          [
            if (levelIndex + 1 < levels.length) ...[
              FilledButton(onPressed: () => _startLevel(levelIndex + 1), style: _primary, child: Text(c.t('Next garden', 'পরের বাগান'))),
              const SizedBox(height: 8),
            ],
            OutlinedButton(onPressed: _toPath, style: _secondary, child: Text(c.t('Back to the path', 'পথে ফিরে যান'))),
          ],
        ),
    };
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 520),
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(header: true, liveRegion: true, child: Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, height: 1.35, fontWeight: FontWeight.w700, color: CB.ink))),
        if (card == _Card.complete) ...[const SizedBox(height: 12), _stars(g.stars, size: 40)],
        if (line != null) ...[const SizedBox(height: 8), Text(line, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: CB.soft))],
        const SizedBox(height: 18),
        ...buttons,
      ]),
    );
  }

  static final _primary = FilledButton.styleFrom(
      backgroundColor: CB.ink, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(52), textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600));
  static final _secondary = OutlinedButton.styleFrom(
      foregroundColor: CB.ink, minimumSize: const Size.fromHeight(52), side: const BorderSide(color: CB.tileLine, width: 1.5), textStyle: const TextStyle(fontSize: 17));

  Widget _stars(int n, {double size = 18}) => Semantics(
        label: c.t('$n of 3 stars', '৩টির মধ্যে $nটি তারা'),
        excludeSemantics: true,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++) Icon(i < n ? Icons.star_rounded : Icons.star_outline_rounded, size: size, color: i < n ? const Color(0xFFE9B63A) : CB.tileLine),
        ]),
      );

  // ───────────── The garden path ─────────────

  static const _rowHeight = 92.0;

  Widget _path() {
    final total = starsById.values.fold<int>(0, (a, b) => a + b);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
        child: Row(children: [
          Expanded(child: Text(c.t('Garden Levels', 'বাগানের লেভেল'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: CB.ink))),
          Semantics(
            label: c.t('$total stars so far', 'এ পর্যন্ত $totalটি তারা'),
            excludeSemantics: true,
            child: Row(children: [const Icon(Icons.star_rounded, color: Color(0xFFE9B63A)), const SizedBox(width: 4), Text(c.n(total), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: CB.ink))]),
          ),
        ]),
      ),
      Expanded(
        child: LayoutBuilder(builder: (context, box) {
          final start = math.max(0.0, reached * _rowHeight - box.maxHeight / 2 + _rowHeight / 2);
          return ListView.builder(
            controller: ScrollController(initialScrollOffset: start),
            itemExtent: _rowHeight,
            itemCount: levels.length,
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemBuilder: (_, i) => _pathNode(i, box.maxWidth),
          );
        }),
      ),
    ]);
  }

  Widget _pathNode(int i, double width) {
    final l = levels[i];
    final stars = starsById['${l.id}'] ?? 0;
    final open = i <= reached;
    final isNext = i == reached;
    final x = math.sin(i * 0.9) * 0.55;
    final label = !open
        ? c.t('Garden ${i + 1}, not open yet', 'বাগান ${i + 1}, এখনো খোলেনি')
        : stars > 0
            ? c.t('Garden ${i + 1}, $stars of 3 stars', 'বাগান ${i + 1}, ৩টির মধ্যে $starsটি তারা')
            : c.t('Garden ${i + 1}, ready to play', 'বাগান ${i + 1}, খেলার জন্য প্রস্তুত');
    return Align(
      alignment: Alignment(x, 0),
      child: Semantics(
        button: open,
        label: label,
        excludeSemantics: true,
        onTap: open ? () => _openLevel(i) : null,
        child: GestureDetector(
          onTap: open ? () => _openLevel(i) : null,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 60,
              height: 60,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: open ? const LinearGradient(colors: [CB.pink, CB.lavender], begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
                color: open ? null : const Color(0xFFEDE6EA),
                border: Border.all(color: isNext ? CB.ink : Colors.white, width: isNext ? 3 : 2),
                boxShadow: isNext ? [BoxShadow(color: CB.lavender.withValues(alpha: 0.5), blurRadius: 14)] : null,
              ),
              child: open
                  ? Text(c.n(i + 1), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white))
                  : const Icon(Icons.spa_outlined, color: Color(0xFFB9A9B4)),
            ),
            const SizedBox(height: 4),
            if (open) _stars(stars) else const SizedBox(height: 18),
          ]),
        ),
      ),
    );
  }

  void _openLevel(int i) {
    final current = shell.savedProgress?['current'];
    if (current is Map && current['level'] == levels[i].id) {
      setState(() => _resume(current));
      return;
    }
    _startLevel(i);
  }
}
