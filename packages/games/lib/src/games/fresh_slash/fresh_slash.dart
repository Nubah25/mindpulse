import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../common/shell.dart';
import '../../core.dart';
import 'engine.dart';
import 'fruits.dart';

const _modes = ['release', 'zen', 'frenzy'];

/// Breathing cycles after a Release round (skippable), and how long each one is.
const breathCycles = 3;
const breathSeconds = 8.0;

/// Does this answer call for the "Still feeling a lot?" card? A 5 after the round that is higher than before (or
/// with no "before"), or a 5 for the second time today ([fivesToday] counts this session's 5s too). The API uses
/// the same rule to log a comfort support event.
bool needsSupportCard({int? before, int? after, required int fivesToday}) => (after == 5 && (before == null || before < 5)) || fivesToday >= 2;

/// Swipe to slice fruit tossed into the air: a juicy, physical way to let off steam. Release (the default when
/// someone feels angry): an optional "how tense do you feel?", a 90-second round, the same question again, then
/// three slow breaths. Zen Orchard: endless and slow, no timer, no score. Frenzy: 60 lively seconds.
/// No bombs, no lives, nothing lost for missed fruit, and no music.
class FreshSlashGame extends StatelessWidget {
  const FreshSlashGame(this.ctx, {super.key});
  final GameContext ctx;

  /// Tests fix the fruit (normally each round is new).
  @visibleForTesting
  static int? debugSeed;

  String get mode {
    final m = ctx.mode ?? ctx.host.progress?['mode'];
    return _modes.contains(m) ? m as String : 'release';
  }

  String _howTo(String mode) => switch (mode) {
        'zen' => ctx.t(
            'Swipe across the fruit to slice it. In the Zen Orchard fruit floats up slowly, there is no timer and no score: slice as much or as little as you like, for as long as you like. Missed fruit just falls away.',
            'ফল কাটতে আঙুল দিয়ে ফলের ওপর দিয়ে টানুন। জেন বাগানে ফল ধীরে ধীরে ওপরে ভাসে, কোনো টাইমার বা স্কোর নেই: যতটা ইচ্ছা, যতক্ষণ ইচ্ছা কাটুন। যে ফল কাটা হয়নি তা শুধু নিচে পড়ে যায়।'),
        'frenzy' => ctx.t(
            'Swipe across the fruit to slice it: 60 lively seconds with lots of fruit. Slice three or more in one swipe for a juicy combo. A golden fruit needs a few swipes and bursts into a fruit shower. Nothing is lost for missed fruit.',
            'ফল কাটতে আঙুল দিয়ে ফলের ওপর দিয়ে টানুন: অনেক ফল নিয়ে ৬০ সেকেন্ডের প্রাণবন্ত খেলা। এক টানে তিন বা তার বেশি ফল কাটলে রসালো কম্বো। সোনালি ফল কয়েকবার কাটতে হয়, তারপর তা ফলের বৃষ্টিতে ফেটে পড়ে। ফল ফসকালে কিছু হারাবেন না।'),
        _ => ctx.t(
            'First, if you like, say how frustrated or tense you feel (or skip). Then swipe across the fruit to slice it for 90 seconds: let it out. Three or more in one swipe is a juicy combo; a golden fruit needs a few swipes. Nothing is lost for missed fruit. Afterwards, three slow breaths (you can skip them).',
            'প্রথমে, চাইলে বলুন আপনি কতটা বিরক্ত বা চাপে আছেন (অথবা বাদ দিন)। তারপর ৯০ সেকেন্ড ধরে আঙুল টেনে ফল কাটুন: ভেতরের চাপ বের করে দিন। এক টানে তিন বা তার বেশি ফল কাটলে রসালো কম্বো; সোনালি ফল কয়েকবার কাটতে হয়। ফল ফসকালে কিছু হারাবেন না। শেষে তিনটি ধীর শ্বাস (চাইলে বাদ দিতে পারেন)।'),
      };

  @override
  Widget build(BuildContext context) {
    final m = mode;
    return GameShell(
      ctx: ctx,
      gameId: 'fresh_slash',
      title: ctx.t('Fresh Slash', 'ফ্রেশ স্ল্যাশ'),
      mode: m,
      background: FS.skyTop,
      howToPlay: _howTo(m),
      toggles: {'tapToSlice': ctx.t('Tap to slice (instead of swiping)', 'ট্যাপ করে কাটুন (টানার বদলে)')},
      builder: (_, shell) => _FreshSlash(ctx, shell, mode: m),
    );
  }
}

