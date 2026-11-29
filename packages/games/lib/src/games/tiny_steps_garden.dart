import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../core.dart';

/// A small garden bed; each finished step grows one flower.
class GardenScene extends FlameGame {
  GardenScene(this.slots);
  final int slots;
  final List<double> growth = []; // 0..1 per planted flower
  double t = 0;

  void plant() => growth.add(0);

  @override
  Color backgroundColor() => const Color(0xFFEAF4EF);

  @override
  void update(double dt) {
    super.update(dt);
    t += dt;
    for (var i = 0; i < growth.length; i++) {
      growth[i] = math.min(1, growth[i] + dt * 0.8);
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final w = size.x, h = size.y;
    final ground = h * 0.78;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.06, ground, w * 0.88, h * 0.16), const Radius.circular(24)), Paint()..color = const Color(0xFFB98E62));
    final colors = [const Color(0xFFF2A5A0), Calm.gold, const Color(0xFFB7A6E8), const Color(0xFFF7C1D9), const Color(0xFF9AD0C2), const Color(0xFFF4B183)];
    final n = math.max(slots, growth.length);
    for (var i = 0; i < n; i++) {
      final x = w * (0.15 + 0.7 * (n == 1 ? 0.5 : i / (n - 1)));
      if (i >= growth.length) {
        canvas.drawCircle(Offset(x, ground + 8), 6, Paint()..color = const Color(0xFF7A5A3A)); // seed
        continue;
      }
      final g = Curves.easeOutBack.transform(growth[i]);
      final top = ground - h * 0.42 * g;
      final sway = math.sin(t * 1.5 + i) * 4 * g;
      canvas.drawLine(Offset(x, ground), Offset(x + sway, top), Paint()..color = const Color(0xFF4E8C5A)..strokeWidth = 5..strokeCap = StrokeCap.round);
      canvas.drawOval(Rect.fromCenter(center: Offset(x - 12 + sway / 2, ground - h * 0.18 * g), width: 22 * g, height: 10 * g), Paint()..color = const Color(0xFF6FAE73));
      final petal = Paint()..color = colors[i % colors.length];
      for (var k = 0; k < 6; k++) {
        final a = k * math.pi / 3 + t * 0.2;
        canvas.drawCircle(Offset(x + sway + math.cos(a) * 14 * g, top + math.sin(a) * 14 * g), 10 * g, petal);
      }
      canvas.drawCircle(Offset(x + sway, top), 8 * g, Paint()..color = const Color(0xFFF9E27D));
    }
  }
}

class TinyStepsGardenGame extends StatefulWidget {
  const TinyStepsGardenGame(this.ctx, {super.key});
  final GameContext ctx;

  @override
  State<TinyStepsGardenGame> createState() => _TinyStepsGardenGameState();
}

class _TinyStepsGardenGameState extends State<TinyStepsGardenGame> {
  late final GameContext c = widget.ctx;
  late final List<String> quests = c.strings('quests', const ['Drink a glass of water', 'Stretch for one minute', 'Step outside for 5 minutes']);
  late final int perDay = math.min(c.integer('perDay', 3), quests.length);
  late final scene = GardenScene(perDay);
  final chosen = <String>[];
  final done = <String>{};
  final clock = GameClock();
  int? completedAtMs;
  bool planning = true;

  GameResult result() => GameResult(
        completed: done.length >= perDay,
        metrics: {
          'questsDone': done.length,
          'questsChosen': chosen.length,
          if (completedAtMs != null) 'minutesToComplete': (completedAtMs! / 60000).ceil(),
        },
      );

  void toggleDone(String q) {
    if (done.contains(q)) return;
    setState(() => done.add(q));
    scene.plant();
    if (done.length >= perDay) completedAtMs = clock.elapsedMs;
  }

  @override
  Widget build(BuildContext context) {
    return GameFrame(
      title: c.t('Tiny Steps Garden', 'ছোট পদক্ষেপের বাগান'),
      subtitle: planning
          ? c.t('Pick $perDay small steps for today.', 'আজকের জন্য $perDayটি ছোট পদক্ষেপ বেছে নিন।')
          : c.t('Tick a step when you have done it — a flower will grow.', 'কোনো পদক্ষেপ শেষ হলে টিক দিন — একটি ফুল ফুটবে।'),
      onExit: () => c.onDone(result()),
      child: Column(
        children: [
          SizedBox(height: 220, child: GameWidget(game: scene)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                for (final q in planning ? quests : chosen)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: (planning ? chosen.contains(q) : done.contains(q)) ? Calm.sage : Calm.sand2, width: 2)),
                      child: CheckboxListTile(
                        value: planning ? chosen.contains(q) : done.contains(q),
                        activeColor: Calm.sage,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        title: Text(q, style: TextStyle(fontSize: 17, decoration: !planning && done.contains(q) ? TextDecoration.lineThrough : null)),
                        onChanged: planning
                            ? (on) => setState(() {
                                  if (on == true && chosen.length < perDay) {
                                    chosen.add(q);
                                  } else if (on != true) {
                                    chosen.remove(q);
                                  }
                                })
                            : done.contains(q)
                                ? null
                                : (_) => toggleDone(q),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                if (planning)
                  CalmButton(label: c.t('Plant my steps', 'পদক্ষেপগুলো রোপণ করুন'), onPressed: chosen.length == perDay ? () => setState(() => planning = false) : null)
                else if (done.length >= perDay)
                  CalmButton(icon: Icons.local_florist_rounded, label: c.t('My garden is blooming', 'আমার বাগানে ফুল ফুটেছে'), onPressed: () => c.onDone(result()))
                else
                  CalmButton(secondary: true, label: c.t("I'll come back later", 'পরে আবার আসব'), onPressed: () => c.onDone(result())),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
