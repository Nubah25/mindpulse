import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';

import '../../core/i18n.dart';
import '../../core/realtime.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'voice_pending.dart';
import 'voice_recorder.dart';

final journalProvider = FutureProvider.autoDispose<List<JournalEntry>>((ref) async {
  ref.watch(dataVersionProvider);
  return (await ref.read(apiProvider).journal.listJournal(limit: 20)) ?? [];
});

/// The journal: write, or record a voice note. A voice note is the patient's own recording, kept so they can
/// listen again; it is never turned into text. Written entries pass the crisis check as before.
class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key});

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  final _text = TextEditingController();
  String _mode = 'write';
  bool _busy = false, _saved = false;
  String? _error, _comfortEvent;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _saveText() async {
    final t = ref.read(tProvider);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiProvider).journal.createTextJournal(CreateTextJournalRequest(text: _text.text.trim(), source_: CreateTextJournalRequestSource_Enum.fromJson('mobile')));
      ref.invalidate(journalProvider);
      final ev = res?.supportEvent;
      if (ev != null && ev.level.toJson() == 'emergency' && mounted) return context.go('/support?event=${ev.id}');
      setState(() {
        _saved = true;
        _text.clear();
      });
    } catch (e) {
      setState(() => _error = friendlyError(e, t('common.error')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _voiceSaved(Map<String, dynamic>? body) {
    ref.invalidate(journalProvider);
    final ev = body?['supportEvent'] as Map<String, dynamic>?;
    if (ev == null) return;
    if (ev['level'] == 'emergency') {
      context.go('/support?event=${ev['id']}');
    } else {
      setState(() => _comfortEvent = ev['id'] as String?);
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
    final lang = ref.watch(localeProvider);
    final entries = ref.watch(journalProvider);

    return ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 100), children: [
      Text(t('journal.title'), style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 12),
      Semantics(
        label: t('journal.newEntry'),
        child: SegmentedButton<String>(
          segments: [ButtonSegment(value: 'write', label: Text(t('journal.write'))), ButtonSegment(value: 'voice', label: Text(t('journal.voice')))],
          selected: {_mode},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() {
            _mode = s.first;
            _saved = false;
          }),
        ),
      ),
      const SizedBox(height: 20),
      if (_mode == 'voice')
        VoiceRecorderPanel(onWriteInstead: () => setState(() => _mode = 'write'), onSaved: _voiceSaved)
      else ...[
        TextField(controller: _text, minLines: 6, maxLines: 12, maxLength: 8000, onChanged: (_) => setState(() => _saved = false), decoration: InputDecoration(hintText: t('journal.textPlaceholder'))),
        const SizedBox(height: 12),
        if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 8)],
        if (_saved) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t('journal.saved'), style: const TextStyle(color: MpColors.sage, fontWeight: FontWeight.w600))),
        OutlinedButton(onPressed: _text.text.trim().isNotEmpty && !_busy ? _saveText : null, child: Text(_busy ? t('common.saving') : t('journal.save'))),
      ],
      if (_comfortEvent != null)
        Card(
          margin: const EdgeInsets.only(top: 12),
          child: ListTile(
            leading: const Icon(Icons.favorite_border),
            title: Text(t('emergency.banner')),
            trailing: TextButton(onPressed: () => context.push('/support?event=$_comfortEvent'), child: Text(t('emergency.open'))),
          ),
        ),
      const SizedBox(height: 24),
      Text(t('journal.past'), style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      const PendingVoiceList(),
      ...entries.when(
        loading: () => const [Center(child: CircularProgressIndicator())],
        error: (e, _) => [ErrorBanner(friendlyError(e, t('common.error')))],
        data: (list) => list.isEmpty
            ? [Text(t('journal.empty'))]
            : [
                for (final e in list)
                  if (e.type.toJson() == 'voice') _voiceCard(e, t, lang) else _textCard(e, t),
              ],
      ),
    ]);
  }

  Widget _textCard(JournalEntry e, Translate t) => Card(
        child: ListTile(
          leading: const Icon(Icons.edit_note_rounded),
          title: Text(_when(e.createdAt, t('journal.yesterday'))),
          subtitle: Text('“${e.text}”', maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            _MoodChip(mood: e.mood.toJson(), label: t('journal.moods.${e.mood.toJson()}')),
            IconButton(tooltip: t('journal.deleteEntry'), onPressed: () => _delete(e), icon: const Icon(Icons.close)),
          ]),
        ),
      );

  Widget _voiceCard(JournalEntry e, Translate t, String lang) {
    final at = e.recordedAt ?? e.createdAt;
    final title = (e.title?.isNotEmpty ?? false) ? e.title! : t('journal.review.defaultTitle', {'when': noteWhen(context, at, lang)});
    final missing = e.audioStatus?.toJson() == 'missing';
    return Card(
      child: ListTile(
        leading: const Icon(Icons.mic_none_rounded),
        title: Text(title),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text([_when(at, t('journal.yesterday')), if (e.durationMs != null) mmss(e.durationMs!)].join(' · ')),
          if (missing) Text(t('journal.olderNoAudio'), style: const TextStyle(fontWeight: FontWeight.w600)),
          if (e.text.isNotEmpty) Text('“${e.text}”', maxLines: 2, overflow: TextOverflow.ellipsis),
        ]),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (e.feeling != null) Semantics(label: t('journal.faces.${e.feeling}'), excludeSemantics: true, child: Text(moodFaces[e.feeling! - 1], style: const TextStyle(fontSize: 22))),
          IconButton(tooltip: t('journal.deleteEntry'), onPressed: () => _delete(e), icon: const Icon(Icons.close)),
        ]),
      ),
    );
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