enum _Phase { before, play, after, support, breathe, done }

// ───────────── Pooled bits for the screen (halves, droplets, stains, confetti) ─────────────

/// A half of a sliced fruit, or a small whole fruit from a golden shower ([whole]).
class _Piece {
  int kind = 0;
  double r = 0, x = 0, y = 0, vx = 0, vy = 0, rot = 0, spin = 0;
  bool top = true, whole = false, alive = false;
}

class _Drop {
  Color color = Colors.white;
  double x = 0, y = 0, vx = 0, vy = 0, size = 0, life = 0;
  bool alive = false;
}

class _Stain {
  Color color = Colors.white;
  double x = 0, y = 0, r = 0, age = 0;
  bool alive = false;
}

class _Confetti {
  Color color = Colors.white;
  double x = 0, y = 0, vx = 0, vy = 0, rot = 0, spin = 0, life = 0;
  bool alive = false;
}

/// A fixed-size pool: new bits reuse dead ones, and when it's full new bits are simply not made (never a slow-down).
class _Pool<T> {
  _Pool(this.capacity, this.make);
  final int capacity;
  final T Function() make;
  final List<T> items = [];

  T? take(bool Function(T) isAlive) {
    for (final it in items) {
      if (!isAlive(it)) return it;
    }
    if (items.length >= capacity) return null;
    final it = make();
    items.add(it);
    return it;
  }
}

class _TrailPoint {
  _TrailPoint(this.p, this.t);
  final Offset p;
  final double t;
}

class _FreshSlash extends StatefulWidget {
  const _FreshSlash(this.ctx, this.shell, {required this.mode});
  final GameContext ctx;
  final ShellController shell;
  final String mode;

  @override
  State<_FreshSlash> createState() => _FreshSlashState();
}

class _FreshSlashState extends State<_FreshSlash> with SingleTickerProviderStateMixin {
  late final GameContext c = widget.ctx;
  ShellController get shell => widget.shell;
  late final SlashMode mode = slashModeNamed(widget.mode) ?? SlashMode.release;
  bool get release => mode == SlashMode.release;
  bool get zen => mode == SlashMode.zen;

  late final Orchard orchard = Orchard(mode, seed: FreshSlashGame.debugSeed ?? math.Random().nextInt(1 << 31));
  late _Phase phase = release ? _Phase.before : _Phase.play;
  late final Ticker _ticker = createTicker(_tick);
  final _rng = math.Random();

  /// Repaints the play field every frame (the widgets around it rebuild only when something they show changes).
  final _frame = ValueNotifier(0);
  final _hud = ValueNotifier(0);

  // Time.
  Duration _lastElapsed = Duration.zero;
  double t = 0; // game time, seconds (stands still while paused)
  double _phaseT = 0; // time in the breathing screen
  double _frameEma = 1 / 60;

  /// 1: full particles; 0.5 when frames drop, so the game stays smooth on slower phones.
  double quality = 1;

  // Screen.
  Size _size = Size.zero;

  /// Fruit images, drawn once per size (made again if the screen's pixel density changes).
  FruitSprites? _sprites;
  FruitSprites sprites(double dpr) {
    final s = _sprites;
    if (s != null && s.dpr == dpr) return s;
    s?.dispose();
    return _sprites = FruitSprites(dpr);
  }
  double get scale => _size.width <= 0 ? 1 : _size.width / Orchard.width;

  // Input.
  int? _pointer;
  Duration _evStamp = Duration.zero;
  double _inT = 0;
  bool _whooshed = false;
  final List<_TrailPoint> trail = [];

  // What's on screen.
  final halves = _Pool<_Piece>(64, _Piece.new);
  final drops = _Pool<_Drop>(160, _Drop.new);
  final stains = _Pool<_Stain>(24, _Stain.new);
  final confetti = _Pool<_Confetti>(90, _Confetti.new);
  String? comboText;
  double _comboUntil = 0;
  String? goldenText;

  // Release: how tense, before and after.
  int? before, after;
  bool _logged = false;
  int _fivesToday = 0;

  @override
  void initState() {
    super.initState();
    shell.setPartial(_partial, stats: _softStats);
    final f = shell.savedProgress?['fives'];
    if (f is Map && f['day'] == _today) _fivesToday = (f['n'] as num?)?.toInt() ?? 0;
    shell.paused.addListener(_onPause);
    _ticker.start();
    _onPause();
  }

