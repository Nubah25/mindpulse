import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n.dart';
import '../../core/realtime.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../music/player.dart' show musicPlayerProvider;
import '../safebox/safebox_item.dart' show SafeboxSuggestionCard;

/// Loading with an eventId logs that the screen was shown (server-side).
final emergencyProvider = FutureProvider.autoDispose.family<EmergencySupport, String?>(
  (ref, eventId) async => (await ref.read(apiProvider).support.getEmergencySupport(eventId: eventId))!,
);

/// Pending support events for Today's banner / auto-open safety net.
final pendingSupportProvider = FutureProvider.autoDispose<List<SupportEvent>>(
  (ref) async {
    ref.watch(dataVersionProvider); // e.g. weekly Q5 > 0 answered on the web opens support here at once
    return (await ref.read(apiProvider).support.getEmergencySupport())?.pendingEvents ?? const [];
  },
);

Future<void> _call(String phone) => launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^+\d]'), '')));

/// Full-screen Emergency Support (spec §7.8). Can be closed, but Today shows it again until acknowledged.
class EmergencyScreen extends ConsumerStatefulWidget {
  const EmergencyScreen({super.key, this.eventId});
  final String? eventId;

  @override
  ConsumerState<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends ConsumerState<EmergencyScreen> {
  bool _acking = false;

  @override
  void initState() {
    super.initState();
    // Support comes first: music pauses (it can be resumed from the mini-player afterwards).
    if (ref.exists(musicPlayerProvider) && ref.read(musicPlayerProvider).playing) {
      unawaited(ref.read(musicPlayerProvider.notifier).pause());
    }
  }

  Future<void> _ack(List<SupportEvent> pending) async {
    setState(() => _acking = true);
    try {
      for (final ev in pending) {
        await ref.read(apiProvider).support.ackSupportEvent(ev.id);
      }
      ref.invalidate(pendingSupportProvider);
      if (mounted) context.go('/today');
    } finally {
      if (mounted) setState(() => _acking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final data = ref.watch(emergencyProvider(widget.eventId));
    ref.listen(emergencyProvider(widget.eventId), (_, next) {
      // Server has logged it as shown; Today should refetch rather than reopen.
      if (next.hasValue) ref.invalidate(pendingSupportProvider);
    });
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: data.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => _OfflineFallback(t: t),
          data: (d) {
            final trusted = d.emergencyContacts.isNotEmpty ? d.emergencyContacts.first : null;
            return ListView(padding: const EdgeInsets.all(24), children: [
              const Center(child: CircleAvatar(radius: 32, backgroundColor: MpColors.roseLight, child: Icon(Icons.favorite_border, color: MpColors.rose, size: 32))),
              const SizedBox(height: 16),
              Semantics(header: true, child: Text(t('emergency.title'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600))),
              const SizedBox(height: 8),
              Text(t('emergency.subtitle'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 17)),
              const SizedBox(height: 24),
              if (trusted != null)
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
                  onPressed: () => _call(trusted.phone),
                  icon: const Icon(Icons.call),
                  label: Text(t('emergency.callTrusted', {'name': trusted.name}), style: const TextStyle(fontSize: 19)),
                ),
              if (d.emergencyNumber != null) ...[
                const SizedBox(height: 12),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: MpColors.rose, minimumSize: const Size.fromHeight(56)),
                  onPressed: () => _call(d.emergencyNumber!),
                  child: Text(t('emergency.callEmergency', {'number': d.emergencyNumber})),
                ),
              ],
              const SizedBox(height: 20),
              Text(t('emergency.helplines'), style: Theme.of(context).textTheme.titleMedium),
              for (final h in d.helplines)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  minVerticalPadding: 12,
                  title: Text(h.name),
                  subtitle: Text(h.verified ? h.hours : '${h.hours} · ${t('emergency.unverified')}'),
                  trailing: Text(h.phone, style: const TextStyle(fontFamily: 'monospace')),
                  onTap: () => _call(h.phone),
                ),
              if (d.openSafeBox) ...[
                const SizedBox(height: 8),
                SafeboxSuggestionCard(emptyTitle: t('emergency.openSafebox')),
              ],
              const SizedBox(height: 16),
              const Disclaimer(),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: () => context.go('/today'), child: Text(t('emergency.later')))),
                const SizedBox(width: 12),
                Expanded(child: FilledButton(onPressed: _acking ? null : () => _ack(d.pendingEvents), child: Text(t('emergency.ack')))),
              ]),
            ]);
          },
        ),
      ),
    );
  }
}

/// If the API can't be reached, still offer the national emergency number.
class _OfflineFallback extends StatelessWidget {
  const _OfflineFallback({required this.t});
  final Translate t;

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(24), children: [
        Text(t('emergency.title'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 24),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: MpColors.rose, minimumSize: const Size.fromHeight(56)),
          onPressed: () => _call('999'),
          child: Text(t('emergency.callEmergency', {'number': '999'})),
        ),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: () => context.go('/today'), child: Text(t('common.close'))),
      ]);
}
