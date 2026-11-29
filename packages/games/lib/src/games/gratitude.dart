import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../core.dart';

/// Night sky; chosen gratitude stars are joined into a constellation.
class ConstellationScene extends FlameGame {
  ConstellationScene(this.points);
  final List<Offset> points; // relative 0..1
  final List<int> joined = [];
  double t = 0;
  final _bg = List.generate(60, (i) => (Offset(math.Random(i).nextDouble(), math.Random(i * 7 + 1).nextDouble()), i * 0.37));

  @override
  Color backgroundColor() => Calm.nightDeep;

  @override
  void update(double dt) {
    super.update(dt);
    t += dt;
  }

  Offset at(int i) => Offset(points[i].dx * size.x, points[i].dy * size.y);

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    for (final (p, ph) in _bg) {
      canvas.drawCircle(Offset(p.dx * size.x, p.dy * size.y), 1.2, Paint()..color = Colors.white.withValues(alpha: 0.3 + 0.25 * math.sin(t + ph)));
    }
    final line = Paint()..color = Calm.gold.withValues(alpha: 0.7)..strokeWidth = 2.5..strokeCap = StrokeCap.round;
    for (var k = 1; k < joined.length; k++) {
      canvas.drawLine(at(joined[k - 1]), at(joined[k]), line);
    }
    for (var i = 0; i < points.length; i++) {
      final on = joined.contains(i);
      final r = on ? 9.0 : 5 + math.sin(t * 2 + i) * 1.2;
      if (on) canvas.drawCircle(at(i), 22, Paint()..color = Calm.gold.withValues(alpha: 0.25)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
      canvas.drawCircle(at(i), r, Paint()..color = on ? Calm.gold : Colors.white.withValues(alpha: 0.85));
    }
  }
}

const _tagBn = {'family': 'পরিবার', 'friends': 'বন্ধু', 'food': 'খাবার', 'nature': 'প্রকৃতি', 'learning': 'শেখা', 'rest': 'বিশ্রাম', 'music': 'গান', 'kindness': 'দয়া'};

class GratitudeGame extends StatefulWidget {
  const GratitudeGame(this.ctx, {super.key});
  final GameContext ctx;

  @override
  State<GratitudeGame> createState() => _GratitudeGameState();
}

class _GratitudeGameState extends State<GratitudeGame> {
  late final GameContext c = widget.ctx;
  late final List<String> tags = c.strings('tags', const ['family', 'friends', 'food', 'nature', 'rest', 'music']).take(10).toList();
  late final int maxPicks = c.integer('maxPicks', 3);
  late final List<Offset> pts = () {
    final r = math.Random(3);
    return List.generate(tags.length, (i) {
      final col = i % 3, row = i ~/ 3;
      return Offset(0.18 + col * 0.32 + (r.nextDouble() - 0.5) * 0.12, 0.14 + row * 0.24 + (r.nextDouble() - 0.5) * 0.08);
    });
  }();
  late final scene = ConstellationScene(pts);
  final clock = GameClock();
  final note = TextEditingController();
  int? firstMs;
  bool writing = false;

  String label(String t) => c.bn ? (_tagBn[t] ?? t) : t[0].toUpperCase() + t.substring(1);

  void pick(int i) {
    setState(() {
      if (scene.joined.contains(i)) {
        scene.joined.remove(i);
      } else if (scene.joined.length < maxPicks) {
        firstMs ??= clock.elapsedMs;
        scene.joined.add(i);
      }
    });
  }

  GameResult result(bool completed) => GameResult(
        completed: completed,
        metrics: {
          'tagsChosen': scene.joined.length,
          if (firstMs != null) 'firstTagLatencyMs': firstMs!,
          if (scene.joined.isNotEmpty) 'tags': [for (final i in scene.joined) tags[i]],
        },
        freeText: note.text.trim().isEmpty ? null : note.text.trim(),
      );

  @override
  Widget build(BuildContext context) {
    return GameFrame(
      dark: true,
      title: c.t('Gratitude Constellation', 'কৃতজ্ঞতার নক্ষত্রমণ্ডল'),
      subtitle: c.t('Tap up to $maxPicks stars for things you are grateful for today.', 'আজ যেসব কিছুর জন্য কৃতজ্ঞ, এমন $maxPicksটি পর্যন্ত তারায় ট্যাপ করুন।'),
      onExit: () => c.onDone(result(scene.joined.isNotEmpty)),
      child: writing
          ? ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  c.t('Your constellation: ${scene.joined.map((i) => label(tags[i])).join(' · ')}', 'আপনার নক্ষত্রমণ্ডল: ${scene.joined.map((i) => label(tags[i])).join(' · ')}'),
                  style: const TextStyle(fontSize: 20, color: Calm.gold, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: note, maxLength: 300, maxLines: 3, style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: c.t('Anything you want to remember about it? (optional)', 'এ নিয়ে কিছু মনে রাখতে চান? (ঐচ্ছিক)'),
                    labelStyle: const TextStyle(color: Colors.white70), filled: true, fillColor: Colors.white10,
                    counterStyle: const TextStyle(color: Colors.white38),
                  ),
                ),
                const SizedBox(height: 12),
                CalmButton(dark: true, label: c.t('Finish', 'শেষ করুন'), onPressed: () => c.onDone(result(true))),
              ],
            )
          : LayoutBuilder(
              builder: (_, box) => Stack(
                children: [
                  Positioned.fill(child: GameWidget(game: scene)),
                  for (var i = 0; i < tags.length; i++)
                    Positioned(
                      left: pts[i].dx * box.maxWidth - 50,
                      top: pts[i].dy * box.maxHeight - 30,
                      width: 100,
                      height: 74,
                      child: Semantics(
                        button: true,
                        selected: scene.joined.contains(i),
                        label: label(tags[i]),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => pick(i),
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Text(label(tags[i]), style: TextStyle(color: scene.joined.contains(i) ? Calm.gold : Colors.white70, fontWeight: FontWeight.w600, fontSize: 15)),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    left: 20, right: 20, bottom: 20,
                    child: CalmButton(dark: true, label: c.t('Done', 'হয়ে গেছে'), onPressed: scene.joined.isEmpty ? null : () => setState(() => writing = true)),
                  ),
                ],
              ),
            ),
    );
  }
}