  /// No frames at all while paused (the pause sheet, how to play, the app in the background): saves battery.
  void _onPause() => _ticker.muted = shell.paused.value;

  @override
  void dispose() {
    _sprites?.dispose();
    shell.paused.removeListener(_onPause);
    _ticker.dispose();
    _frame.dispose();
    _hud.dispose();
    super.dispose();
  }

  String get _today {
    final d = clock.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  bool get tapToSlice => shell.sound.settings.options['tapToSlice'] == true;

  // ───────────── The frame loop ─────────────

  void _tick(Duration elapsed) {
    var dt = (elapsed - _lastElapsed).inMicroseconds / 1e6;
    _lastElapsed = elapsed;
    if (shell.paused.value || dt <= 0) return;
    _frameEma = _frameEma * 0.95 + dt * 0.05;
    if (_frameEma > 1 / 45) {
      quality = 0.5;
    } else if (_frameEma < 1 / 56) {
      quality = 1;
    }
    dt = math.min(dt, 0.1);
    if (phase == _Phase.breathe) {
      _phaseT += dt;
      if (_phaseT >= breathCycles * breathSeconds) {
        _endBreathing();
      } else {
        _hud.value++;
      }
    }
    if (phase == _Phase.play) _play(dt);
    _bits(dt);
    _frame.value++;
  }

  void _play(double dt) {
    final secondsBefore = orchard.timeLeft?.ceil();
    final scoreBefore = orchard.score;
    t += dt;
    orchard.advance(t);
    if (comboText != null && t > _comboUntil) setState(() => comboText = null);
    if (orchard.timeLeft?.ceil() != secondsBefore || orchard.score != scoreBefore) _hud.value++;
    if (orchard.over) _roundOver();
  }

  /// Halves fall, juice drips, stains fade (2 s), confetti flutters down.
  void _bits(double dt) {
    final g = orchard.gravity * scale;
    final h = _size.height;
    for (final p in halves.items) {
      if (!p.alive) continue;
      p.vy += g * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.rot += p.spin * dt;
      if (p.y - p.r > h + 40) p.alive = false;
    }
    for (final d in drops.items) {
      if (!d.alive) continue;
      d.vy += g * dt;
      d.x += d.vx * dt;
      d.y += d.vy * dt;
      d.life -= dt;
      if (d.life <= 0 || d.y > h + 20) d.alive = false;
    }
    for (final s in stains.items) {
      if (!s.alive) continue;
      s.age += dt;
      if (s.age >= 2) s.alive = false;
    }
    for (final f in confetti.items) {
      if (!f.alive) continue;
      f.vy += g * 0.25 * dt;
      f.vx *= 0.99;
      f.x += f.vx * dt;
      f.y += f.vy * dt;
      f.rot += f.spin * dt;
      f.life -= dt;
      if (f.life <= 0 || f.y > h + 20) f.alive = false;
    }
    final now = math.max(_inT, t);
    trail.removeWhere((p) => now - p.t > 0.15);
  }

  // ───────────── Swipes ─────────────

  Offset _world(Offset p) => p / scale;

  /// The time of a pointer event on the game clock: events carry their own time stamps, so a fast swipe measures
  /// its real speed even when several events arrive within one frame.
  double _eventTime(PointerEvent e) {
    final d = (e.timeStamp - _evStamp).inMicroseconds / 1e6;
    _evStamp = e.timeStamp;
    _inT += d > 0 ? math.min(d, 0.1) : 1 / 120;
    _inT = _inT.clamp(t - 0.1, t + 0.1);
    return _inT;
  }

  void _down(PointerDownEvent e) {
    if (phase != _Phase.play || shell.paused.value || _pointer != null) return;
    _pointer = e.pointer;
    _evStamp = e.timeStamp;
    _inT = t;
    _whooshed = false;
    final w = _world(e.localPosition);
    orchard.swipeStart(w.dx, w.dy, t);
    trail
      ..clear()
      ..add(_TrailPoint(e.localPosition, t));
    if (tapToSlice) {
      final hit = orchard.tap(w.dx, w.dy, t);
      if (hit != null) _sliced([hit]);
      orchard.swipeStart(w.dx, w.dy, t); // the same finger can go on to swipe
    }
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer || phase != _Phase.play) return;
    final at = _eventTime(e);
    final w = _world(e.localPosition);
    final last = trail.isEmpty ? null : trail.last;
    final hits = orchard.swipeTo(w.dx, w.dy, at);
    trail.add(_TrailPoint(e.localPosition, at));
    if (trail.length > 24) trail.removeAt(0);
    if (!_whooshed && last != null && at > last.t) {
      final speed = (e.localPosition - last.p).distance / scale / (at - last.t);
      if (speed >= minSliceSpeed * 2.5) {
        _whooshed = true;
        shell.sound.play('fx_whoosh');
      }
    }
    if (hits.isNotEmpty) _sliced(hits);
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    if (phase != _Phase.play) return;
    final n = orchard.swipeEnd();
    if (n >= 3) {
      shell.sound.play('fx_combo');
      shell.haptics.bump();
      setState(() {
        comboText = c.t('Juicy combo ×$n!', 'রসালো কম্বো ×$n!');
        _comboUntil = t + 1.4;
      });
    }
  }

