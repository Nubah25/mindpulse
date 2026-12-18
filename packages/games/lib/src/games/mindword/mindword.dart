import 'dart:convert';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../common/shell.dart';
import '../../core.dart';
import 'logic.dart';

export 'logic.dart' show mindwordCategories;

/// MindWord's colours (from its logo: soft mint to sea green).
class MW {
  static const background = Color(0xFFF1F8F4);
  static const mint = Color(0xFFAEDABF);
  static const sea = Color(0xFF5DAA98);
  static const ink = Color(0xFF1F3C3A);
  static const tile = Colors.white;
  static const tileLine = Color(0xFFB9D9CB);
}

const _modes = ['clue', 'relax'];

/// The built-in words, loaded once per app run (as bytes, so a large file never needs a background isolate).
/// After the first load, MindWord opens straight away.
String? _loaded;
Future<String> _loadAssets() async =>
    _loaded ??= utf8.decode((await rootBundle.load('packages/mindpulse_games/assets/mindword/words.json')).buffer.asUint8List());

/// A calm word puzzle: guess a word from a clue (Clue Mode), or words without any counting (Relax Mode). Every word ends on a Word Card; hints are free and "Show me the word" is
/// never a loss.
class MindWordGame extends StatelessWidget {
  const MindWordGame(this.ctx, {super.key});
  final GameContext ctx;

  /// The mode picked on the intro sheet; from Continue (no mode), the mode of the word left part-way.
  String get mode {
    final current = ctx.host.progress?['current'];
    final m = ctx.mode ?? (current is Map ? current['mode'] : null);
    return _modes.contains(m) ? m as String : 'clue';
  }

  String _howTo(String mode) => switch (mode) {
        'relax' => ctx.t(
            'Guess words from short clues, one letter at a time, with nothing counted. Hints are free, and you can always see the word.',
            'ছোট সূত্র থেকে একটি একটি অক্ষর দিয়ে শব্দ অনুমান করুন — কিছুই গোনা হয় না। ইঙ্গিত বিনামূল্যে, আর যেকোনো সময় শব্দটি দেখে নিতে পারেন।'),
        _ => ctx.t(
            'Pick a category, read the clue and tap letters to fill in the word. Wrong letters just fade. Hints are free, and "Show me the word" is always there. Every word you meet grows your plant.',
            'একটি বিষয় বেছে নিন, সূত্রটি পড়ুন এবং অক্ষর ট্যাপ করে শব্দটি পূরণ করুন। ভুল অক্ষর শুধু ঝাপসা হয়ে যায়। ইঙ্গিত বিনামূল্যে, আর "শব্দটি দেখান" সবসময় আছে। প্রতিটি নতুন শব্দে আপনার গাছটি বড় হয়।'),
      };

  @override
  Widget build(BuildContext context) {
    final m = mode;
    return GameShell(
      ctx: ctx,
      gameId: 'mindword',
      title: ctx.t('MindWord', 'মাইন্ডওয়ার্ড'),
      mode: m,
      background: MW.background,
      howToPlay: _howTo(m),
      builder: (_, shell) => _MindWordBoard(ctx, shell, mode: m),
    );
  }
}

enum _Screen { loading, picker, puzzle, card, myWords, review }

class _MindWordBoard extends StatefulWidget {
  const _MindWordBoard(this.ctx, this.shell, {required this.mode});
  final GameContext ctx;
  final ShellController shell;
  final String mode;

  @override
  State<_MindWordBoard> createState() => _MindWordBoardState();
}

class _MindWordBoardState extends State<_MindWordBoard> {
  late final GameContext c = widget.ctx;
  ShellController get shell => widget.shell;
  String get mode => widget.mode;
  final _rng = math.Random();
  final _started = clock.now();

  WordBank? bank;
  _Screen screen = _Screen.loading;
  _Screen cardBack = _Screen.puzzle;

  // Saved between visits (progress).
  late Adaptive adaptive;
  final Map<String, List<String>> learned = {};
  final List<String> saved = [];
  final List<String> recent = [];

