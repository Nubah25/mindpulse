import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'i18n.dart';
import 'theme.dart';

/// Anything that makes sound (Music, voice notes, Safe Box recordings, the voice recorder) registers a pause here,
/// so it goes quiet before the support screen opens. Nothing resumes on return: the person chooses that.
class SupportAudio {
  SupportAudio._();
  static final _hooks = <Object, Future<void> Function()>{};

  /// Returns the call that removes the hook again (for dispose).
  static void Function() register(Future<void> Function() pause) {
    final key = Object();
    _hooks[key] = pause;
    return () => _hooks.remove(key);
  }

  static Future<void> pauseAll() async {
    for (final pause in List.of(_hooks.values)) {
      try {
        await pause().timeout(const Duration(milliseconds: 600));
      } catch (_) {
        // A player that fails to pause must never stand between the person and support.
      }
    }
  }
}

/// The one "Get Support" entry: a calm pill at the right end of every top bar. It opens the same support screen the
/// floating button did. The screen underneath stays in the navigation stack, so typed text and recordings are still
/// there on return.
class GetSupportButton extends ConsumerStatefulWidget {
  const GetSupportButton({super.key});

  /// Below this width, or with large system text, only the heart shows (the label stays for TalkBack and the tooltip).
  static const narrowWidth = 360.0;
  static const largeTextScale = 1.3;

  @override
  ConsumerState<GetSupportButton> createState() => _GetSupportButtonState();
}

class _GetSupportButtonState extends ConsumerState<GetSupportButton> {
  bool _opening = false;

  Future<void> _open() async {
    if (_opening) return; // a fast double tap opens support once
    _opening = true;
    final router = GoRouter.of(context);
    try {
      await SupportAudio.pauseAll();
      await router.push('/support');
    } finally {
      if (mounted) _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final mq = MediaQuery.of(context);
    final iconOnly = mq.size.width < GetSupportButton.narrowWidth || mq.textScaler.scale(14) / 14 >= GetSupportButton.largeTextScale;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tint = dark ? MpColors.helplineTintDark : MpColors.helplineTint;
    final ink = dark ? MpColors.helplineInkDark : MpColors.helplineInk;
    final label = t('nav.supportShort');
    final pill = Container(
      height: 36,
      padding: EdgeInsets.symmetric(horizontal: iconOnly ? 8 : 12),
      decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(18), border: Border.all(color: ink.withValues(alpha: 0.35))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.favorite_border, size: 20, color: ink),
        if (!iconOnly) ...[
          const SizedBox(width: 6),
          // The label keeps one size: it never wraps or pushes the button off the bar.
          MediaQuery.withNoTextScaling(
            child: Text(label, maxLines: 1, style: TextStyle(color: ink, fontWeight: FontWeight.w600, fontSize: 14)),
          ),
        ],
      ]),
    );
    return Semantics(
      key: const ValueKey('get-support'),
      container: true,
      button: true,
      label: t('nav.supportHint'),
      excludeSemantics: true,
      onTap: _open,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: InkWell(
          onTap: _open,
          customBorder: const StadiumBorder(),
          // 48 dp tall touch area around the 36 dp pill.
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(widthFactor: 1, child: pill),
          ),
        ),
      ),
    );
  }
}

/// For screens without an app bar: a slim fixed row with the button on the right. Content starts below it.
class SupportTopRow extends StatelessWidget {
  const SupportTopRow({super.key, this.leading});
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 4, end: 8),
        child: Row(children: [
          if (leading != null) leading!,
          const Spacer(),
          const GetSupportButton(),
        ]),
      ),
    );
  }
}

/// True while the support screen is open: a page opened from it (a Safe Box item) leaves the button out, so support
/// never opens a second time over itself.
bool supportIsOpen(BuildContext context) {
  try {
    return GoRouter.of(context).routerDelegate.currentConfiguration.uri.path.startsWith('/support');
  } catch (_) {
    return false;
  }
}

/// The last app-bar action, 8 dp from the right edge.
const supportAction = Padding(padding: EdgeInsetsDirectional.only(end: 8), child: GetSupportButton());
