import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'i18n.dart';
import 'theme.dart';

/// The clinical disclaimer (onboarding, Settings, Emergency Support, medicine).
class Disclaimer extends ConsumerWidget {
  const Disclaimer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      label: t('disclaimer'),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(16)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.info_outline, size: 20, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(child: Text(t('disclaimer'), style: TextStyle(color: scheme.onSurfaceVariant))),
        ]),
      ),
    );
  }
}

/// Large selectable option used for single- and multi-choice answers.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({super.key, required this.label, required this.selected, required this.onTap, this.radio = true});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool radio;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      inMutuallyExclusiveGroup: radio,
      checked: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: selected ? scheme.primaryContainer : scheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: selected ? scheme.primary : scheme.outlineVariant, width: 2),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(children: [
                  Expanded(child: Text(label, style: const TextStyle(fontSize: 17))),
                  if (selected) Icon(Icons.check_circle, color: scheme.primary),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The space a bottom sheet must leave free below its last button: the keyboard, or the phone's own navigation bar
/// (the app draws behind it, and Flutter's `useSafeArea` leaves the bottom of a sheet to the sheet).
double sheetBottomInset(BuildContext context) {
  final m = MediaQuery.of(context);
  return m.viewInsets.bottom + m.padding.bottom;
}

class ErrorBanner extends ConsumerWidget {
  const ErrorBanner(this.message, {super.key, this.onRetry});
  final String message;

  /// Shows "Try again" under the message.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Semantics(
        liveRegion: true,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: MpColors.roseLight, borderRadius: BorderRadius.circular(14)),
          child: onRetry == null
              ? Text(message, style: const TextStyle(color: MpColors.rose))
              : Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(message, style: const TextStyle(color: MpColors.rose)),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: MpColors.rose, padding: EdgeInsets.zero),
                    onPressed: onRetry,
                    child: Text(ref.watch(tProvider)('common.tryAgain')),
                  ),
                ]),
        ),
      );
}

/// A password box with an eye button that shows or hides what was typed.
/// Hidden by default; the eye flips it each tap.
class PasswordField extends ConsumerStatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.helperText,
    this.autofillHints,
    this.validator,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? helperText;
  final Iterable<String>? autofillHints;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  ConsumerState<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends ConsumerState<PasswordField> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final label = _shown ? t('auth.hidePassword') : t('auth.showPassword');
    return TextFormField(
      controller: widget.controller,
      obscureText: !_shown,
      enableSuggestions: false,
      autocorrect: false,
      keyboardType: TextInputType.visiblePassword,
      autofillHints: widget.autofillHints,
      validator: widget.validator,
      onFieldSubmitted: widget.onFieldSubmitted,
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helperText,
        suffixIcon: IconButton(
          tooltip: label,
          icon: Icon(_shown ? Icons.visibility_off_outlined : Icons.visibility_outlined, semanticLabel: label),
          onPressed: () => setState(() => _shown = !_shown),
        ),
      ),
    );
  }
}