  // The word in play.
  String category = 'relaxing';
  CluePuzzle? puzzle;
  DateTime wordStarted = clock.now();
  WordEntry? card;
  String? myWordsFilter;
  int reviewAt = 0;
  bool reviewShown = false;

  // This session, for the log.
  int attempted = 0, solved = 0, hints = 0, reveals = 0, savedNow = 0;
  final List<int> wrongs = [], times = [];

  FlutterTts? _tts;

  @override
  void initState() {
    super.initState();
    _restore(shell.savedProgress ?? const {});
    shell.setPartial(() => result(false), stats: softStats);
    HardwareKeyboard.instance.addHandler(_onKey);
    final loaded = _loaded;
    if (loaded != null) {
      _use(loaded);
    } else {
      _loadAssets().then((a) => mounted ? setState(() => _use(a)) : null);
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _tts?.stop().catchError((_) => null);
    super.dispose();
  }

  // ───────────── Progress ─────────────

  void _restore(Map<String, dynamic> p) {
    adaptive = Adaptive.fromJson(p['adaptive']);
    final l = p['learned'];
    if (l is Map) {
      for (final cat in mindwordCategories) {
        learned[cat] = [for (final w in (l[cat] is List ? l[cat] as List : const [])) '$w'];
      }
    }
    if (p['saved'] is List) saved.addAll([for (final w in p['saved'] as List) '$w']);
    if (p['recent'] is List) recent.addAll([for (final w in p['recent'] as List) '$w']);
    // Older progress may still hold the retired Daily Word's history ('daily', 'days', 'lastDay'): it is ignored.
  }

  Map<String, dynamic>? _saved() => shell.savedProgress;

  void _use(String words) {
    final b = bank = WordBank.parse(words, config: c.config);
    _start(b);
  }

  void _start(WordBank b) {
    final p = _saved() ?? const {};
    final current = p['current'];
    if (current is Map && current['mode'] == mode) {
      final restored = CluePuzzle.fromJson(current['puzzle'], b);
      if (restored != null && !restored.done) {
        category = mindwordCategories.contains(current['category']) ? current['category'] as String : restored.entry.category;
        puzzle = restored;
        attempted++;
        wordStarted = clock.now();
        screen = _Screen.puzzle;
        return;
      }
    }
    screen = _Screen.picker;
  }

  void _save() {
    final p = puzzle;
    final inPlay = p != null && !p.done && screen == _Screen.puzzle;
    // The hub shows "Continue: MindWord, Peaceful word".
    final (label, labelBn) = mode == 'relax'
        ? ('Relax Mode', 'রিল্যাক্স মোড')
        : ('${_catName(category, false)} word', '${_catName(category, true)} শব্দ');
    shell.saveProgress({
      'v': 1,
      'adaptive': adaptive.toJson(),
      'learned': learned,
      'saved': saved,
      'recent': recent,
      if (inPlay) 'current': {'mode': mode, 'category': category, 'puzzle': p.toJson()},
      if (inPlay) 'resume': {'label': label, 'labelBn': labelBn},
    });
  }

  // ───────────── Session log ─────────────

  GameResult result(bool completed) {
    final w = stats(wrongs), t = stats(times);
    return GameResult(completed: completed, mode: mode, metrics: {
      'mode': mode,
      if (attempted > 0) 'category': category,
      if (mode == 'clue') 'difficulty': adaptive.level,
      'wordsAttempted': attempted,
      'wordsSolved': solved,
      'hintsUsed': hints,
      'revealsUsed': reveals,
      'wrongLettersMean': round(w.mean, 2),
      'timePerWordMsMean': round(t.mean, 0),
      'timePerWordMsStd': round(t.std, 0),
      'wordsSaved': savedNow,
    });
  }

  /// Soft stats for the end sheet. Relax Mode shows none.
  List<SoftStat> softStats() {
    if (mode == 'relax') return const [];
    final minutes = math.max(1, (clock.now().difference(_started).inSeconds / 60).round());
    final met = solved + reveals;
    return [
      (c.t(met == 1 ? 'word met' : 'words met', 'টি শব্দ'), '$met'),
      (c.t('min of calm', 'মিনিট শান্ত সময়'), '$minutes'),
    ];
  }

  void _finishSession() {
    shell.finish(
      result(true),
      stats: softStats(),
      message: c.t('Lovely — thanks for playing with words.', 'চমৎকার — শব্দ নিয়ে খেলার জন্য ধন্যবাদ।'),
    );
  }

  // ───────────── Clue Mode and Relax Mode ─────────────

  void _pickCategory(String cat) {
    category = cat;
    _nextWord();
  }

  void _nextWord() {
    final b = bank!;
    final level = mode == 'clue' ? adaptive.level : (adaptive.level == 'challenging' ? 'medium' : adaptive.level);
    final entry = pickWord(b, category, level, recent, _rng.nextInt);
    setState(() {
      puzzle = CluePuzzle(entry);
      attempted++;
      wordStarted = clock.now();
      screen = _Screen.puzzle;
    });
    _save();
  }

  void _letter(String l) {
    final p = puzzle;
    if (p == null || shell.paused.value || screen != _Screen.puzzle) return;
    final r = p.guess(l);
    if (r == LetterResult.again) return;
    shell.haptics.tick();
    if (r == LetterResult.correct) {
      shell.sound.play(p.solved ? 'fx_solve' : 'fx_pop');
    } else {
      shell.sound.play('fx_soft');
    }
    setState(() {});
    if (p.solved) {
      shell.haptics.bump();
      _wordDone();
    } else {
      _save();
    }
  }

  void _hint(HintKind kind) {
    final p = puzzle;
    if (p == null || shell.paused.value) return;
    final ok = switch (kind) {
      HintKind.letter => p.revealLetter(_rng.nextInt) != null,
      HintKind.firstLetter => p.showFirstLetter(),
      _ => p.show(kind),
    };
    if (!ok) return;
    hints++;
    shell.sound.play('fx_sparkle');
    setState(() {});
    if (p.solved) {
      _wordDone();
    } else {
      _save();
    }
  }

  void _showWord() {
    final p = puzzle;
    if (p == null || p.done) return;
    p.reveal();
    reveals++;
    _wordDone();
  }

  /// A word is solved or shown: it's learned (the plant grows), then the Word Card.
  void _wordDone() {
    final p = puzzle!;
    times.add(clock.now().difference(wordStarted).inMilliseconds);
    wrongs.add(p.wrongLetters);
    if (p.solved) solved++;
    if (mode == 'clue') adaptive.record(revealed: p.revealed, hints: p.hintsUsed);
    final list = learned.putIfAbsent(p.entry.category, () => []);
    if (!list.contains(p.word)) list.add(p.word);
    recent
      ..remove(p.word)
      ..add(p.word);
    if (recent.length > 40) recent.removeAt(0);
    // Let the last letter land before the card comes up.
    Future.delayed(const Duration(milliseconds: 550), () {
      if (!mounted || puzzle != p) return;
      setState(() {
        card = p.entry;
        cardBack = _Screen.puzzle;
        screen = _Screen.card;
      });
      _save();
    });
    setState(() {});
    _save();
  }

  // ───────────── Keyboard (on screen and physical) ─────────────

  bool _onKey(KeyEvent e) {
    if (e is! KeyDownEvent || !mounted || shell.paused.value) return false;
    if (screen != _Screen.puzzle) return false;
    final ch = e.character;
    if (ch == null || !RegExp(r'^[a-zA-Z]$').hasMatch(ch)) return false;
    _letter(ch.toLowerCase());
    return true;
  }

  // ───────────── Word Card actions ─────────────

  Future<void> _speak(String word) async {
    try {
      final tts = _tts ??= FlutterTts();
      await tts.setLanguage('en-US');
      await tts.setSpeechRate(0.42);
      await tts.speak(word);
    } catch (_) {
      // No speech engine on this device: the button just does nothing.
    }
  }

  void _toggleSave(String word) {
    setState(() {
      if (saved.remove(word)) {
        savedNow = math.max(0, savedNow - 1);
      } else {
        saved.add(word);
        savedNow++;
      }
    });
    shell.haptics.tick();
    _save();
  }

  // ───────────── Build ─────────────

  @override
  Widget build(BuildContext context) {
    final b = bank;
    if (b == null || screen == _Screen.loading) return const Center(child: CircularProgressIndicator(color: MW.sea));
    final child = switch (screen) {
      _Screen.picker => _picker(),
      _Screen.puzzle => _puzzle(),
      _Screen.card => _card(),
      _Screen.myWords => _myWords(),
      _Screen.review => _review(),
      _Screen.loading => const SizedBox(),
    };
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: math.max(0, box.maxHeight - 24)),
          child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child)),
        ),
      ),
    );
  }

  String _catName(String cat, [bool? bn]) {
    final useBn = bn ?? c.bn;
    return switch (cat) {
      'educational' => useBn ? 'শিক্ষামূলক' : 'Educational',
      'relaxing' => useBn ? 'আরামদায়ক' : 'Relaxing',
      'motivational' => useBn ? 'অনুপ্রেরণামূলক' : 'Motivational',
      'peaceful' => useBn ? 'শান্তিময়' : 'Peaceful',
      _ => useBn ? 'শব্দভান্ডার' : 'Vocabulary',
    };
  }

  static const _catIcons = {
    'educational': Icons.lightbulb_outline_rounded,
    'relaxing': Icons.spa_outlined,
    'motivational': Icons.wb_sunny_outlined,
    'peaceful': Icons.self_improvement_rounded,
    'vocabulary': Icons.menu_book_outlined,
  };

  Widget _title(String text) => Semantics(
        header: true,
        child: Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: MW.ink)),
      );

  Widget _picker() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(mode == 'relax' ? c.t('Relax Mode', 'রিল্যাক্স মোড') : c.t('Pick a category', 'একটি বিষয় বেছে নিন')),
      const SizedBox(height: 4),
      Text(
        mode == 'relax'
            ? c.t('Nothing is counted — just words.', 'কিছুই গোনা হয় না — শুধু শব্দ।')
            : c.t('Every word you meet helps your plant grow.', 'প্রতিটি নতুন শব্দে আপনার গাছটি বড় হয়।'),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 15, color: MW.ink),
      ),
      const SizedBox(height: 12),
      for (final cat in mindwordCategories) ...[
        _categoryCard(cat),
        const SizedBox(height: 8),
      ],
      const SizedBox(height: 4),
      CalmButton(
        secondary: true,
        icon: Icons.bookmark_outline_rounded,
        label: c.t('My Words (${saved.length})', 'আমার শব্দ (${saved.length})'),
        onPressed: () => setState(() => screen = _Screen.myWords),
      ),
    ]);
  }

  Widget _categoryCard(String cat) {
    final n = learned[cat]?.length ?? 0;
    final total = bank!.inCategory(cat).length;
    final name = _catName(cat);
    final count = c.t('$n of $total words learned', '$total টির মধ্যে $nটি শব্দ শেখা হয়েছে');
    // One button for screen readers (its own tap action: the InkWell's is hidden with the children).
    return Semantics(
      button: true,
      label: mode == 'relax' ? name : '$name. $count',
      excludeSemantics: true,
      onTap: () => _pickCategory(cat),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _pickCategory(cat),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(children: [
              Icon(_catIcons[cat], color: MW.sea, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: MW.ink)),
                  if (mode != 'relax') Text(count, style: const TextStyle(fontSize: 14, color: MW.ink)),
                ]),
              ),
              if (mode != 'relax') SizedBox(width: 48, height: 56, child: CustomPaint(painter: PlantPainter(plantStage(n)))),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _puzzle() {
    final p = puzzle!;
    final e = p.entry;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Icon(_catIcons[e.category], color: MW.sea, size: 20),
        const SizedBox(width: 6),
        Expanded(child: Text(_catName(e.category), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: MW.ink))),
        TextButton(
          onPressed: () => setState(() {
            screen = _Screen.picker;
            _save();
          }),
          child: Text(c.t('Change', 'বদলান'), style: const TextStyle(fontSize: 15, color: MW.ink, decoration: TextDecoration.underline)),
        ),
      ]),
      const SizedBox(height: 6),
      Semantics(
        liveRegion: true,
        label: c.t('Clue: ${e.clue}', 'সূত্র: ${e.clue}'),
        excludeSemantics: true,
        child: Text(e.clue, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, height: 1.35, fontWeight: FontWeight.w600, color: MW.ink)),
      ),
      const SizedBox(height: 8),
      for (final k in [HintKind.shape, HintKind.definition, HintKind.synonym])
        if (p.shown.contains(k))
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              switch (k) {
                HintKind.shape => c.t('${e.pos.isEmpty ? 'A word' : 'A ${e.pos}'} with ${e.word.length} letters', '${e.word.length} অক্ষরের শব্দ (${e.pos})'),
                HintKind.definition => c.t('Meaning: ${e.definition}', 'অর্থ: ${e.definition}'),
                _ => c.t('Similar word: ${e.synonym}', 'কাছাকাছি শব্দ: ${e.synonym}'),
              },
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: MW.ink),
            ),
          ),
      const SizedBox(height: 10),
      _tiles(p),
      const SizedBox(height: 14),
      if (p.shouldOfferHelp) _helpCard(p),
      _keyboard(p),
      const SizedBox(height: 12),
      _hints(p),
    ]);
  }

  Widget _tiles(CluePuzzle p) {
    final tiles = p.tiles;
    return LayoutBuilder(builder: (context, box) {
      final size = math.min(52.0, (box.maxWidth - 6 * (tiles.length - 1)) / tiles.length);
      final shown = tiles.map((t) => t ?? '_').join(' ');
      return Semantics(
        label: c.t('Word, ${tiles.length} letters: $shown', 'শব্দ, ${tiles.length} অক্ষর: $shown'),
        excludeSemantics: true,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutBack,
              width: size,
              height: size * 1.15,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tiles[i] == null ? MW.tile : (p.revealed ? const Color(0xFFE8F1EE) : const Color(0xFFDDF0E6)),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: tiles[i] == null ? MW.tileLine : MW.sea, width: 2),
              ),
              child: Text((tiles[i] ?? '').toUpperCase(), style: TextStyle(fontSize: size * 0.55, fontWeight: FontWeight.w700, color: MW.ink)),
            ),
          ],
        ]),
      );
    });
  }

  Widget _helpCard(CluePuzzle p) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: MW.mint, width: 2)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(c.t('Want a little help?', 'একটু সাহায্য লাগবে?'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: MW.ink)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: CalmButton(label: c.t('Show a letter', 'একটি অক্ষর দেখান'), onPressed: () {
              p.helpOffered = true;
              _hint(HintKind.letter);
            })),
            const SizedBox(width: 8),
            Expanded(child: CalmButton(secondary: true, label: c.t('No thanks', 'না, ধন্যবাদ'), onPressed: () => setState(() => p.helpOffered = true))),
          ]),
        ]),
      );

  Widget _hints(CluePuzzle p) {
    Widget chip(String label, IconData icon, VoidCallback? onTap) => ActionChip(
          avatar: Icon(icon, size: 18, color: MW.ink),
          label: Text(label, style: const TextStyle(fontSize: 15, color: MW.ink)),
          backgroundColor: Colors.white,
          side: const BorderSide(color: MW.mint),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          materialTapTargetSize: MaterialTapTargetSize.padded,
          onPressed: onTap,
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(c.t('Hints (free, as many as you like)', 'ইঙ্গিত (বিনামূল্যে, যত খুশি)'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: MW.ink)),
      const SizedBox(height: 6),
      Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 4, children: [
        chip(c.t('A letter', 'একটি অক্ষর'), Icons.auto_awesome_rounded, () => _hint(HintKind.letter)),
        if (!p.tried.contains(p.word[0])) chip(c.t('First letter', 'প্রথম অক্ষর'), Icons.first_page_rounded, () => _hint(HintKind.firstLetter)),
        if (!p.shown.contains(HintKind.definition)) chip(c.t('Meaning', 'অর্থ'), Icons.menu_book_outlined, () => _hint(HintKind.definition)),
        if (p.entry.synonym.isNotEmpty && !p.shown.contains(HintKind.synonym)) chip(c.t('Similar word', 'কাছাকাছি শব্দ'), Icons.compare_arrows_rounded, () => _hint(HintKind.synonym)),
        if (!p.shown.contains(HintKind.shape)) chip(c.t('Word shape', 'শব্দের ধরন'), Icons.straighten_rounded, () => _hint(HintKind.shape)),
      ]),
      const SizedBox(height: 10),
      CalmButton(secondary: true, icon: Icons.visibility_outlined, label: c.t('Show me the word', 'শব্দটি দেখান'), onPressed: p.done ? null : _showWord),
    ]);
  }

  static const _rows = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];

  /// The on-screen keyboard: tried letters fade (or turn green).
  Widget _keyboard(CluePuzzle clue) {
    return LayoutBuilder(builder: (context, box) {
      final w = (box.maxWidth - 10 * 5) / 10; // each cell is w + 5 (its share of the gaps);
      Widget key(String k, {double flex = 1}) {
        final isLetter = k.length == 1;
        Color bg = Colors.white, fg = MW.ink;
        final label = k.toUpperCase();
        var spoken = k.toUpperCase();
        var enabled = true;
        void tap() => _letter(k);
        if (isLetter && clue.tried.contains(k)) {
          final right = clue.word.contains(k);
          bg = right ? const Color(0xFFDDF0E6) : const Color(0xFFF1F3F2);
          fg = right ? MW.ink : MW.ink.withValues(alpha: 0.35);
          enabled = false;
          spoken = '$spoken, ${right ? c.t('in the word', 'শব্দে আছে') : c.t('not in the word', 'শব্দে নেই')}';
        }
        // The tap area takes in half the gap on each side, so there is no dead space between keys
        // (ten keys across a 360-wide phone can't each be 48 wide, as on the phone's own keyboard).
        return SizedBox(
          width: w * flex + (flex - 1) * 5 + 5,
          height: 58,
          child: Semantics(
            button: true,
            enabled: enabled,
            label: spoken,
            excludeSemantics: true,
            onTap: enabled ? tap : null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: enabled ? tap : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.5, vertical: 3),
                child: Material(
                  color: bg,
                  borderRadius: BorderRadius.circular(10),
                  elevation: enabled ? 1 : 0,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: enabled ? tap : null,
                    child: Center(child: Text(label, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: fg))),
                  ),
                ),
              ),
            ),
          ),
        );
      }

      return Column(children: [
        for (final row in _rows)
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final l in row.split('')) key(l),
          ]),
      ]);
    });
  }

  Widget _card() {
    final e = card!;
    final inBank = bank!.lookup(e.word) != null && e.clue.isNotEmpty;
    final isSaved = saved.contains(e.word);
    final fromPuzzle = cardBack == _Screen.puzzle;
    final heading = fromPuzzle
        ? (puzzle?.revealed ?? false ? c.t('Learned a new word!', 'একটি নতুন শব্দ শিখলেন!') : c.t('You found it!', 'খুঁজে পেয়েছেন!'))
        : c.t('Word Card', 'শব্দ কার্ড');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(heading),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 6))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(e.word, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: MW.ink)),
              ),
            ),
            IconButton.filledTonal(
              tooltip: c.t('Hear "${e.word}"', '"${e.word}" শুনুন'),
              iconSize: 26,
              onPressed: () => _speak(e.word),
              icon: const Icon(Icons.volume_up_rounded),
            ),
          ]),
          if (e.pos.isNotEmpty) Text(e.pos, style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: MW.ink)),
          if (e.definition.isNotEmpty) ...[const SizedBox(height: 12), Text(e.definition, style: const TextStyle(fontSize: 18, height: 1.4, color: MW.ink))],
          if (e.example.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('“${e.example}”', style: const TextStyle(fontSize: 16, height: 1.4, fontStyle: FontStyle.italic, color: MW.ink)),
          ],
          if (e.synonym.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(c.t('Similar: ${e.synonym}', 'কাছাকাছি: ${e.synonym}'), style: const TextStyle(fontSize: 15, color: MW.ink)),
          ],
          if (e.affirmation.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFE6F4EC), borderRadius: BorderRadius.circular(14)),
              child: Text(e.affirmation, style: const TextStyle(fontSize: 17, height: 1.4, fontWeight: FontWeight.w600, color: MW.ink)),
            ),
          ],
        ]),
      ),
      const SizedBox(height: 12),
      if (inBank)
        CalmButton(
          secondary: true,
          icon: isSaved ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
          label: isSaved ? c.t('Saved to My Words', 'আমার শব্দে রাখা হয়েছে') : c.t('Save to My Words', 'আমার শব্দে রাখুন'),
          onPressed: () => _toggleSave(e.word),
        ),
      const SizedBox(height: 8),
      if (fromPuzzle) ...[
        CalmButton(label: c.t('Next word', 'পরের শব্দ'), icon: Icons.arrow_forward_rounded, onPressed: _nextWord),
        const SizedBox(height: 8),
        CalmButton(secondary: true, label: c.t('Done for now', 'আপাতত এটুকুই'), icon: Icons.check_rounded, onPressed: _finishSession),
      ] else
        CalmButton(secondary: true, label: c.t('Back to My Words', 'আমার শব্দে ফিরে যান'), icon: Icons.arrow_back_rounded, onPressed: () => setState(() => screen = cardBack)),
    ]);
  }

  Widget _myWords() {
    final b = bank!;
    final entries = [for (final w in saved.reversed) ?b.lookup(w)].where((e) => myWordsFilter == null || e.category == myWordsFilter).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        IconButton(
          tooltip: c.t('Back to categories', 'বিষয়ে ফিরে যান'),
          onPressed: () => setState(() => screen = _Screen.picker),
          icon: const Icon(Icons.arrow_back_rounded, color: MW.ink),
        ),
        Expanded(child: _title(c.t('My Words', 'আমার শব্দ'))),
        const SizedBox(width: 48),
      ]),
      const SizedBox(height: 8),
      Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 4, children: [
        for (final cat in [null, ...mindwordCategories])
          ChoiceChip(
            label: Text(cat == null ? c.t('All', 'সব') : _catName(cat), style: const TextStyle(fontSize: 14, color: MW.ink)),
            selected: myWordsFilter == cat,
            selectedColor: MW.mint,
            backgroundColor: Colors.white,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onSelected: (_) => setState(() => myWordsFilter = cat),
          ),
      ]),
      const SizedBox(height: 10),
      if (entries.isEmpty)
        Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            saved.isEmpty ? c.t('Words you save from a Word Card will be kept here.', 'শব্দ কার্ড থেকে রাখা শব্দগুলো এখানে থাকবে।') : c.t('No saved words in this category yet.', 'এই বিষয়ে এখনো কোনো শব্দ রাখা হয়নি।'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: MW.ink),
          ),
        )
      else ...[
        CalmButton(
          icon: Icons.style_outlined,
          label: c.t('Review these words', 'শব্দগুলো ঝালিয়ে নিন'),
          onPressed: () => setState(() {
            reviewAt = 0;
            reviewShown = false;
            screen = _Screen.review;
          }),
        ),
        const SizedBox(height: 8),
        for (final e in entries)
          Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 6),
            child: ListTile(
              title: Text(e.word, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: MW.ink)),
              subtitle: Text(e.definition, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, color: MW.ink)),
              trailing: const Icon(Icons.chevron_right_rounded, color: MW.ink),
              onTap: () => setState(() {
                card = e;
                cardBack = _Screen.myWords;
                screen = _Screen.card;
              }),
            ),
          ),
      ],
    ]);
  }

  /// Review: a saved word's clue first; tap to see the word and its meaning.
  Widget _review() {
    final b = bank!;
    final entries = [for (final w in saved.reversed) ?b.lookup(w)].where((e) => myWordsFilter == null || e.category == myWordsFilter).toList();
    if (entries.isEmpty) return _myWords();
    final e = entries[reviewAt % entries.length];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        IconButton(
          tooltip: c.t('Back to My Words', 'আমার শব্দে ফিরে যান'),
          onPressed: () => setState(() => screen = _Screen.myWords),
          icon: const Icon(Icons.arrow_back_rounded, color: MW.ink),
        ),
        Expanded(child: _title(c.t('Review', 'ঝালিয়ে নিন'))),
        const SizedBox(width: 48),
      ]),
      Text(c.t('${reviewAt % entries.length + 1} of ${entries.length}', '${entries.length}টির মধ্যে ${reviewAt % entries.length + 1}'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: MW.ink)),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
        child: Column(children: [
          Text(e.clue, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, height: 1.35, fontWeight: FontWeight.w600, color: MW.ink)),
          const SizedBox(height: 16),
          if (reviewShown) ...[
            Text(e.word, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: MW.sea)),
            const SizedBox(height: 6),
            Text(e.definition, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, color: MW.ink)),
          ] else
            CalmButton(secondary: true, label: c.t('Show the word', 'শব্দটি দেখান'), icon: Icons.visibility_outlined, onPressed: () => setState(() => reviewShown = true)),
        ]),
      ),
      const SizedBox(height: 12),
      CalmButton(
        label: c.t('Next', 'পরেরটি'),
        icon: Icons.arrow_forward_rounded,
        onPressed: () => setState(() {
          reviewAt++;
          reviewShown = false;
        }),
      ),
    ]);
  }
}

