import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../common/shell.dart';
import '../core.dart';

/// Card faces: built-in icons with a warm colour each (no emoji font needed).
const _faces = <String, (IconData, Color)>{
  'sunrise': (Icons.wb_twilight_rounded, Color(0xFFF4A261)), 'tea': (Icons.emoji_food_beverage_rounded, Color(0xFF8D6E63)),
  'rain': (Icons.water_drop_rounded, Color(0xFF5FA8D3)), 'friend': (Icons.people_alt_rounded, Color(0xFFE07A5F)),
  'music': (Icons.music_note_rounded, Color(0xFF9B72CF)), 'garden': (Icons.local_florist_rounded, Color(0xFFE5739D)),
  'book': (Icons.menu_book_rounded, Color(0xFF2F6F6A)), 'sea': (Icons.sailing_rounded, Color(0xFF3D8FB5)),
  'sun': (Icons.wb_sunny_rounded, Color(0xFFF2B33D)), 'cat': (Icons.pets_rounded, Color(0xFF8D6E63)),
  'family': (Icons.family_restroom_rounded, Color(0xFFE07A5F)), 'food': (Icons.ramen_dining_rounded, Color(0xFFD08C60)),
  'walk': (Icons.directions_walk_rounded, Color(0xFF4E8C5A)), 'stars': (Icons.auto_awesome_rounded, Color(0xFFF2B33D)),
};
(IconData, Color) _face(String k) => _faces[k] ?? (Icons.auto_awesome_rounded, const Color(0xFFF2B33D));

const _bn = {
  'sunrise': 'সূর্যোদয়', 'tea': 'চা', 'rain': 'বৃষ্টি', 'friend': 'বন্ধু', 'music': 'গান', 'garden': 'বাগান', 'book': 'বই', 'sea': 'সমুদ্র',
};

/// Gentle memory matching with joyful cards, then an optional one-line reflection. No timer, no fail state.
class EchoesOfJoyGame extends StatelessWidget {
  const EchoesOfJoyGame(this.ctx, {super.key});
  final GameContext ctx;

  @override
  Widget build(BuildContext context) => GameShell(
        ctx: ctx,
        title: ctx.t('Echoes of Joy', 'আনন্দের প্রতিধ্বনি'),
        mode: 'classic',
        music: 'stream',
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
  late final List<String> kinds = c.strings('cards', const ['sunrise', 'tea', 'friend', 'music', 'garden', 'sea']).take(8).toList();
  late final List<String> deck = ([...kinds, ...kinds]..shuffle(math.Random()));
  late final Set<int> matched = {};
  final List<int> open = [];
  final clock = GameClock();
  final note = TextEditingController();
  int mismatches = 0;
  bool busy = false, reflecting = false;
  String? favourite;

  bool get allMatched => matched.length == deck.length;

  @override
  void initState() {
    super.initState();
    // If the person leaves part-way, the session is logged with where they got to.
    shell.setPartial(() => result(false), stats: stats);
  }

  List<SoftStat> stats() => [
        (c.t('pairs found', 'টি জোড়া'), '${matched.length ~/ 2}'),
        (c.t('min of calm', 'মিনিট শান্ত সময়'), '${math.max(1, (clock.elapsedMs / 60000).round())}'),
      ];

  void flip(int i) {
    if (busy || open.contains(i) || matched.contains(i)) return;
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
        open.clear();
      });
      if (allMatched) Future.delayed(const Duration(milliseconds: 500), () => mounted ? setState(() => reflecting = true) : null);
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
      if (favourite != null) 'favourite': favourite!,
    };
  }

  String label(String k) => c.bn ? (_bn[k] ?? k) : k[0].toUpperCase() + k.substring(1);

  GameResult result(bool completed) {
    final text = [if (favourite != null) label(favourite!), note.text.trim()].where((s) => s.isNotEmpty).join(' — ');
    return GameResult(completed: completed, metrics: metrics(), freeText: text.isEmpty ? null : text);
  }

  @override
  Widget build(BuildContext context) {
    if (reflecting) return _reflection();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
        child: Text(c.t('Find the matching pairs. Take your time.', 'মিলে যাওয়া জোড়াগুলো খুঁজুন। তাড়াহুড়ো নেই।'), style: TextStyle(fontSize: 15, color: Calm.ink.withValues(alpha: 0.7))),
      ),
      Expanded(child: _board()),
    ]);
  }

  Widget _board() {
    final cols = deck.length <= 12 ? 3 : 4;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: GridView.count(
            crossAxisCount: cols,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            shrinkWrap: true,
            children: [
              for (var i = 0; i < deck.length; i++)
                _Card(
                  face: _face(deck[i]),
                  label: label(deck[i]),
                  up: open.contains(i) || matched.contains(i),
                  matched: matched.contains(i),
                  onTap: () => flip(i),
                  hidden: c.t('Hidden card ${i + 1}', 'লুকানো কার্ড ${i + 1}'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reflection() {
    final prompt = c.config['reflectionPrompt'] is String ? c.config['reflectionPrompt'] as String : c.t('Which card felt good today?', 'আজ কোন কার্ডটি ভালো লাগল?');
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(c.t('All pairs found', 'সব জোড়া পাওয়া গেছে'), style: const TextStyle(fontSize: 18, color: Calm.sage, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Text(prompt, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Calm.ink)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: [
            for (final k in kinds)
              ChoiceChip(avatar: Icon(_face(k).$1, color: _face(k).$2, size: 18), label: Text(label(k)), selected: favourite == k, onSelected: (on) => setState(() => favourite = on ? k : null)),
          ],
        ),
        const SizedBox(height: 16),
        TextField(controller: note, maxLength: 200, maxLines: 2, decoration: InputDecoration(labelText: c.t('A few words about it (optional)', 'এ নিয়ে কয়েকটি কথা (ঐচ্ছিক)'))),
        const SizedBox(height: 12),
        CalmButton(
          label: c.t('Finish', 'শেষ করুন'),
          onPressed: () => shell.finish(result(true), stats: stats(), message: c.t('Lovely — you found every pair.', 'চমৎকার — আপনি সব জোড়া খুঁজে পেয়েছেন।')),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.face, required this.label, required this.up, required this.matched, required this.onTap, required this.hidden});
  final (IconData, Color) face;
  final String label, hidden;
  final bool up, matched;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: !up,
      label: up ? label : hidden,
      child: GestureDetector(
        onTap: onTap,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: up ? 1 : 0),
          duration: const Duration(milliseconds: 300),
          builder: (_, v, _) {
            final showFace = v > 0.5;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()..rotateY(math.pi * v),
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()..rotateY(showFace ? math.pi : 0),
                child: Container(
                  decoration: BoxDecoration(
                    color: showFace ? (matched ? Calm.sageLight : Colors.white) : Calm.sage,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: matched ? Calm.sage : Calm.sand2, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: showFace
                      ? Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(face.$1, size: 36, color: face.$2),
                          Text(label, style: const TextStyle(fontSize: 12, color: Calm.ink)),
                        ])
                      : const Icon(Icons.favorite_rounded, color: Colors.white54),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
