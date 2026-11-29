import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../core.dart';

enum BreathPhase { inhale, hold, exhale }

/// The breathing circle: grows on the in-breath, rests, shrinks on the out-breath.
class BreathScene extends FlameGame {
  BreathScene({required this.inhale, required this.hold, required this.exhale, required this.cycles, required this.onPhase, required this.onFinished});

  final double inhale, hold, exhale;
  final int cycles;
  final void Function(BreathPhase phase, int cycle, double at) onPhase;
  final VoidCallback onFinished;

  double t = 0;
  bool running = false;
  BreathPhase? _phase;
  int _cycle = 0;
  bool _done = false;

  double get period => inhale + hold + exhale;
  double get size01 {
    final p = t % period;
    if (p < inhale) return Curves.easeInOut.transform(p / inhale);
    if (p < inhale + hold) return 1;
    return 1 - Curves.easeInOut.transform((p - inhale - hold) / exhale);
  }

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async => add(_Circle(this));

  @override
  void update(double dt) {
    super.update(dt);
    if (!running || _done) return;
    t += dt;
    if (t >= period * cycles) {
      _done = true;
      running = false;
      onFinished();
      return;
    }
    final cycle = (t / period).floor();
    final p = t % period;
    final phase = p < inhale ? BreathPhase.inhale : p < inhale + hold ? BreathPhase.hold : BreathPhase.exhale;
    if (phase != _phase || cycle != _cycle) {
      _phase = phase;
      _cycle = cycle;
      onPhase(phase, cycle, t);
    }
  }
}

class _Circle extends Component {
  _Circle(this.scene);
  final BreathScene scene;

  @override
  void render(Canvas canvas) {
    final s = scene.size;
    final c = Offset(s.x / 2, s.y / 2);
    final maxR = math.min(s.x, s.y) * 0.42;
    final r = maxR * (0.35 + 0.65 * scene.size01);
    for (var i = 3; i >= 1; i--) {
      canvas.drawCircle(c, r + i * 14, Paint()..color = Calm.sage.withValues(alpha: 0.06 * i));
    }
    canvas.drawCircle(
      c, r,
      Paint()..shader = RadialGradient(colors: [Calm.sageLight, Calm.sage.withValues(alpha: 0.85)]).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }
}

class BreathSyncGame extends StatefulWidget {
  const BreathSyncGame(this.ctx, {super.key});
  final GameContext ctx;

  @override
  State<BreathSyncGame> createState() => _BreathSyncGameState();
}

class _BreathSyncGameState extends State<BreathSyncGame> {
  late final GameContext c = widget.ctx;
  late final double inhale = c.integer('inhale', 4).toDouble();
  late final double hold = c.integer('hold', 4).toDouble();
  late final double exhale = c.integer('exhale', 6).toDouble();
  late final int cycles = c.integer('cycles', 6);
  late final List<String> sounds = c.strings('sounds', ['rain', 'birds', 'stream']).where(AmbientSound.available.contains).toList();
  late final BreathScene scene = BreathScene(inhale: inhale, hold: hold, exhale: exhale, cycles: cycles, onPhase: _onPhase, onFinished: _finish);

  final audio = AmbientSound();
  final clock = GameClock();
  String? sound;
  BreathPhase? phase;
  int cycle = 0;
  bool started = false, finished = false, pressing = false;
  double? exhaleAt; // scene time the current out-breath started
  final List<double> releaseErrors = []; // |release − exhale start| / exhale length, per cycle

  @override
  void dispose() {
    audio.stopAll();
    super.dispose();
  }

  void _onPhase(BreathPhase p, int cyc, double at) {
    setState(() {
      phase = p;
      cycle = cyc;
    });
    if (p == BreathPhase.exhale) {
      exhaleAt = at;
      // Still holding a full beat into the out-breath counts as a late release.
      Future.delayed(Duration(milliseconds: (exhale * 1000).round()), () {
        if (exhaleAt == at && pressing) releaseErrors.add(1);
      });
    }
  }

  void _release() {
    if (!pressing) return;
    pressing = false;
    final start = exhaleAt;
    if (start == null) return;
    final err = (scene.t - start).abs() / exhale;
    releaseErrors.add(err.clamp(0, 1).toDouble());
    exhaleAt = null;
  }

