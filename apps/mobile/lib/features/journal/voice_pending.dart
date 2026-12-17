import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n.dart';
import '../../core/realtime.dart';
import '../../core/session.dart';
import '../medicine/dose_notifications.dart' show doseNotifierProvider;
import 'voice_queue.dart';
import 'voice_recorder.dart';

/// This account's voice notes waiting on the phone, kept up to date.
final pendingVoiceProvider = StreamProvider.autoDispose<List<PendingVoiceNote>>((ref) async* {
  final userId = ref.watch(sessionProvider).valueOrNull?.id;
  final store = ref.watch(voiceNoteStoreProvider);
  yield await store.list(userId);
  await for (final _ in store.changes) {
    yield await store.list(userId);
  }
});

/// Keeps trying to upload waiting notes while the app shell is showing: at once, every 15 seconds (each note
/// honours its own growing wait) and whenever the app comes back to the foreground.
final voiceUploadLoopProvider = Provider.autoDispose<void>((ref) {
  final userId = ref.watch(sessionProvider).valueOrNull?.id;
  if (userId == null) return;
  Future<void> run({bool force = false}) async {
    final n = await flushVoiceNotes(ref.read(apiProvider), ref.read(voiceNoteStoreProvider), userId, force: force);
    if (n > 0) ref.read(dataVersionProvider.notifier).state++;
  }

  unawaited(run());
  final timer = Timer.periodic(const Duration(seconds: 15), (_) => unawaited(run()));
  final life = AppLifecycleListener(onResume: () => unawaited(run(force: true)));
  ref.onDispose(() {
    timer.cancel();
    life.dispose();
  });
});

/// Signing out warns when voice notes are still waiting. They stay on the phone for this account only.
Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  final t = ref.read(tProvider);
  final waiting = (await ref.read(voiceNoteStoreProvider).list(ref.read(sessionProvider).valueOrNull?.id)).length;
  if (waiting > 0 && context.mounted) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(t('journal.pending.signOutWarning', {'count': '$waiting'})),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('common.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('common.signOut'))),
        ],
      ),
    );
    if (ok != true) return;
  }
  final reminders = ref.read(doseNotifierProvider);
  await ref.read(sessionProvider.notifier).signOut();
  // Whoever uses the phone next must not see this person's medicines in a reminder. They come back on sign-in.
  try {
    await reminders.clear();
  } catch (e) {
    debugPrint('MindPulse: the reminders could not be removed (${e.runtimeType})');
  }
}

/// "Waiting to upload" cards: playable from the phone meanwhile, with Try again and Discard.
class PendingVoiceList extends ConsumerWidget {
  const PendingVoiceList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(pendingVoiceProvider).valueOrNull ?? const [];
    return Column(children: [for (final n in list) _PendingCard(key: ValueKey(n.clientEntryId), note: n)]);
  }
}

class _PendingCard extends ConsumerStatefulWidget {
  const _PendingCard({super.key, required this.note});
  final PendingVoiceNote note;
  @override
  ConsumerState<_PendingCard> createState() => _PendingCardState();
}

class _PendingCardState extends ConsumerState<_PendingCard> {
  LocalPlayer? _player;
  StreamSubscription<bool>? _sub;
  bool _playing = false, _busy = false;

  @override
  void dispose() {
    _sub?.cancel();
    _player?.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_player == null) {
      _player = ref.read(voiceDepsProvider).player();
      _sub = _player!.playing.listen((p) => mounted ? setState(() => _playing = p) : null);
    }
    if (_playing) return _player!.pause();
    ref.read(pauseMusicProvider)();
    await _player!.play(widget.note.path);
  }

  Future<void> _retry() async {
    setState(() => _busy = true);
    final n = await flushVoiceNotes(ref.read(apiProvider), ref.read(voiceNoteStoreProvider), widget.note.userId, force: true);
    if (n > 0) ref.read(dataVersionProvider.notifier).state++;
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _discard() async {
    final t = ref.read(tProvider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(t('journal.pending.discardConfirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('common.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('journal.pending.discard'))),
        ],
      ),
    );
    if (ok == true) await ref.read(voiceNoteStoreProvider).remove(widget.note.clientEntryId);
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final n = widget.note;
    final title = n.title ?? t('journal.review.defaultTitle', {'when': noteWhen(context, n.recordedAt, ref.watch(localeProvider))});
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            IconButton.filledTonal(
              tooltip: t('journal.pending.play', {'title': title}),
              onPressed: _toggle,
              icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
            Text(mmss(n.durationMs)),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            const Icon(Icons.cloud_upload_outlined, size: 18),
            const SizedBox(width: 6),
            Expanded(child: Text(n.failed != null ? t('journal.pending.failed', {'reason': n.failed}) : t('journal.pending.waiting'))),
          ]),
          Wrap(spacing: 8, children: [
            if (n.failed == null) TextButton(onPressed: _busy ? null : _retry, child: Text(t('journal.pending.retry'))),
            TextButton(onPressed: _discard, child: Text(t('journal.pending.discard'))),
          ]),
        ]),
      ),
    );
  }
}
