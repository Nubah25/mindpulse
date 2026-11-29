import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../core.dart';

/// A soft sky with slow background clouds.
class SkyScene extends FlameGame {
  SkyScene({this.count = 6});
  final int count;

  @override
  Color backgroundColor() => const Color(0xFFDDEDF0);

  @override
  Future<void> onLoad() async {
    final rnd = math.Random(7);
    for (var i = 0; i < count; i++) {
      add(DriftCloud(Vector2(rnd.nextDouble(), 0.1 + rnd.nextDouble() * 0.7), 8 + rnd.nextDouble() * 14, 0.6 + rnd.nextDouble() * 0.8));
    }
  }
}

class DriftCloud extends Component with HasGameReference<FlameGame> {
  DriftCloud(this.rel, this.speed, this.scale);
  final Vector2 rel; // relative position 0..1
  final double speed, scale;
  double x = -1;

  @override
  void update(double dt) {
    final w = game.size.x;
    if (w == 0) return;
    if (x < 0) x = rel.x * w;
    x += speed * dt;
    if (x > w + 120) x = -120;
  }

  @override
  void render(Canvas canvas) {
    final y = rel.y * game.size.y;
    final p = Paint()..color = Colors.white.withValues(alpha: 0.75);
    final s = 30 * scale;
    canvas.drawCircle(Offset(x, y), s, p);
    canvas.drawCircle(Offset(x + s, y + s * 0.2), s * 0.8, p);
    canvas.drawCircle(Offset(x - s, y + s * 0.25), s * 0.7, p);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - s * 1.6, y, s * 3.3, s * 0.9), Radius.circular(s * 0.45)), p);
  }
}

class ThoughtCloudGame extends StatefulWidget {
  const ThoughtCloudGame(this.ctx, {super.key});
  final GameContext ctx;

  @override
  State<ThoughtCloudGame> createState() => _ThoughtCloudGameState();
}

class _Thought {
  _Thought(this.text, this.negative);
  final String text;
  final bool negative;
}

class _ThoughtCloudGameState extends State<ThoughtCloudGame> {
  late final GameContext c = widget.ctx;
  late final List<_Thought> deck = () {
    final xs = [
      for (final t in c.strings('negative', const ['Nobody cares about me'])) _Thought(t, true),
      for (final t in c.strings('balanced', const ['Small steps still count'])) _Thought(t, false),
    ]..shuffle(math.Random());
    return xs;
  }();
  final scene = SkyScene();
  final sw = Stopwatch();
  int i = 0;
  String? leaving; // 'up' | 'down'
  int correctNeg = 0, correctBal = 0;
  final rtNeg = <int>[], rtBal = <int>[];

  @override
  void initState() {
    super.initState();
    sw.start();
  }

  bool get done => i >= deck.length;

  void choose(bool letGo) {
    if (leaving != null || done) return;
    final th = deck[i];
    final rt = sw.elapsedMilliseconds;
    (th.negative ? rtNeg : rtBal).add(rt);
    if (th.negative && letGo) correctNeg++;
    if (!th.negative && !letGo) correctBal++;
    setState(() => leaving = letGo ? 'up' : 'down');
    Future.delayed(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      setState(() {
        leaving = null;
        i++;
      });
      sw
        ..reset()
        ..start();
    });
  }

  Map<String, Object> metrics() {
    final neg = deck.where((t) => t.negative).length, bal = deck.length - neg;
    final mNeg = stats(rtNeg).mean, mBal = stats(rtBal).mean;
    return {
      'sorted': i,
      if (neg > 0) 'accuracyNegative': round(correctNeg / neg, 2),
      if (bal > 0) 'accuracyBalanced': round(correctBal / bal, 2),
      if (rtNeg.isNotEmpty) 'rtNegativeMs': mNeg.round(),
      if (rtBal.isNotEmpty) 'rtBalancedMs': mBal.round(),
      // > 1: slower to accept balanced thoughts than to let go of harsh ones.
      if (rtNeg.isNotEmpty && rtBal.isNotEmpty && mNeg > 0) 'negativeBiasRatio': round(mBal / mNeg, 2),
    };
  }

  @override
  Widget build(BuildContext context) {
    return GameFrame(
      title: c.t('Thought Cloud Sorter', 'চিন্তার মেঘ'),
      subtitle: done ? null : c.t('Let harsh thoughts float away. Keep the kind, balanced ones.', 'কঠোর চিন্তাগুলো ভাসিয়ে দিন। সদয়, ভারসাম্যপূর্ণগুলো রাখুন।'),
      onExit: () => c.onDone(GameResult(completed: done, metrics: metrics())),
      child: done
          ? GameFinished(
              message: c.t('Thoughts are just weather passing through. You get to choose which ones to keep.', 'চিন্তা আবহাওয়ার মতো আসে-যায়। কোনগুলো রাখবেন, তা আপনিই ঠিক করেন।'),
              closeLabel: c.t('Finish', 'শেষ করুন'),
              onClose: () => c.onDone(GameResult(completed: true, metrics: metrics())),
            )
          : Stack(
              children: [
                Positioned.fill(child: GameWidget(game: scene)),
                Center(
                  child: AnimatedSlide(
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeIn,
                    offset: leaving == 'up' ? const Offset(0, -2) : leaving == 'down' ? const Offset(0, 1.2) : Offset.zero,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 420),
                      opacity: leaving == null ? 1 : 0,
                      child: _CloudCard(text: deck[i].text, progress: '${i + 1} / ${deck.length}'),
                    ),
                  ),
                ),
                Positioned(
                  left: 20, right: 20, bottom: 24,
                  child: Row(
                    children: [
                      Expanded(child: CalmButton(icon: Icons.cloud_upload_rounded, label: c.t('Let it float away', 'ভাসিয়ে দিন'), secondary: true, onPressed: () => choose(true))),
                      const SizedBox(width: 12),
                      Expanded(child: CalmButton(icon: Icons.spa_rounded, label: c.t('Keep it', 'রেখে দিন'), onPressed: () => choose(false))),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _CloudCard extends StatelessWidget {
  const _CloudCard({required this.text, required this.progress});
  final String text, progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 28),
      padding: const EdgeInsets.fromLTRB(28, 26, 28, 22),
      constraints: const BoxConstraints(maxWidth: 420),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(48), boxShadow: [BoxShadow(color: Calm.sage.withValues(alpha: 0.15), blurRadius: 30, offset: const Offset(0, 10))]),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('“$text”', textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, height: 1.35, fontWeight: FontWeight.w600, color: Calm.ink)),
          const SizedBox(height: 10),
          Text(progress, style: TextStyle(color: Calm.ink.withValues(alpha: 0.5))),
        ],
      ),
    );
  }
}