  Map<String, Object> _metrics() {
    // Spread of release timing around the ideal (0 = let go exactly as the out-breath starts):
    // the root-mean-square of the normalised errors.
    final rms = releaseErrors.isEmpty ? 0.0 : math.sqrt(releaseErrors.fold<double>(0, (s, e) => s + e * e) / releaseErrors.length);
    return {
      'cyclesDone': math.min(cycles, (scene.t / scene.period).floor()),
      'dropOffSecond': clock.elapsedSeconds,
      if (releaseErrors.isNotEmpty) 'holdErrorStd': round(rms),
      if (sound != null) 'sound': sound!,
    };
  }

  void _finish() {
    audio.stopAll();
    setState(() => finished = true);
  }

  String get phaseText => switch (phase) {
        BreathPhase.inhale => c.t('Breathe in…', 'শ্বাস নিন…'),
        BreathPhase.hold => c.t('Hold gently…', 'আলতো করে ধরে রাখুন…'),
        BreathPhase.exhale => c.t('Breathe out slowly…', 'ধীরে শ্বাস ছাড়ুন…'),
        null => c.t('Get comfortable', 'আরাম করে বসুন'),
      };

  @override
  Widget build(BuildContext context) {
    return GameFrame(
      title: 'BreathSync',
      subtitle: started && !finished ? c.t('Round ${cycle + 1} of $cycles', 'রাউন্ড ${cycle + 1} / $cycles') : null,
      onExit: () {
        audio.stopAll();
        c.onDone(GameResult(completed: finished, metrics: _metrics()));
      },
      child: finished
          ? GameFinished(
              message: c.t('Nicely done. Notice how your body feels right now.', 'চমৎকার। এই মুহূর্তে আপনার শরীর কেমন লাগছে খেয়াল করুন।'),
              closeLabel: c.t('Finish', 'শেষ করুন'),
              onClose: () => c.onDone(GameResult(completed: true, metrics: _metrics())),
            )
          : Column(
              children: [
                Expanded(child: GameWidget(game: scene)),
                Text(phaseText, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Calm.sageDeep)),
                const SizedBox(height: 12),
                if (!started) ...[
                  Wrap(
                    spacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final s in sounds)
                        ChoiceChip(
                          avatar: Icon(_soundIcon(s), size: 18, color: Calm.sage),
                          label: Text(_soundLabel(s)),
                          selected: sound == s,
                          onSelected: (on) {
                            audio.stopAll();
                            setState(() => sound = on ? s : null);
                            if (on) audio.play(s);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: CalmButton(
                      label: c.t('Start', 'শুরু করুন'),
                      onPressed: () => setState(() {
                        started = true;
                        scene.running = true;
                      }),
                    ),
                  ),
                ] else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Listener(
                      onPointerDown: (_) => setState(() => pressing = true),
                      onPointerUp: (_) => setState(_release),
                      onPointerCancel: (_) => setState(_release),
                      child: Semantics(
                        button: true,
                        label: c.t('Hold while breathing in, let go to breathe out', 'শ্বাস নেওয়ার সময় চেপে রাখুন, ছাড়ার সময় ছেড়ে দিন'),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          height: 64,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: pressing ? Calm.sage : Calm.sageLight, borderRadius: BorderRadius.circular(32)),
                          child: Text(
                            pressing ? c.t('Holding… let go as you breathe out', 'ধরে আছেন… শ্বাস ছাড়ার সময় ছেড়ে দিন') : c.t('Press and hold as you breathe in', 'শ্বাস নেওয়ার সময় চেপে ধরুন'),
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: pressing ? Colors.white : Calm.sageDeep),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  String _soundLabel(String s) => switch (s) {
        'rain' => c.t('Rain', 'বৃষ্টি'),
        'birds' => c.t('Birds', 'পাখি'),
        'stream' => c.t('Stream', 'ঝরনা'),
        'waves' => c.t('Waves', 'ঢেউ'),
        'wind' => c.t('Wind', 'বাতাস'),
        _ => s,
      };

  IconData _soundIcon(String s) => soundIcons[s] ?? Icons.music_note_rounded;
}
