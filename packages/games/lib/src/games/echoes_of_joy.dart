import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../common/look.dart';
import '../common/shell.dart';
import '../core.dart';

/// Card faces: built-in icons with a warm colour each (no emoji font needed).
const _faces = <String, (IconData, Color)>{
  'sunrise': (Icons.wb_twilight_rounded, Color(0xFFE8893F)), 'tea': (Icons.emoji_food_beverage_rounded, Color(0xFF8D6E63)),
  'rain': (Icons.water_drop_rounded, Color(0xFF3D8FC4)), 'friend': (Icons.people_alt_rounded, Color(0xFFD9614A)),
  'music': (Icons.music_note_rounded, Color(0xFF8A5FC7)), 'garden': (Icons.local_florist_rounded, Color(0xFFD9578C)),
  'book': (Icons.menu_book_rounded, Color(0xFF2F6F6A)), 'sea': (Icons.sailing_rounded, Color(0xFF2E7FA8)),
  'sun': (Icons.wb_sunny_rounded, Color(0xFFD99A1E)), 'cat': (Icons.pets_rounded, Color(0xFF8D6E63)),
  'family': (Icons.family_restroom_rounded, Color(0xFFD9614A)), 'food': (Icons.ramen_dining_rounded, Color(0xFFC0753F)),
  'walk': (Icons.directions_walk_rounded, Color(0xFF3F7F4A)), 'stars': (Icons.auto_awesome_rounded, Color(0xFFD99A1E)),
};
(IconData, Color) _face(String k) => _faces[k] ?? (Icons.auto_awesome_rounded, const Color(0xFFD99A1E));

const _bn = {
  'sunrise': 'সূর্যোদয়', 'tea': 'চা', 'rain': 'বৃষ্টি', 'friend': 'বন্ধু', 'music': 'গান', 'garden': 'বাগান', 'book': 'বই', 'sea': 'সমুদ্র',
  'sun': 'রোদ', 'cat': 'বিড়াল', 'family': 'পরিবার', 'food': 'খাবার', 'walk': 'হাঁটা', 'stars': 'তারা',
};

/// The three board sizes; the gentle adaptive difficulty moves between them (never mentioned to the person).
const echoesGrids = [(cols: 3, rows: 4), (cols: 4, rows: 4), (cols: 4, rows: 5)];

/// Next board size after a finished round: up after an easy round (no more mismatches than pairs), down after a
/// hard one (more than twice as many), otherwise the same.
int nextEchoesLevel(int level, {required int pairs, required int mismatches}) {
  if (mismatches <= pairs) return math.min(level + 1, echoesGrids.length - 1);
  if (mismatches > 2 * pairs) return math.max(level - 1, 0);
  return level;
}

/// Gentle memory matching with joyful cards, then an optional one-line reflection. No timer, no fail state.
class EchoesOfJoyGame extends StatelessWidget {
  const EchoesOfJoyGame(this.ctx, {super.key});
  final GameContext ctx;

  @override
  Widget build(BuildContext context) => GameShell(
        ctx: ctx,
        gameId: 'echoes_of_joy',
        title: ctx.t('Echoes of Joy', 'আনন্দের প্রতিধ্বনি'),
        mode: 'classic',
        background: const Color(0xFFFFF6F1),
        howToPlay: ctx.t(
          'Turn over two cards at a time to find the matching pairs of happy moments. There is no timer — take your time. When every pair is found, you can note which one felt good today.',
          'একবারে দুটি কার্ড উল্টে আনন্দের মুহূর্তের মিলে যাওয়া জোড়াগুলো খুঁজুন। কোনো সময়সীমা নেই — ধীরে খেলুন। সব জোড়া পাওয়া গেলে আজ কোনটি ভালো লাগল তা লিখে রাখতে পারেন।',
        ),
        builder: (_, shell) => _EchoesBoard(ctx, shell),
      );
}

class _EchoesBoard extends StatefulWidget {
  const _EchoesBoard(this.ctx, this.shell);
  final GameContext ctx;
  final ShellController shell;

  @override
  State<_EchoesBoard> createState() => _EchoesBoardState();
}

class _EchoesBoardState extends State<_EchoesBoard> {
  late final GameContext c = widget.ctx;
  ShellController get shell => widget.shell;