/// The plant's stage (0 seed … 5 in flower) for the number of words learned in a category. It only ever grows.
int plantStage(int learned) => switch (learned) {
      0 => 0,
      < 5 => 1,
      < 15 => 2,
      < 30 => 3,
      < 60 => 4,
      _ => 5,
    };

/// A small potted plant that grows with the words learned: a seed, a sprout, leaves, a bud, then a flower.
class PlantPainter extends CustomPainter {
  PlantPainter(this.stage);
  final int stage;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final pot = Path()
      ..moveTo(w * 0.22, h * 0.72)
      ..lineTo(w * 0.78, h * 0.72)
      ..lineTo(w * 0.68, h * 0.98)
      ..lineTo(w * 0.32, h * 0.98)
      ..close();
    canvas.drawPath(pot, Paint()..color = const Color(0xFFE3A587));
    canvas.drawRect(Rect.fromLTWH(w * 0.18, h * 0.68, w * 0.64, h * 0.07), Paint()..color = const Color(0xFFD08D6E));
    if (stage == 0) {
      canvas.drawOval(Rect.fromCenter(center: Offset(w / 2, h * 0.66), width: w * 0.16, height: h * 0.07), Paint()..color = const Color(0xFF8D6E63));
      return;
    }
    final stemTop = h * (0.68 - 0.11 * stage);
    final green = Paint()
      ..color = MW.sea
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w / 2, h * 0.68), Offset(w / 2, stemTop), green);
    final leaf = Paint()..color = const Color(0xFF7CC39F);
    void leafAt(double y, bool left) {
      final dx = left ? -1 : 1;
      canvas.save();
      canvas.translate(w / 2, y);
      canvas.rotate(dx * -0.5);
      canvas.drawOval(Rect.fromCenter(center: Offset(dx * w * 0.13, 0), width: w * 0.26, height: h * 0.09), leaf);
      canvas.restore();
    }

    final pairs = math.min(stage, 3);
    for (var i = 0; i < pairs; i++) {
      final y = h * 0.62 - i * (h * 0.62 - stemTop) / math.max(pairs, 1) * 0.85;
      leafAt(y, true);
      if (stage > 1) leafAt(y - h * 0.03, false);
    }
    if (stage == 4) canvas.drawCircle(Offset(w / 2, stemTop), w * 0.07, Paint()..color = const Color(0xFFF2B5C6));
    if (stage == 5) {
      final petal = Paint()..color = const Color(0xFFF2B5C6);
      for (var i = 0; i < 6; i++) {
        final a = i * math.pi / 3;
        canvas.drawCircle(Offset(w / 2 + math.cos(a) * w * 0.09, stemTop + math.sin(a) * w * 0.09), w * 0.075, petal);
      }
      canvas.drawCircle(Offset(w / 2, stemTop), w * 0.07, Paint()..color = const Color(0xFFF6D58E));
    }
  }

  @override
  bool shouldRepaint(PlantPainter old) => old.stage != stage;
}
