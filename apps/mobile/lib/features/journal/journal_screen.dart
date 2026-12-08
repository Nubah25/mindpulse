import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/i18n.dart';
import '../../core/realtime.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

final journalProvider = FutureProvider.autoDispose<List<JournalEntry>>((ref) async {
  ref.watch(dataVersionProvider);
  return (await ref.read(apiProvider).journal.listJournal(limit: 20)) ?? [];
});

/// Voice & text journaling (spec §7.2). Voice is turned into text by the phone's speech
/// service; MindPulse sends and keeps only the words. Every entry passes the crisis check.
class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key, this.speech});

  /// Injected in tests.
  final SpeechToText? speech;

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  late final SpeechToText _speech = widget.speech ?? SpeechToText();
  final _text = TextEditingController();
  String _mode = 'voice';
  bool _listening = false, _busy = false, _saved = false;
  String _transcript = '';
  String? _error;
  double _level = 0;
  int _seconds = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    if (_listening) _speech.stop();
    _text.dispose();
    super.dispose();
  }

  Future<void> _toggleMic() async {
    final t = ref.read(tProvider);
    if (_listening) return _stop();
    setState(() {
      _error = null;
      _saved = false;
      _transcript = '';
      _seconds = 0;
    });
    final ok = await _speech.initialize(onError: (e) => setState(() => _error = t('journal.micBlocked')), onStatus: (s) {
      if ((s == 'done' || s == 'notListening') && _listening) _stop();
    });
    if (!ok) return setState(() => _error = t('journal.voiceUnsupported'));
    await _speech.listen(
      onResult: (r) => setState(() => _transcript = r.recognizedWords),
      onSoundLevelChange: (l) => setState(() => _level = ((l + 2) / 12).clamp(0, 1)),
      listenOptions: SpeechListenOptions(
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 6),
        localeId: ref.read(localeProvider) == 'bn' ? 'bn_BD' : 'en_US',
        partialResults: true,
        listenMode: ListenMode.dictation,
      ),
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
    setState(() => _listening = true);
  }

  Future<void> _stop() async {
    _timer?.cancel();
    await _speech.stop();
    if (mounted) setState(() {
      _listening = false;
      _level = 0;
    });
  }

  Future<void> _save() async {
    final t = ref.read(tProvider);
    final api = ref.read(apiProvider).journal;
    if (_listening) await _stop();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final JournalResult? res;
      if (_mode == 'voice') {
        if (_transcript.trim().isEmpty) throw StateError(t('journal.nothingHeard'));
        res = await api.createVoiceJournal(CreateVoiceJournalRequest(transcript: _transcript.trim(), durationSec: _seconds, source_: CreateVoiceJournalRequestSource_Enum.fromJson('mobile')));
      } else {
        res = await api.createTextJournal(CreateTextJournalRequest(text: _text.text.trim(), source_: CreateTextJournalRequestSource_Enum.fromJson('mobile')));
      }
      ref.invalidate(journalProvider);
      final ev = res?.supportEvent;
      if (ev != null && ev.level.toJson() == 'emergency' && mounted) return context.go('/support?event=${ev.id}');
      setState(() {
        _saved = true;
        _transcript = '';
        _text.clear();
        _seconds = 0;
      });
    } catch (e) {
      setState(() => _error = e is StateError ? e.message : friendlyError(e, t('common.error')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(JournalEntry e) async {
    final t = ref.read(tProvider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text('${t('journal.deleteEntry')}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('common.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('common.delete'))),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(apiProvider).journal.deleteJournal(e.id);
    ref.invalidate(journalProvider);
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final entries = ref.watch(journalProvider);
    final canSave = _mode == 'voice' ? _transcript.trim().isNotEmpty : _text.text.trim().isNotEmpty;
    final mm = '${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}';

    return ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 100), children: [
      Text(t('journal.title'), style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 12),
      SegmentedButton<String>(
        segments: [ButtonSegment(value: 'voice', label: Text(t('journal.voice'))), ButtonSegment(value: 'text', label: Text(t('journal.text')))],
        selected: {_mode},
        showSelectedIcon: false,
        onSelectionChanged: (s) {
          if (_listening) _stop();
          setState(() {
            _mode = s.first;
            _saved = false;
          });
        },
      ),
      const SizedBox(height: 20),
      if (_mode == 'voice') ...[
        Center(
          child: Semantics(
            button: true,
            label: _listening ? t('journal.stopRecording') : t('journal.startRecording'),
            child: GestureDetector(
              onTap: _toggleMic,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _listening ? MpColors.rose : MpColors.sage,
                  boxShadow: [BoxShadow(color: (_listening ? MpColors.rose : MpColors.sage).withValues(alpha: 0.2), spreadRadius: 10 + _level * 14)],
                ),
                child: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 44),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(child: Text(mm, style: Theme.of(context).textTheme.titleLarge)),
        Center(child: Text(_listening ? t('journal.tapStop') : t('journal.tapStart'), textAlign: TextAlign.center)),
        if (_transcript.isNotEmpty)
          Card(
            margin: const EdgeInsets.only(top: 16),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('journal.heard'), style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 4),
                Text(_transcript),
              ]),
            ),
          ),
        const SizedBox(height: 8),
        Text(t('journal.phoneSpeech'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
      ] else
        TextField(controller: _text, minLines: 6, maxLines: 12, maxLength: 8000, onChanged: (_) => setState(() => _saved = false), decoration: InputDecoration(hintText: t('journal.textPlaceholder'))),
      const SizedBox(height: 12),
      if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 8)],
      if (_saved) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t('journal.saved'), style: const TextStyle(color: MpColors.sage, fontWeight: FontWeight.w600))),
      OutlinedButton(onPressed: canSave && !_busy ? _save : null, child: Text(_busy ? t('common.saving') : t('journal.save'))),
      const SizedBox(height: 24),
      Text(t('journal.past'), style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      ...entries.when(
        loading: () => const [Center(child: CircularProgressIndicator())],
        error: (e, _) => [ErrorBanner(friendlyError(e, t('common.error')))],
        data: (list) => list.isEmpty
            ? [Text(t('journal.empty'))]
            : [
                for (final e in list)
                  Card(
                    child: ListTile(
                      leading: Icon(e.type.toJson() == 'voice' ? Icons.mic_none_rounded : Icons.edit_note_rounded),
                      title: Text(_when(e.createdAt, t('journal.yesterday'))),
                      subtitle: Text('“${e.text}”', maxLines: 2, overflow: TextOverflow.ellipsis),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        _MoodChip(mood: e.mood.toJson(), label: t('journal.moods.${e.mood.toJson()}')),
                        IconButton(tooltip: t('journal.deleteEntry'), onPressed: () => _delete(e), icon: const Icon(Icons.close)),
                      ]),
                    ),
                  ),
              ],
      ),
    ]);
  }

  String _when(DateTime d, String yesterday) {
    final l = d.toLocal();
    final now = DateTime.now();
    final days = DateTime(now.year, now.month, now.day).difference(DateTime(l.year, l.month, l.day)).inDays;
    final time = TimeOfDay.fromDateTime(l).format(context);
    if (days == 0) return time;
    if (days == 1) return '$yesterday, $time';
    return '${l.day}/${l.month}, $time';
  }
}

class _MoodChip extends StatelessWidget {
  const _MoodChip({required this.mood, required this.label});
  final String mood, label;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (mood) {
      'low' => (MpColors.roseLight, MpColors.rose),
      'calm' => (MpColors.sageLight, MpColors.sage),
      _ => (const Color(0xFFF4EFE6), const Color(0xFF36404A)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}
