import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../core.dart';

/// Night sky over still water; released lanterns rise, sway and fade.
class NightScene extends FlameGame {
  final rnd = math.Random(11);
  late final List<(Offset, double)> stars;
  double t = 0;

  @override
  Color backgroundColor() => Calm.nightDeep;

  @override
  Future<void> onLoad() async {
    stars = List.generate(70, (_) => (Offset(rnd.nextDouble(), rnd.nextDouble() * 0.7), rnd.nextDouble() * math.pi * 2));
  }

  void release() => add(Lantern(x: 0.3 + rnd.nextDouble() * 0.4, sway: rnd.nextDouble() * math.pi));

  @override
  void update(double dt) {
    super.update(dt);
    t += dt;
  }

  @override
  void render(Canvas canvas) {
    final w = size.x, h = size.y;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Calm.nightDeep, Calm.night]).createShader(Rect.fromLTWH(0, 0, w, h)));
    for (final (p, phase) in stars) {
      final a = 0.35 + 0.35 * math.sin(t * 1.3 + phase);
      canvas.drawCircle(Offset(p.dx * w, p.dy * h), 1.4, Paint()..color = Colors.white.withValues(alpha: a));
    }
    final water = h * 0.82;
    canvas.drawRect(Rect.fromLTWH(0, water, w, h - water), Paint()..color = const Color(0xFF0E1A33));
    for (var i = 0; i < 5; i++) {
      final y = water + 8 + i * 10.0;
      canvas.drawLine(Offset(w * 0.2 + math.sin(t + i) * 12, y), Offset(w * 0.8 + math.sin(t + i) * 12, y), Paint()..color = Colors.white.withValues(alpha: 0.05)..strokeWidth = 1.5);
    }
    super.render(canvas);
  }
}

class Lantern extends Component with HasGameReference<NightScene> {
  Lantern({required this.x, required this.sway});
  final double x, sway;
  double age = 0;
  static const life = 9.0;

  @override
  void update(double dt) {
    age += dt;
    if (age > life) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final w = game.size.x, h = game.size.y;
    final p = age / life;
    final cx = x * w + math.sin(age * 0.9 + sway) * 18;
    final cy = h * 0.8 - p * h * 0.85;
    final scale = 1 - p * 0.6;
    final alpha = p < 0.8 ? 1.0 : (1 - p) / 0.2;
    final glow = Paint()..color = Calm.gold.withValues(alpha: 0.25 * alpha)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawCircle(Offset(cx, cy), 34 * scale, glow);
    final body = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy), width: 30 * scale, height: 40 * scale), Radius.circular(10 * scale));
    canvas.drawRRect(body, Paint()..color = const Color(0xFFF3B35E).withValues(alpha: alpha));
    canvas.drawCircle(Offset(cx, cy + 6 * scale), 6 * scale, Paint()..color = const Color(0xFFFFF1C9).withValues(alpha: alpha));
  }
}

class LanternDriftGame extends StatefulWidget {
  const LanternDriftGame(this.ctx, {super.key});
  final GameContext ctx;

  @override
  State<LanternDriftGame> createState() => _LanternDriftGameState();
}

class _LanternDriftGameState extends State<LanternDriftGame> {
  late final GameContext c = widget.ctx;
  final scene = NightScene();
  final input = TextEditingController();
  final worries = <String>[];
  final clock = GameClock();

  void release() {
    final w = input.text.trim();
    if (w.isEmpty) return;
    worries.add(w);
    input.clear();
    scene.release();
    setState(() {});
  }

  GameResult result() => GameResult(
        completed: worries.isNotEmpty,
        metrics: {'lanterns': worries.length, 'sessionSeconds': clock.elapsedSeconds},
        freeText: worries.isEmpty ? null : worries.join('\n'),
      );

  @override
  Widget build(BuildContext context) {
    final prompt = c.config['prompt'] is String ? c.config['prompt'] as String : c.t('Write or say one worry. Then let it float away.', 'একটি দুশ্চিন্তা লিখুন। তারপর ভাসিয়ে দিন।');
    return GameFrame(
      dark: true,
      title: c.t('Lantern Drift', 'ভাসমান লণ্ঠন'),
      subtitle: c.bn ? 'একটি দুশ্চিন্তা লিখুন। তারপর ভাসিয়ে দিন।' : prompt,
      onExit: () => c.onDone(result()),
      child: Column(
        children: [
          Expanded(child: GameWidget(game: scene)),
          Container(
            color: Calm.night,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            child: Column(
              children: [
                if (worries.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      c.t('${worries.length} lantern${worries.length == 1 ? '' : 's'} released. It can come back — and you can let it go again.', '${worries.length}টি লণ্ঠন ছাড়া হয়েছে। চিন্তাটি আবার আসতে পারে — আবারও ভাসিয়ে দিতে পারেন।'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                TextField(
                  controller: input,
                  maxLength: 200,
                  style: const TextStyle(color: Colors.white),
                  onSubmitted: (_) => release(),
                  decoration: InputDecoration(
                    hintText: c.t('One worry…', 'একটি দুশ্চিন্তা…'),
                    hintStyle: const TextStyle(color: Colors.white38),
                    counterStyle: const TextStyle(color: Colors.white38),
                    filled: true,
                    fillColor: Colors.white10,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
                Row(
                  children: [
                    Expanded(child: CalmButton(dark: true, icon: Icons.light_rounded, label: c.t('Let it float away', 'ভাসিয়ে দিন'), onPressed: release)),
                    if (worries.isNotEmpty) ...[
                      const SizedBox(width: 12),
                      Expanded(child: CalmButton(dark: true, secondary: true, label: c.t('I feel lighter', 'হালকা লাগছে'), onPressed: () => c.onDone(result()))),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
