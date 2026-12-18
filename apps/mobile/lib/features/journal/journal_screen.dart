import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'comfort_card.dart';
import 'journal_audio.dart';
import 'voice_entry.dart';
import 'voice_pending.dart';
import 'voice_recorder.dart';

/// The journal: write, or record a voice note. A voice note is the patient's own recording, kept so they can
/// listen again; it is never turned into text. Written entries pass the crisis check as before.
class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key});

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  final _text = TextEditingController();
  String _mode = 'write', _filter = 'all';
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
      ref.invalidate(journalListProvider);
      final ev = res?.supportEvent;
      if (ev != null && ev.level.toJson() == 'emergency' && mounted) return context.go('/support?event=${ev.id}');
      if (!mounted) return;
      setState(() {
        _saved = true;
        _text.clear();
        if (ev != null) _comfortEvent = ev.id;
      });
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e, t));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _voiceSaved(Map<String, dynamic>? body) {
    ref.invalidate(journalListProvider);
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
        content: Text(e.type.toJson() == 'voice' ? t('journal.entry.deleteConfirm') : '${t('journal.deleteEntry')}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('common.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('common.delete'))),
        ],
      ),
    );
    if (ok != true) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(apiProvider).journal.deleteJournal(e.id);
      if (!mounted) return;
      if (e.type.toJson() == 'voice') await ref.read(journalPlayerProvider.notifier).forget(e.id);
      ref.invalidate(journalListProvider);
    } catch (err) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(err, t)), action: SnackBarAction(label: t('common.tryAgain'), onPressed: () => mounted ? _delete(e) : null)));
    }
  }

  Future<void> _more() async {
    final t = ref.read(tProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(journalListProvider(_filter).notifier).more();
    } catch (err) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(err, t))));
    }
  }

  /// A written entry in full (the card shows its first two lines).
  void _open(JournalEntry e, Translate t) => showModalBottomSheet<void>(
        context: context,
        // In the tab area, so the top bar's Get Support stays visible and tappable above it.
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (c) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 32 + sheetBottomInset(c)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${MaterialLocalizations.of(c).formatFullDate(e.createdAt.toLocal())} · ${_time(e.createdAt)}', style: Theme.of(c).textTheme.bodySmall),
            const SizedBox(height: 12),
            SelectableText(e.text, style: Theme.of(c).textTheme.bodyLarge),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final entries = ref.watch(journalListProvider(_filter));
    ref.watch(journalPlayerProvider); // one player for the Journal; released when the Journal closes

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
            _comfortEvent = null;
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
      if (_comfortEvent != null) ComfortCard(eventId: _comfortEvent!, onClose: () => setState(() => _comfortEvent = null)),
      const SizedBox(height: 24),
      Text(t('journal.past'), style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Semantics(
        label: t('journal.filters.label'),
        child: SegmentedButton<String>(
          segments: [
            ButtonSegment(value: 'all', label: Text(t('journal.filters.all'))),
            ButtonSegment(value: 'text', label: Text(t('journal.filters.written'))),
            ButtonSegment(value: 'voice', label: Text(t('journal.filters.voice'))),
          ],
          selected: {_filter},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => _filter = s.first),
        ),
      ),
      const SizedBox(height: 8),
      if (_filter != 'text') const PendingVoiceList(),
      ...entries.when(
        loading: () => const [Center(child: CircularProgressIndicator())],
        error: (e, _) => [ErrorBanner(friendlyError(e, t), onRetry: () => ref.invalidate(journalListProvider(_filter)))],
        data: (page) => page.items.isEmpty
            ? [Text(_filter == 'voice' ? t('journal.voiceEmpty') : _filter == 'text' ? t('journal.writtenEmpty') : t('journal.empty'))]
            : [
                for (final (day, items) in _groups(page.items, t, lang)) ...[
                  Padding(padding: const EdgeInsets.only(top: 12, bottom: 4), child: Semantics(header: true, child: Text(day, style: Theme.of(context).textTheme.labelLarge))),
                  for (final e in items)
                    if (e.type.toJson() == 'voice')
                      VoiceCard(key: ValueKey(e.id), entry: e, when: _time(e.recordedAt ?? e.createdAt), onDelete: () => _delete(e))
                    else
                      _textCard(e, t),
                ],
                if (page.hasMore)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: OutlinedButton(onPressed: _more, child: Text(t('journal.showMore'))),
                  ),
              ],
      ),
    ]);
  }

  Widget _textCard(JournalEntry e, Translate t) => Card(
        child: ListTile(
          onTap: () => _open(e, t),
          leading: const Icon(Icons.edit_note_rounded),
          title: Text(_time(e.createdAt)),
          subtitle: Text('“${e.text}”', maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            _MoodChip(mood: e.mood.toJson(), label: t('journal.moods.${e.mood.toJson()}')),
            IconButton(tooltip: t('journal.deleteEntry'), onPressed: () => _delete(e), icon: const Icon(Icons.close)),
          ]),
        ),
      );

  String _time(DateTime d) => TimeOfDay.fromDateTime(d.toLocal()).format(context);

  /// Entries by day, newest first: "Today", "Yesterday", or the date.
  List<(String, List<JournalEntry>)> _groups(List<JournalEntry> list, Translate t, String lang) {
    final out = <String, List<JournalEntry>>{};
    final now = DateTime.now();
    for (final e in list) {
      final l = (e.recordedAt ?? e.createdAt).toLocal();
      final days = DateTime(now.year, now.month, now.day).difference(DateTime(l.year, l.month, l.day)).inDays;
      final label = days == 0
          ? t('journal.today')
          : days == 1
              ? t('journal.yesterday')
              : MaterialLocalizations.of(context).formatFullDate(l);
      (out[label] ??= []).add(e);
    }
    return [for (final e in out.entries) (e.key, e.value)];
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