  void _sliced(List<SliceEvent> hits) {
    for (final h in hits) {
      final f = h.fruit;
      final at = Offset(h.x, h.y) * scale;
      if (h.goldenHit) {
        shell.sound.play('fx_sparkle');
        shell.haptics.tick();
        _splash(at, f.kind, f.r * scale, count: 6);
        if (goldenText == null) setState(() => goldenText = c.t('Golden fruit! Keep swiping', 'সোনালি ফল! টানতে থাকুন'));
        continue;
      }
      shell.sound.play('fx_slice${1 + _rng.nextInt(3)}');
      shell.haptics.tick();
      _halves(f, at, h.dirX, h.dirY);
      _splash(at, f.kind, f.r * scale, count: 14);
      _stain(at, f.kind, f.r * scale);
      if (h.burst) _shower(at);
    }
  }

  void _halves(Fruit f, Offset at, double dx, double dy) {
    final angle = math.atan2(dy, dx);
    final speed = 120 + _rng.nextDouble() * 60;
    for (final top in [true, false]) {
      final p = halves.take((p) => p.alive);
      if (p == null) return;
      final side = top ? -1 : 1;
      // Apart across the swipe, carrying a little of the fruit's own motion.
      p
        ..alive = true
        ..whole = false
        ..kind = f.kind
        ..r = f.r * scale
        ..top = top
        ..x = at.dx
        ..y = at.dy
        ..vx = f.vx * scale + (-dy) * side * speed + dx * 40
        ..vy = (-f.vy + f.g * (t - f.t0)) * scale * 0.4 + dx * side * speed - 60
        ..rot = angle
        ..spin = side * (1.5 + _rng.nextDouble() * 2);
    }
  }

  void _splash(Offset at, int kind, double r, {required int count}) {
    final n = (count * quality).round();
    final color = juiceOf(kind);
    for (var i = 0; i < n; i++) {
      final d = drops.take((d) => d.alive);
      if (d == null) return;
      final a = _rng.nextDouble() * math.pi * 2;
      final v = 80 + _rng.nextDouble() * 260;
      d
        ..alive = true
        ..color = color
        ..x = at.dx
        ..y = at.dy
        ..vx = math.cos(a) * v
        ..vy = math.sin(a) * v - 120
        ..size = r * (0.06 + _rng.nextDouble() * 0.08)
        ..life = 0.5 + _rng.nextDouble() * 0.5;
    }
  }

  void _stain(Offset at, int kind, double r) {
    final s = stains.take((s) => s.alive);
    if (s == null) return;
    s
      ..alive = true
      ..color = juiceOf(kind)
      ..x = at.dx
      ..y = at.dy
      ..r = r * 0.9
      ..age = 0;
  }

