import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/i18n.dart';
import '../../../core/theme.dart';
import 'helpline_sheet.dart';

/// The Companion's safety shortcuts, "Talk to a Helpline" · "Open My Safe Box": a fixed row under the header,
/// part of the layout (never floating over the conversation). Always visible, so it's kept `const` and outside
/// the streaming rebuilds. The crisis flow inside the chat is unchanged: this is a shortcut, not a replacement.
class SupportBar extends ConsumerStatefulWidget {
  const SupportBar({super.key});

  @override
  ConsumerState<SupportBar> createState() => _SupportBarState();
}

class _SupportBarState extends ConsumerState<SupportBar> with SingleTickerProviderStateMixin {
  // A gentle fade/slide-in when the screen opens (~200 ms); nothing keeps moving after that.
  late final AnimationController _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _enter.value = 1;
    } else if (_enter.value == 0 && !_enter.isAnimating) {
      _enter.forward();
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fade = CurvedAnimation(parent: _enter, curve: Curves.easeOut);
    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, -0.15), end: Offset.zero).animate(fade),
        child: DecoratedBox(
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.6)))),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(children: [
              Expanded(
                child: _SupportPill(
                  key: const Key('support-helpline'),
                  icon: Icons.call_outlined,
                  label: t('chat.supportBar.helpline'),
                  shortLabel: t('chat.supportBar.helplineShort'),
                  tint: dark ? MpColors.helplineTintDark : MpColors.helplineTint,
                  ink: dark ? MpColors.helplineInkDark : MpColors.helplineInk,
                  onTap: () => showHelplineSheet(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SupportPill(
                  key: const Key('support-safebox'),
                  icon: Icons.lock_outline,
                  label: t('chat.supportBar.safebox'),
                  shortLabel: t('chat.supportBar.safeboxShort'),
                  tint: dark ? MpColors.safeboxTintDark : MpColors.safeboxTint,
                  ink: dark ? MpColors.safeboxInkDark : MpColors.safeboxInk,
                  onTap: () => context.go('/safebox'),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A soft tinted pill: 48 dp tall, ripple, a light haptic tap and a gentle press (scale 0.97). The short label is
/// used when the full one doesn't fit (narrow phones, large text); screen readers always hear the full label.
class _SupportPill extends StatefulWidget {
  const _SupportPill({super.key, required this.icon, required this.label, required this.shortLabel, required this.tint, required this.ink, required this.onTap});
  final IconData icon;
  final String label, shortLabel;
  final Color tint, ink;
  final VoidCallback onTap;

  @override
  State<_SupportPill> createState() => _SupportPillState();
}

class _SupportPillState extends State<_SupportPill> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(color: widget.ink, fontWeight: FontWeight.w600, fontSize: 15);
    return Semantics(
      container: true,
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: const Duration(milliseconds: 100),
        child: Material(
          color: widget.tint,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            splashColor: widget.ink.withValues(alpha: 0.12),
            onHighlightChanged: (v) => setState(() => _pressed = v),
            onTap: () {
              HapticFeedback.lightImpact();
              widget.onTap();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: LayoutBuilder(builder: (context, box) {
                  // Full label if it fits next to the icon at the current text size; otherwise the short one.
                  final scaler = MediaQuery.textScalerOf(context);
                  final painter = TextPainter(text: TextSpan(text: widget.label, style: style), textDirection: TextDirection.ltr, textScaler: scaler, maxLines: 1)
                    ..layout();
                  final fits = painter.width + 20 + 8 <= box.maxWidth;
                  return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(widget.icon, size: 20, color: widget.ink),
                    const SizedBox(width: 8),
                    Flexible(child: Text(fits ? widget.label : widget.shortLabel, style: style, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis)),
                  ]);
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
