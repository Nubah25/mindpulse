import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import 'wp_logic.dart';

/// Where the last Thank You message is remembered, so next week's is different.
const thankYouPrefsKey = 'wp.lastThankYou';

/// What the person did after the Thank You card.
enum ThankYouExit { progress, support }

const _ink = Color(0xFF1D2329);
const _lavender = Color(0xFFEEE8F8);
const _peach = Color(0xFFFFEBDD);
const _petals = [Color(0xFFF4B6C2), Color(0xFFF7D08A), Color(0xFFB9A7E0), Color(0xFF9CC5B5)];

/// Shows the Thank You card once, after a Weekly Progress is saved. Every way out (See my progress, Close,
/// tapping outside, Back) returns [ThankYouExit.progress]; only tapping "Get support" returns
/// [ThankYouExit.support]. Nothing about support ever opens on its own.
Future<ThankYouExit> showWeeklyProgressThankYou(BuildContext context, WidgetRef ref, {required ThankYouPick pick, bool offline = false}) async {
  final t = ref.read(tProvider);
  final reduceMotion = MediaQuery.of(context).disableAnimations;
  final result = await showGeneralDialog<ThankYouExit>(
    context: context,
    barrierDismissible: true,
    barrierLabel: t('weeklyProgress.thankYou.close'),
    barrierColor: Colors.black45,
    transitionDuration: Duration(milliseconds: reduceMotion ? 200 : 350),
    pageBuilder: (_, __, ___) => WeeklyProgressThankYouDialog(pick: pick, offline: offline),
    transitionBuilder: (_, animation, __, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      final faded = FadeTransition(opacity: curved, child: child);
      // Reduced motion: a fade only.
      return reduceMotion ? faded : ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(curved), child: faded);
    },
  );
  return result ?? ThankYouExit.progress;
}

/// The Thank You card: a soft lavender-to-peach card with a small flower, a warm message chosen for the week,
/// and two ways on. A short petal burst plays once (not with reduced motion). No red, no scores, no labels.
class WeeklyProgressThankYouDialog extends ConsumerStatefulWidget {
  const WeeklyProgressThankYouDialog({super.key, required this.pick, this.offline = false});
  final ThankYouPick pick;
  final bool offline;

  @override
  ConsumerState<WeeklyProgressThankYouDialog> createState() => _ThankYouState();
}

class _ThankYouState extends ConsumerState<WeeklyProgressThankYouDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.of(context).disableAnimations;
    if (!_reduceMotion && !_burst.isAnimating && _burst.value == 0) _burst.forward();
  }

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final p = widget.pick;
    final base = 'weeklyProgress.thankYou.messages.${p.set}.${p.index}';
    final title = t('$base.title');
    final text = Theme.of(context).textTheme;
    final quiet = TextButton.styleFrom(foregroundColor: MpColors.sage, minimumSize: const Size(48, 48));

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: title,
            child: Material(
              color: Colors.transparent,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_lavender, _peach]),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 8))],
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  child: DefaultTextStyle.merge(
                    style: const TextStyle(color: _ink),
                    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      // The flower, with the petal burst behind it.
                      SizedBox(
                        height: 96,
                        child: Stack(alignment: Alignment.center, children: [
                          if (!_reduceMotion) Positioned.fill(child: ExcludeSemantics(child: CustomPaint(painter: _PetalBurst(_burst)))),
                          const ExcludeSemantics(child: _Flower()),
                        ]),
                      ),
                      const SizedBox(height: 12),
                      Text(title, textAlign: TextAlign.center, style: text.titleLarge?.copyWith(color: _ink, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Text(t('$base.body'), textAlign: TextAlign.center, style: text.bodyLarge?.copyWith(color: _ink)),
                      if (p.improving) ...[
                        const SizedBox(height: 12),
                        Text(t('weeklyProgress.thankYou.improving'), textAlign: TextAlign.center, style: text.bodyLarge?.copyWith(color: _ink, fontWeight: FontWeight.w600)),
                      ],
                      if (widget.offline) ...[
                        const SizedBox(height: 12),
                        Text(t('weeklyProgress.thankYou.offline'), textAlign: TextAlign.center, style: text.bodyMedium?.copyWith(color: _ink)),
                      ],
                      if (p.supportLine) ...[
                        const SizedBox(height: 16),
                        Text(t('weeklyProgress.thankYou.supportLine'), textAlign: TextAlign.center, style: text.bodyMedium?.copyWith(color: _ink)),
                        Center(
                          child: TextButton(
                            style: quiet,
                            onPressed: () => Navigator.of(context).pop(ThankYouExit.support),
                            child: Text(t('weeklyProgress.thankYou.getSupport'), style: const TextStyle(decoration: TextDecoration.underline)),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: MpColors.sage, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(48)),
                        onPressed: () => Navigator.of(context).pop(ThankYouExit.progress),
                        child: Text(t('weeklyProgress.thankYou.seeProgress')),
                      ),
                      const SizedBox(height: 4),
                      TextButton(
                        style: quiet,
                        onPressed: () => Navigator.of(context).pop(ThankYouExit.progress),
                        child: Text(t('weeklyProgress.thankYou.close')),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small blooming flower on a soft sun.
class _Flower extends StatelessWidget {
  const _Flower();

  @override
  Widget build(BuildContext context) => Container(
        width: 80,
        height: 80,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [Color(0xFFFFF3D6), Color(0x00FFF3D6)]),
        ),
        child: const CustomPaint(painter: _FlowerPainter()),
      );
}

class _FlowerPainter extends CustomPainter {
  const _FlowerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final petal = Paint()..color = const Color(0xFFF4B6C2);
    for (var i = 0; i < 6; i++) {
      final a = i * pi / 3;
      canvas.drawOval(Rect.fromCenter(center: c + Offset(cos(a), sin(a)) * 13, width: 18, height: 18), petal);
    }
    canvas.drawCircle(c, 9, Paint()..color = const Color(0xFFF7C35F));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Petals drifting out from the flower and fading, once (~1.5 s).
class _PetalBurst extends CustomPainter {
  _PetalBurst(this.progress) : super(repaint: progress);
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final v = Curves.easeOut.transform(progress.value);
    if (v <= 0 || v >= 1) return;
    final c = size.center(Offset.zero);
    for (var i = 0; i < 14; i++) {
      final a = i * 2 * pi / 14 + 0.3;
      final d = 20 + v * (60 + (i % 3) * 18);
      final paint = Paint()..color = _petals[i % _petals.length].withValues(alpha: (1 - v) * 0.9);
      canvas.drawCircle(c + Offset(cos(a), sin(a)) * d, 3.5 - v * 1.5, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PetalBurst oldDelegate) => false;
}