  /// A golden fruit bursts: a shower of small fruit and confetti.
  void _shower(Offset at) {
    shell.sound.play('fx_combo');
    shell.haptics.bump();
    setState(() => goldenText = null);
    // Reduce motion: the chime and the haptic, without a shower of things flying across the screen.
    final burst = MediaQuery.disableAnimationsOf(context) ? 0.0 : quality;
    for (var i = 0; i < (8 * burst).round(); i++) {
      final p = halves.take((p) => p.alive);
      if (p == null) break;
      final a = -math.pi / 2 + (_rng.nextDouble() - 0.5) * 2.2;
      final v = 300 + _rng.nextDouble() * 300;
      p
        ..alive = true
        ..whole = true
        ..kind = _rng.nextInt(fruitNames.length)
        ..r = 16 + _rng.nextDouble() * 8
        ..x = at.dx
        ..y = at.dy
        ..vx = math.cos(a) * v
        ..vy = math.sin(a) * v
        ..rot = 0
        ..spin = (_rng.nextDouble() - 0.5) * 6;
    }
    for (var i = 0; i < (60 * burst).round(); i++) {
      final f = confetti.take((f) => f.alive);
      if (f == null) break;
      final a = _rng.nextDouble() * math.pi * 2;
      final v = 100 + _rng.nextDouble() * 320;
      f
        ..alive = true
        ..color = FS.confetti[i % FS.confetti.length]
        ..x = at.dx
        ..y = at.dy
        ..vx = math.cos(a) * v
        ..vy = math.sin(a) * v - 200
        ..rot = _rng.nextDouble() * 6
        ..spin = (_rng.nextDouble() - 0.5) * 10
        ..life = 1.6 + _rng.nextDouble();
    }
  }

  // ───────────── The Release flow ─────────────

  void _answerBefore(int? v) {
    setState(() {
      before = v;
      phase = _Phase.play;
    });
    if (v == 5) _countFive();
  }

  void _roundOver() {
    shell.sound.play('fx_round');
    trail.clear();
    if (_pointer != null) {
      _pointer = null;
      orchard.swipeEnd();
    }
    if (release) {
      setState(() {
        comboText = null;
        goldenText = null;
        phase = _Phase.after;
      });
    } else {
      _finish();
    }
  }

  void _answerAfter(int? v) {
    after = v;
    if (v == 5) _countFive();
    setState(() => phase = needsSupportCard(before: before, after: after, fivesToday: _fivesToday) ? _Phase.support : _Phase.breathe);
    _phaseT = 0;
  }

  void _countFive() {
    _fivesToday++;
    shell.saveProgress({'mode': widget.mode, 'fives': {'day': _today, 'n': _fivesToday}});
  }

  /// The support card: log the round first (the server notes it as a comfort moment), then let the host go there.
  void _support(String where) {
    if (!_logged) {
      _logged = true;
      shell.logSession(_result(completed: true));
    }
    c.host.onSupport?.call(where);
  }

  void _notNow() => setState(() {
        phase = _Phase.breathe;
        _phaseT = 0;
      });

  void _endBreathing() {
    if (phase != _Phase.breathe) return;
    _finish();
  }

  void _finish() {
    if (phase == _Phase.done) return;
    setState(() => phase = _Phase.done);
    final r = _result(completed: true);
    if (_logged) {
      // Already logged from the support card: the end sheet still shows, without logging it twice.
      shell.finish(GameResult(completed: true, metrics: const {}, mode: widget.mode), stats: _softStats(), message: _message());
      return;
    }
    _logged = true;
    shell.finish(r, stats: _softStats(), message: _message());
  }

  String _message() => switch (mode) {
        SlashMode.release => c.t('Feeling lighter? You let some of that out.', 'একটু হালকা লাগছে? ভেতরের কিছুটা চাপ বের করে দিয়েছেন।'),
        SlashMode.frenzy => c.t('What a burst of energy!', 'কী দারুণ উদ্যম!'),
        SlashMode.zen => c.t('A calm visit to the orchard.', 'বাগানে একটু শান্ত সময়।'),
      };

  // ───────────── The session log ─────────────

  GameResult _result({required bool completed}) {
    final (mean, std) = orchard.swipeSpeedStats;
    return GameResult(completed: completed, mode: widget.mode, metrics: {
      'mode': widget.mode,
      'frustrationBefore': ?before,
      'frustrationAfter': ?after,
      if (before != null && after != null) 'frustrationDelta': after! - before!,
      'fruitsSliced': orchard.fruitsSliced,
      'fruitsMissed': orchard.fruitsMissed,
      'combos': orchard.combos,
      'maxCombo': orchard.maxCombo,
      'swipes': orchard.swipes,
      'meanSwipeSpeedPxS': (mean * scale).round(),
      'swipeSpeedStd': (std * scale).round(),
    });
  }