  /// Board size from the saved progress (adaptive difficulty), 3×4 to start.
  late final int level = ((shell.savedProgress?['level'] as num?)?.toInt() ?? 0).clamp(0, echoesGrids.length - 1);
  late final grid = echoesGrids[level];
  late final int pairs = grid.cols * grid.rows ~/ 2;

  /// The admin's cards first, then the built-in ones, so every board size has enough faces.
  late final List<String> kinds = {...c.strings('cards', const []).where(_faces.containsKey), ..._faces.keys}.take(pairs).toList();
  late final List<String> deck = ([...kinds, ...kinds]..shuffle(math.Random()));
  late final Set<int> matched = {};
  final Set<int> glowing = {};
  final List<int> open = [];
  final clock = GameClock();
  final note = TextEditingController();
  int mismatches = 0;
  bool busy = false, reflecting = false;
  String? favourite;

  bool get allMatched => matched.length == deck.length;
  String get gridSize => '${grid.cols}x${grid.rows}';

  @override
  void initState() {
    super.initState();
    // If the person leaves part-way, the session is logged with where they got to.
    shell.setPartial(() => result(false), stats: stats);
  }

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  List<SoftStat> stats() => [
        (c.t('pairs found', 'টি জোড়া'), '${matched.length ~/ 2}'),
        (c.t('min of calm', 'মিনিট শান্ত সময়'), '${math.max(1, (clock.elapsedMs / 60000).round())}'),
      ];

  void flip(int i) {
    if (busy || open.contains(i) || matched.contains(i) || shell.paused.value) return;
    shell.sound.play('fx_flip');
    shell.haptics.tick();
    setState(() => open.add(i));
    if (open.length < 2) return;
    final a = open[0], b = open[1];
    if (deck[a] == deck[b]) {
      shell.sound.play('fx_match');
      shell.haptics.bump();
      setState(() {
        matched..add(a)..add(b);
        glowing..add(a)..add(b);
        open.clear();
      });
      // The soft glow fades back to a calm matched card.
      Future.delayed(const Duration(milliseconds: 700), () => mounted ? setState(() => glowing..remove(a)..remove(b)) : null);
      if (allMatched) Future.delayed(const Duration(milliseconds: 650), () => mounted ? setState(() => reflecting = true) : null);
    } else {
      mismatches++;
      busy = true;
      Future.delayed(const Duration(milliseconds: 850), () {
        if (!mounted) return;
        setState(() {
          open.clear();
          busy = false;
        });
      });
    }
  }

  Map<String, Object> metrics() {
    final minutes = math.max(clock.elapsedMs / 60000, 0.05);
    return {
      'pairsFound': matched.length ~/ 2,
      'mismatches': mismatches,
      'pairsPerMinute': round((matched.length / 2) / minutes, 1),
      'gridSize': gridSize,
      if (favourite != null) 'favourite': favourite!,
    };
  }

  String label(String k) => c.bn ? (_bn[k] ?? k) : k[0].toUpperCase() + k.substring(1);

  GameResult result(bool completed) {
    final text = [if (favourite != null) label(favourite!), note.text.trim()].where((s) => s.isNotEmpty).join(' — ');
    return GameResult(completed: completed, metrics: metrics(), freeText: text.isEmpty ? null : text);
  }

  void finish() {
    // Next time: a slightly bigger or smaller board, depending on how this one went.
    shell.saveProgress({'level': nextEchoesLevel(level, pairs: pairs, mismatches: mismatches)});
    shell.finish(result(true), stats: stats(), message: c.t('Lovely — you found every pair.', 'চমৎকার — আপনি সব জোড়া খুঁজে পেয়েছেন।'));
  }

