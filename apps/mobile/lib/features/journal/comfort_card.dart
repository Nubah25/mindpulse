import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../companion/widgets/helpline_sheet.dart';

/// Shown after a journal entry saved with a comfort or extra-support event (for a voice note: the lowest mood
/// face). Gentle, not alarming: helplines, the Safe Box, the Companion and full support, and it can be closed.
class ComfortCard extends ConsumerWidget {
  const ComfortCard({super.key, required this.eventId, required this.onClose});
  final String eventId;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(t('journal.comfort.title'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
          ),
          const SizedBox(height: 6),
          Text(t('journal.comfort.body')),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: () => showHelplineSheet(context), icon: const Icon(Icons.phone_outlined), label: Text(t('chat.supportBar.helpline'))),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: () => context.go('/safebox'), icon: const Icon(Icons.lock_outline), label: Text(t('chat.supportBar.safebox'))),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: () => context.go('/chat'), icon: const Icon(Icons.chat_bubble_outline), label: Text(t('journal.comfort.companion'))),
          const SizedBox(height: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: MpColors.roseText(context)),
            onPressed: () => context.push('/support?event=${Uri.encodeQueryComponent(eventId)}'),
            child: Text(t('nav.support')),
          ),
          Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: onClose, child: Text(t('journal.comfort.close')))),
        ]),
      ),
    );
  }
}