  /// Leaving part-way: Zen Orchard counts as a visit if anything was sliced; a round left early is unfinished.
  GameResult? _partial() {
    if (_logged) return null;
    if (phase == _Phase.before) return GameResult(completed: false, mode: widget.mode, metrics: {'mode': widget.mode, 'fruitsSliced': 0, 'fruitsMissed': 0, 'combos': 0, 'maxCombo': 0, 'swipes': 0, 'meanSwipeSpeedPxS': 0, 'swipeSpeedStd': 0});
    return _result(completed: zen ? orchard.fruitsSliced > 0 : phase.index > _Phase.play.index);
  }

  List<SoftStat> _softStats() => [
        (c.t('fruit sliced', 'ফল কাটা হয়েছে'), '${orchard.fruitsSliced}'),
        if (orchard.maxCombo >= 3) (c.t('best combo', 'সেরা কম্বো'), '×${orchard.maxCombo}'),
        if (!zen) (c.t('points', 'পয়েন্ট'), '${orchard.score}'),
      ];

  // ───────────── Screen ─────────────

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final size = box.biggest;
      if (size != _size && size.width > 0) {
        _size = size;
        orchard.height = size.height / scale;
      }
      return Stack(children: [
        const Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _SkyPainter()))),
        Positioned.fill(
          child: Listener(
            onPointerDown: _down,
            onPointerMove: _move,
            onPointerUp: _up,
            onPointerCancel: _up,
            behavior: HitTestBehavior.opaque,
            child: Semantics(
              label: _fieldLabel(),
              child: RepaintBoundary(child: CustomPaint(painter: _OrchardPainter(this, MediaQuery.devicePixelRatioOf(context)), size: size)),
            ),
          ),
        ),
        if (phase == _Phase.play && !zen) Positioned(top: 8, left: 16, right: 16, child: _hudRow()),
        if (phase == _Phase.play) Positioned(left: 16, right: 16, top: 64, child: _banner()),
        if (phase == _Phase.before) Center(child: _scale(before: true)),
        if (phase == _Phase.after) Center(child: _scale(before: false)),
        if (phase == _Phase.support) Center(child: _supportCard()),
        if (phase == _Phase.breathe) Positioned.fill(child: _breathing()),
      ]);
    });
  }

  String _fieldLabel() => zen
      ? c.t('Orchard. Swipe across the fruit to slice it.', 'বাগান। ফল কাটতে আঙুল দিয়ে ফলের ওপর দিয়ে টানুন।')
      : c.t('Orchard. Swipe across the fruit to slice it.${tapToSlice ? ' Tap to slice is on.' : ''}', 'বাগান। ফল কাটতে আঙুল দিয়ে ফলের ওপর দিয়ে টানুন।${tapToSlice ? ' ট্যাপ করে কাটা চালু আছে।' : ''}');

  Widget _hudRow() => ValueListenableBuilder(
        valueListenable: _hud,
        builder: (_, _, _) {
          final left = orchard.timeLeft?.ceil() ?? 0;
          final time = '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}';
          return Row(children: [
            _chip(Icons.timer_outlined, c.digits(time), c.t('$left seconds left', '$left সেকেন্ড বাকি')),
            const Spacer(),
            _chip(Icons.local_florist_outlined, c.n(orchard.score), c.t('${orchard.score} points', '${orchard.score} পয়েন্ট')),
          ]);
        },
      );

  Widget _chip(IconData icon, String text, String label) => Semantics(
        label: label,
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(20)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 20, color: FS.ink),
            const SizedBox(width: 6),
            Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: FS.ink, fontFeatures: [FontFeature.tabularFigures()])),
          ]),
        ),
      );

  Widget _banner() {
    final text = comboText ?? goldenText;
    return IgnorePointer(
      child: Semantics(
        liveRegion: true,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: text == null
              ? const SizedBox(key: ValueKey('none'), height: 1)
              : Center(
                  key: ValueKey(text),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(24)),
                    child: Text(text, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: FS.ink)),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _card(List<Widget> children) => Container(
        constraints: const BoxConstraints(maxWidth: 480),
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 20, offset: Offset(0, 6))],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );

  /// "How frustrated or tense do you feel?" — one tap, 1 to 5, or skip.
  Widget _scale({required bool before}) {
    final q = before
        ? c.t('How frustrated or tense do you feel?', 'আপনি কতটা বিরক্ত বা চাপে আছেন?')
        : c.t('And now — how frustrated or tense do you feel?', 'আর এখন — কতটা বিরক্ত বা চাপে আছেন?');
    return _card([
      Semantics(header: true, child: Text(q, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, height: 1.35, fontWeight: FontWeight.w700, color: FS.ink))),
      const SizedBox(height: 6),
      Text(c.t('1 is not at all, 5 is a lot. Optional.', '১ মানে একদম না, ৫ মানে অনেক। ঐচ্ছিক।'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: FS.soft)),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 1; i <= 5; i++)
          Padding(
            // 5 × (52 + 4) = 280: fits the card on a 360-wide phone.
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Semantics(
              button: true,
              label: i == 1 ? c.t('1, not at all', '১, একদম না') : i == 5 ? c.t('5, a lot', '৫, অনেক') : c.n(i),
              // The tap lives on this node too: excludeSemantics hides the InkWell's own tap from screen readers.
              onTap: () => before ? _answerBefore(i) : _answerAfter(i),
              excludeSemantics: true,
              child: Material(
                color: Color.lerp(const Color(0xFFFFF1E2), const Color(0xFFFFC7A8), (i - 1) / 4),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => before ? _answerBefore(i) : _answerAfter(i),
                  child: SizedBox.square(
                    dimension: 52,
                    child: Center(child: Text(c.n(i), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: FS.ink))),
                  ),
                ),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 14),
      CalmButton(secondary: true, label: c.t('Skip', 'বাদ দিন'), onPressed: () => before ? _answerBefore(null) : _answerAfter(null)),
    ]);
  }

  Widget _supportCard() {
    final title = c.t('Still feeling a lot? Would you like to talk to MindPulse or open your Safe Box?', 'এখনও খুব ভারী লাগছে? MindPulse-এর সাথে কথা বলবেন, নাকি আপনার সেফ বক্স খুলবেন?');
    final can = c.host.onSupport != null;
    return _card([
      Semantics(header: true, liveRegion: true, child: Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, height: 1.4, fontWeight: FontWeight.w700, color: FS.ink))),
      const SizedBox(height: 16),
      if (can) ...[
        CalmButton(label: c.t('Chat', 'চ্যাট'), icon: Icons.chat_bubble_outline_rounded, onPressed: () => _support('chat')),
        const SizedBox(height: 8),
        CalmButton(secondary: true, label: c.t('Safe Box', 'সেফ বক্স'), icon: Icons.inventory_2_outlined, onPressed: () => _support('safe_box')),
        const SizedBox(height: 8),
        CalmButton(secondary: true, label: c.t('Get support now', 'এখনই সহায়তা নিন'), icon: Icons.support_rounded, onPressed: () => _support('support')),
        const SizedBox(height: 8),
      ],
      TextButton(
        onPressed: _notNow,
        style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: FS.soft, textStyle: const TextStyle(fontSize: 16)),
        child: Text(c.t('Not now', 'এখন না')),
      ),
    ]);
  }

  /// Three slow breaths: a circle grows ("Breathe in…") and shrinks ("and out"). Skippable.
  Widget _breathing() => ValueListenableBuilder(
        valueListenable: _hud,
        builder: (_, _, _) {
          final cycleT = _phaseT % breathSeconds;
          final inhale = cycleT < breathSeconds / 2;
          final k = inhale ? cycleT / (breathSeconds / 2) : 1 - (cycleT - breathSeconds / 2) / (breathSeconds / 2);
          final ease = 0.5 - 0.5 * math.cos(math.pi * k);
          final n = math.min(breathCycles, (_phaseT / breathSeconds).floor() + 1);
          return Container(
            color: FS.skyTop.withValues(alpha: 0.9),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Semantics(
                liveRegion: true,
                child: Text(inhale ? c.t('Breathe in…', 'শ্বাস নিন…') : c.t('… and out', '… আর ছাড়ুন'),
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: FS.ink)),
              ),
              const SizedBox(height: 24),
              ExcludeSemantics(
                // Reduce motion: the circle stays one size and glows brighter and softer instead.
                child: MediaQuery.disableAnimationsOf(context)
                    ? Opacity(
                        opacity: 0.35 + 0.65 * ease,
                        child: Container(width: 160, height: 160, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [FS.sun, FS.peach]))),
                      )
                    : Container(
                        width: 90 + 110 * ease,
                        height: 90 + 110 * ease,
                        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [FS.sun, FS.peach])),
                      ),
              ),
              const SizedBox(height: 24),
              Text(c.t('Breath $n of $breathCycles', 'শ্বাস $n / $breathCycles'), style: const TextStyle(fontSize: 16, color: FS.soft)),
              const SizedBox(height: 20),
              SizedBox(width: 200, child: CalmButton(secondary: true, label: c.t('Skip', 'বাদ দিন'), onPressed: _finish)),
            ]),
          );
        },
      );
}