  @override
  Widget build(BuildContext context) {
    if (reflecting) return _reflection();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
        child: Text(c.t('Find the matching pairs. Take your time.', 'মিলে যাওয়া জোড়াগুলো খুঁজুন। তাড়াহুড়ো নেই।'), style: TextStyle(fontSize: 15, color: Calm.ink.withValues(alpha: 0.72))),
      ),
      Expanded(child: _board()),
    ]);
  }

  /// The grid always fits the screen (no scrolling); cards stay at least 56 dp.
  Widget _board() {
    return LayoutBuilder(builder: (context, box) {
      const gap = 10.0, pad = 16.0;
      final w = math.min(box.maxWidth - 2 * pad, 520.0);
      final h = box.maxHeight - 2 * pad;
      final cellW = (w - gap * (grid.cols - 1)) / grid.cols;
      final cellH = (h - gap * (grid.rows - 1)) / grid.rows;
      final side = math.max(56.0, math.min(cellW, cellH / 1.15));
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(pad),
          child: SizedBox(
            width: side * grid.cols + gap * (grid.cols - 1),
            child: Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < deck.length; i++)
                  SizedBox(
                    width: side,
                    height: side * 1.15,
                    child: _Card(
                      face: _face(deck[i]),
                      label: label(deck[i]),
                      up: open.contains(i) || matched.contains(i),
                      matched: matched.contains(i),
                      glowing: glowing.contains(i),
                      onTap: () => flip(i),
                      hidden: c.t('Hidden card ${i + 1}', 'লুকানো কার্ড ${i + 1}'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _reflection() {
    final prompt = c.config['reflectionPrompt'] is String ? c.config['reflectionPrompt'] as String : c.t('Which card felt good today?', 'আজ কোন কার্ডটি ভালো লাগল?');
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 6))]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Icons.auto_awesome_rounded, color: Color(0xFFD9578C)),
              const SizedBox(width: 8),
              Text(c.t('All pairs found', 'সব জোড়া পাওয়া গেছে'), style: const TextStyle(fontSize: 17, color: Calm.sageDeep, fontWeight: FontWeight.w600)),
            ]),
            const SizedBox(height: 10),
            Text(prompt, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Calm.ink)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: [
                for (final k in kinds)
                  ChoiceChip(
                    avatar: Icon(_face(k).$1, color: _face(k).$2, size: 18),
                    label: Text(label(k)),
                    selected: favourite == k,
                    onSelected: (on) => setState(() => favourite = on ? k : null),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(controller: note, maxLength: 200, maxLines: 2, decoration: InputDecoration(labelText: c.t('A few words about it (optional)', 'এ নিয়ে কয়েকটি কথা (ঐচ্ছিক)'))),
            const SizedBox(height: 12),
            CalmButton(label: c.t('Finish', 'শেষ করুন'), onPressed: finish),
          ]),
        ),
      ],
    );
  }
}

/// One card: a soft 3D turn, an illustrated face (a tinted badge with the icon and its name), and a gentle glow
/// when it's matched. With reduced motion, the turn is instant.
class _Card extends StatelessWidget {
  const _Card({required this.face, required this.label, required this.up, required this.matched, required this.glowing, required this.onTap, required this.hidden});
  final (IconData, Color) face;
  final String label, hidden;
  final bool up, matched, glowing;
  final VoidCallback onTap;

  static final _back = GameLook.of('echoes_of_joy');

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Semantics(
      button: !up,
      label: up ? label : hidden,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedScale(
          scale: glowing ? 1.06 : 1,
          duration: Duration(milliseconds: reduceMotion ? 0 : 220),
          curve: Curves.easeOut,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: up ? 1 : 0),
            duration: Duration(milliseconds: reduceMotion ? 0 : 320),
            curve: Curves.easeOut,
            builder: (_, v, _) {
              final showFace = v > 0.5;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0015) // a little perspective for the turn
                  ..rotateY(math.pi * v),
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()..rotateY(showFace ? math.pi : 0),
                  child: showFace ? _faceSide() : _backSide(),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _backSide() => Container(
        decoration: BoxDecoration(
          gradient: _back.gradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 10, offset: Offset(0, 4))],
        ),
        alignment: Alignment.center,
        child: Icon(Icons.favorite_rounded, color: Colors.white.withValues(alpha: 0.7), size: 28),
      );

  Widget _faceSide() => AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: matched ? Color.lerp(Colors.white, face.$2, 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: matched ? face.$2.withValues(alpha: 0.55) : const Color(0xFFF3E4DC), width: 2),
          boxShadow: [
            if (glowing) BoxShadow(color: face.$2.withValues(alpha: 0.45), blurRadius: 18, spreadRadius: 2)
            else const BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 3)),
          ],
        ),
        padding: const EdgeInsets.all(6),
        child: FittedBox(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(shape: BoxShape.circle, color: face.$2.withValues(alpha: 0.16)),
              child: Icon(face.$1, size: 30, color: face.$2),
            ),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Calm.ink)),
          ]),
        ),
      );
}
