import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../core.dart';

class _Orb {
  _Orb(this.id, this.tone, this.social);
  final String id, tone, social;
}

/// Glowing orbs drifting on slow orbits. Active orbs pulse with light.
class OrbScene extends FlameGame {
  OrbScene(this.count);
  final int count;
  final active = <int>{};
  double t = 0;

  @override
  Color backgroundColor() => const Color(0xFF1B2C33);

  @override
  void update(double dt) {
    super.update(dt);
    t += dt;
  }

  /// Orb centre, shared with the Flutter tap targets so they always line up.
  static Offset centre(int i, int n, Size s, double t) {
    final cols = n <= 4 ? 2 : 3;
    final rows = (n / cols).ceil();
    final col = i % cols, row = i ~/ cols;
    final bx = s.width * (col + 0.5) / cols, by = s.height * (row + 0.5) / rows;
    return Offset(bx + math.sin(t * 0.4 + i) * 10, by + math.cos(t * 0.5 + i * 1.7) * 10);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final s = Size(size.x, size.y);
    const colors = [Color(0xFF8EC5D6), Color(0xFFF6D58E), Color(0xFFE8A3B8), Color(0xFF9AD0C2), Color(0xFFB7A6E8), Color(0xFFF4B183)];
    for (var i = 0; i < count; i++) {
      final c = centre(i, count, s, t);
      final on = active.contains(i);
      final col = colors[i % colors.length];
      final pulse = on ? 1 + 0.08 * math.sin(t * 3 + i) : 1.0;
      if (on) canvas.drawCircle(c, 58 * pulse, Paint()..color = col.withValues(alpha: 0.3)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22));
      canvas.drawCircle(c, 36 * pulse, Paint()..color = on ? col : col.withValues(alpha: 0.35));
    }
  }
}

const _bn = {'rain': 'বৃষ্টি', 'birds': 'পাখি', 'cafe': 'ক্যাফে', 'waves': 'ঢেউ', 'market': 'বাজার', 'wind': 'বাতাস', 'stream': 'ঝরনা'};

class SoundscapeGame extends StatefulWidget {
  const SoundscapeGame(this.ctx, {super.key});
  final GameContext ctx;

  @override
  State<SoundscapeGame> createState() => _SoundscapeGameState();
}

class _SoundscapeGameState extends State<SoundscapeGame> {
  late final GameContext c = widget.ctx;
  late final List<_Orb> orbs = () {
    final v = c.config['orbs'];
    if (v is List) {
      return [for (final o in v) if (o is Map) _Orb('${o['id']}', '${o['tone'] ?? 'bright'}', '${o['social'] ?? 'solitary'}')].take(6).toList();
    }
    return [_Orb('rain', 'dark', 'solitary'), _Orb('birds', 'bright', 'solitary'), _Orb('cafe', 'bright', 'social')];
  }();
  late final scene = OrbScene(orbs.length);
  final audio = AmbientSound();
  final clock = GameClock();
  final chosen = <int>{}; // every orb turned on at least once

  @override
  void dispose() {
    audio.stopAll();
    super.dispose();
  }

  void toggle(int i) {
    setState(() {
      if (scene.active.remove(i)) {
        audio.stop(orbs[i].id);
      } else {
        scene.active.add(i);
        chosen.add(i);
        audio.play(orbs[i].id, volume: 0.5);
      }
    });
  }

  GameResult result() {
    int count(bool Function(_Orb) f) => chosen.where((i) => f(orbs[i])).length;
    return GameResult(completed: chosen.isNotEmpty, metrics: {
      'sessionSeconds': clock.elapsedSeconds,
      'bright': count((o) => o.tone == 'bright'),
      'dark': count((o) => o.tone == 'dark'),
      'social': count((o) => o.social == 'social'),
      'solitary': count((o) => o.social == 'solitary'),
      'mix': [for (final i in scene.active) orbs[i].id],
    });
  }

  String label(String id) => c.bn ? (_bn[id] ?? id) : id[0].toUpperCase() + id.substring(1);

  @override
  Widget build(BuildContext context) {
    return GameFrame(
      dark: true,
      title: c.t('Soundscape Weaver', 'শব্দের বুনন'),
      subtitle: c.t('Tap orbs to weave sounds together. Tap again to let one go.', 'শব্দ মেশাতে অর্বে ট্যাপ করুন। আবার ট্যাপ করলে সরে যাবে।'),
      onExit: () {
        audio.stopAll();
        c.onDone(result());
      },
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (_, box) {
                final s = Size(box.maxWidth, box.maxHeight);
                return Stack(
                  children: [
                    Positioned.fill(child: GameWidget(game: scene)),
                    for (var i = 0; i < orbs.length; i++)
                      Builder(builder: (_) {
                        final p = OrbScene.centre(i, orbs.length, s, 0);
                        return Positioned(
                          left: p.dx - 55, top: p.dy - 55, width: 110, height: 110,
                          child: Semantics(
                            button: true,
                            toggled: scene.active.contains(i),
                            label: label(orbs[i].id),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => toggle(i),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(soundIcons[orbs[i].id] ?? Icons.music_note_rounded, size: 30, color: Colors.white),
                                  Text(label(orbs[i].id), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: CalmButton(dark: true, label: c.t('Finish', 'শেষ করুন'), onPressed: () {
              audio.stopAll();
              c.onDone(result());
            }),
          ),
        ],
      ),
    );
  }
}