/// The sky, the sun and the hill: drawn once on their own layer (the orchard above changes every frame).
class _SkyPainter extends CustomPainter {
  const _SkyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [FS.skyTop, FS.skyBottom]).createShader(rect));
    // A soft sun and a low hill, so the orchard has somewhere to be.
    canvas.drawCircle(Offset(size.width * 0.82, size.height * 0.14), math.min(size.width, size.height) * 0.09, Paint()..color = FS.sun.withValues(alpha: 0.45));
    canvas.drawOval(Rect.fromCenter(center: Offset(size.width / 2, size.height * 1.08), width: size.width * 1.6, height: size.height * 0.3), Paint()..color = const Color(0x2290C89A));
  }

  @override
  bool shouldRepaint(_SkyPainter old) => false;
}

class _OrchardPainter extends CustomPainter {
  _OrchardPainter(this.s, this.dpr) : super(repaint: s._frame);
  final _FreshSlashState s;
  final double dpr;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = s.scale;
    final o = s.orchard;
    final sprites = s.sprites(dpr);
    final t = s.t;

    for (final st in s.stains.items) {
      if (!st.alive) continue;
      final a = (1 - st.age / 2).clamp(0.0, 1.0) * 0.35;
      canvas.drawCircle(Offset(st.x, st.y), st.r, Paint()..color = st.color.withValues(alpha: a));
    }

