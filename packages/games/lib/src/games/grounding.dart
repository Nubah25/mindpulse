import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../core.dart';

/// A calm riverside: hills, slow water, a few drifting leaves. Taps leave a soft ripple.
class RiversideScene extends FlameGame {
  double t = 0;
  final ripples = <(Offset, double)>[];

  void ripple(Offset at) => ripples.add((at, 0));

  @override
  Color backgroundColor() => const Color(0xFFE7F1EC);

  @override
  void update(double dt) {
    super.update(dt);
    t += dt;
    for (var i = ripples.length - 1; i >= 0; i--) {
      final (p, a) = ripples[i];
      if (a > 1.6) {
        ripples.removeAt(i);
      } else {
        ripples[i] = (p, a + dt);
      }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final w = size.x, h = size.y;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.5), Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFCFE6EF), Color(0xFFEFF6F2)]).createShader(Rect.fromLTWH(0, 0, w, h * 0.5)));
    final hills = Path()..moveTo(0, h * 0.5);
    for (var x = 0.0; x <= w; x += 8) {
      hills.lineTo(x, h * 0.42 + math.sin(x / w * math.pi * 2.2) * 18);
    }
    hills..lineTo(w, h * 0.62)..lineTo(0, h * 0.62)..close();
    canvas.drawPath(hills, Paint()..color = const Color(0xFF9CC5A1));
    final river = Rect.fromLTWH(0, h * 0.6, w, h * 0.4);
    canvas.drawRect(river, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF7FB3C7), Color(0xFF4F8FA8)]).createShader(river));
    for (var i = 0; i < 9; i++) {
      final y = h * 0.64 + i * h * 0.04;
      final off = (t * (14 + i * 3) + i * 40) % (w + 80) - 80;
      canvas.drawLine(Offset(off, y), Offset(off + 60, y), Paint()..color = Colors.white.withValues(alpha: 0.25)..strokeWidth = 2..strokeCap = StrokeCap.round);
    }
    for (var i = 0; i < 4; i++) {
      final x = (t * 22 + i * w / 4) % (w + 40) - 20;
      final y = h * 0.7 + i * 18 + math.sin(t + i) * 4;
      canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: 14, height: 7), Paint()..color = const Color(0xFFE0A35A));
    }
    for (final (p, a) in ripples) {
      canvas.drawCircle(p, 10 + a * 50, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = Colors.white.withValues(alpha: (1 - a / 1.6) * 0.8));
    }
  }
}

class GroundingGame extends StatefulWidget {
  const GroundingGame(this.ctx, {super.key});
  final GameContext ctx;

  @override
  State<GroundingGame> createState() => _GroundingGameState();
}

class _GroundingGameState extends State<GroundingGame> {
  late final GameContext c = widget.ctx;
  late final List<int> steps = () {
    final v = c.config['steps'];
    return v is List ? v.whereType<num>().map((e) => e.round()).toList() : [5, 4, 3, 2, 1];
  }();
  final scene = RiversideScene();
  final taps = <int>[];
  final sw = Stopwatch();
  int step = 0, count = 0;

  bool get done => step >= steps.length;

  List<String> get senses => [
        c.t('things you can see', 'জিনিস যা আপনি দেখতে পাচ্ছেন'),
        c.t('things you can touch', 'জিনিস যা আপনি ছুঁতে পারেন'),
        c.t('things you can hear', 'শব্দ যা আপনি শুনতে পাচ্ছেন'),
        c.t('things you can smell', 'গন্ধ যা আপনি পাচ্ছেন'),
        c.t('thing you can taste', 'স্বাদ যা আপনি পাচ্ছেন'),
      ];

  void tap(Offset at) {
    if (done) return;
    scene.ripple(at);
    if (sw.isRunning) taps.add(sw.elapsedMilliseconds);
    sw
      ..reset()
      ..start();
    setState(() {
      count++;
      if (count >= steps[step]) {
        step++;
        count = 0;
        sw.stop(); // the pause between senses is not part of the rhythm
      }
    });
  }

  GameResult result() {
    final s = stats(taps);
    return GameResult(completed: done, metrics: {
      'stepsDone': step,
      if (taps.length >= 2) 'interTapMeanMs': s.mean.round(),
      if (taps.length >= 2) 'interTapStdMs': s.std.round(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return GameFrame(
      title: c.t('Grounding 5-4-3-2-1', 'গ্রাউন্ডিং ৫-৪-৩-২-১'),
      subtitle: c.t('Tap the river once for each thing you notice.', 'যা খেয়াল করছেন তার প্রতিটির জন্য নদীতে একবার ট্যাপ করুন।'),
      onExit: () => c.onDone(result()),
      child: done
          ? GameFinished(
              message: c.t('You are here, in this moment. Well done.', 'আপনি এখানে, এই মুহূর্তে আছেন। চমৎকার।'),
              closeLabel: c.t('Finish', 'শেষ করুন'),
              onClose: () => c.onDone(result()),
            )
          : Stack(
              children: [
                Positioned.fill(
                  child: Semantics(
                    button: true,
                    label: c.t('Tap when you notice one', 'একটি খেয়াল করলে ট্যাপ করুন'),
                    child: GestureDetector(onTapDown: (d) => tap(d.localPosition), child: GameWidget(game: scene)),
                  ),
                ),
                Positioned(
                  top: 20, left: 20, right: 20,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(24)),
                      child: Column(
                        children: [
                          Text('${steps[step]} ${senses[math.min(step, senses.length - 1)]}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Calm.sageDeep)),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (var i = 0; i < steps[step]; i++)
                                Container(margin: const EdgeInsets.all(4), width: 16, height: 16, decoration: BoxDecoration(shape: BoxShape.circle, color: i < count ? Calm.sage : Calm.sageLight)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