    for (final f in o.fruit) {
      if (f.sliced) continue;
      final r = f.r * scale;
      canvas.save();
      canvas.translate(f.x(t) * scale, f.y(t, o.height) * scale);
      if (f.golden) {
        canvas.drawCircle(Offset.zero, r * 1.35, Paint()..color = FS.gold.withValues(alpha: 0.25 + 0.1 * math.sin(t * 6)));
      }
      canvas.rotate((f.id.isEven ? 1 : -1) * (t - f.t0) * (0.6 + (f.id % 5) * 0.15));
      sprites.draw(canvas, f.kind, r, hp: f.hp);
      canvas.restore();
    }

    for (final p in s.halves.items) {
      if (!p.alive) continue;
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rot);
      if (p.whole) {
        sprites.draw(canvas, p.kind, p.r);
      } else {
        // Each half sits a little off the cut so the two read as separate pieces.
        canvas.translate(0, p.top ? -p.r * 0.06 : p.r * 0.06);
        sprites.draw(canvas, p.kind, p.r, half: p.top);
      }
      canvas.restore();
    }

    final drop = Paint();
    for (final d in s.drops.items) {
      if (!d.alive) continue;
      drop.color = d.color.withValues(alpha: (d.life * 2).clamp(0.0, 1.0));
      canvas.drawCircle(Offset(d.x, d.y), d.size, drop);
    }

    for (final f in s.confetti.items) {
      if (!f.alive) continue;
      canvas.save();
      canvas.translate(f.x, f.y);
      canvas.rotate(f.rot);
      canvas.drawRect(const Rect.fromLTWH(-4, -2.5, 8, 5), Paint()..color = f.color.withValues(alpha: f.life.clamp(0.0, 1.0)));
      canvas.restore();
    }

    _trail(canvas);
  }

  /// A glowing streak that fades within 150 ms (not a blade).
  void _trail(Canvas canvas) {
    final pts = s.trail;
    if (pts.length < 2) return;
    final now = math.max(s._inT, s.t);
    for (var i = 1; i < pts.length; i++) {
      final age = now - pts[i].t;
      final a = (1 - age / 0.15).clamp(0.0, 1.0);
      if (a <= 0) continue;
      final w = 4 + 10 * a * (i / pts.length);
      canvas.drawLine(pts[i - 1].p, pts[i].p, Paint()
        ..color = FS.trailGlow.withValues(alpha: 0.45 * a)
        ..strokeWidth = w * 1.8
        ..strokeCap = StrokeCap.round);
      canvas.drawLine(pts[i - 1].p, pts[i].p, Paint()
        ..color = FS.trail.withValues(alpha: 0.9 * a)
        ..strokeWidth = w * 0.6
        ..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(covariant _OrchardPainter old) => old.s != s || old.dpr != dpr;
}
