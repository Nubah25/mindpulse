import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindpulse_api/api.dart';

import '../../core/i18n.dart';
import '../../core/realtime.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../settings/settings_screen.dart' show shareFileProvider;
import 'journal_audio.dart';
import 'voice_recorder.dart';

/// The journal list, a page at a time, filtered by type ('all', 'text' or 'voice').
class JournalPage {
  const JournalPage(this.items, this.hasMore);
  final List<JournalEntry> items;
  final bool hasMore;
}

class JournalList extends AutoDisposeFamilyAsyncNotifier<JournalPage, String> {
  static const size = 20;

  Future<List<JournalEntry>> _fetch(String? cursor) async =>
      (await ref.read(apiProvider).journal.listJournal(limit: size, type: arg, cursor: cursor)) ?? const [];

  @override
  Future<JournalPage> build(String arg) async {
    ref.watch(dataVersionProvider);
    final l = await _fetch(null);
    return JournalPage(l, l.length == size);
  }

  Future<void> more() async {
    final cur = state.valueOrNull;
    if (cur == null || !cur.hasMore) return;
    final l = await _fetch(cur.items.last.id);
    state = AsyncData(JournalPage([...cur.items, ...l], l.length == size));
  }
}

final journalListProvider = AsyncNotifierProvider.autoDispose.family<JournalList, JournalPage, String>(JournalList.new);

String voiceTitle(BuildContext context, Translate t, String lang, JournalEntry e) =>
    (e.title?.isNotEmpty ?? false) ? e.title! : t('journal.review.defaultTitle', {'when': noteWhen(context, e.recordedAt ?? e.createdAt, lang)});

/// Play/pause with a loading state.
class VoicePlayButton extends ConsumerWidget {
  const VoicePlayButton({super.key, required this.entry, required this.title, this.big = false});
  final JournalEntry entry;
  final String title;
  final bool big;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final p = ref.watch(journalPlayerProvider);
    final mine = p.entryId == entry.id;
    final loading = mine && p.loading;
    final playing = mine && p.playing;
    return IconButton.filled(
      iconSize: big ? 40 : 26,
      constraints: BoxConstraints.tightFor(width: big ? 72 : 52, height: big ? 72 : 52),
      tooltip: loading ? t('journal.player.loading') : playing ? t('journal.player.pause', {'title': title}) : t('journal.player.play', {'title': title}),
      onPressed: () => ref.read(journalPlayerProvider.notifier).toggle(entry),
      icon: loading
          ? SizedBox.square(dimension: big ? 28 : 20, child: const CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
          : Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
    );
  }
}

class _PlayError extends ConsumerWidget {
  const _PlayError(this.entry);
  final JournalEntry entry;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final p = ref.watch(journalPlayerProvider);
    if (p.entryId != entry.id || !p.error) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Row(children: [
        Expanded(child: Text(t('journal.player.error'), style: TextStyle(color: MpColors.roseText(context)))),
        TextButton(onPressed: () => ref.read(journalPlayerProvider.notifier).play(entry), child: Text(t('journal.player.retry'))),
      ]),
    );
  }
}

/// A voice note in the list: plays in place; tapping the title opens it.
class VoiceCard extends ConsumerWidget {
  const VoiceCard({super.key, required this.entry, required this.when, required this.onDelete});
  final JournalEntry entry;
  final String when;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final title = voiceTitle(context, t, ref.watch(localeProvider), entry);
    final ready = entry.audioStatus?.toJson() == 'ready';
    final pos = ref.watch(journalPlayerProvider.select((p) => p.entryId == entry.id ? p.position : Duration.zero));
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (ready) VoicePlayButton(entry: entry, title: title) else const SizedBox(width: 52, child: Icon(Icons.mic_none_rounded)),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => VoiceEntryScreen(entry: entry))),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text([when, if (entry.durationMs != null) '${pos > Duration.zero ? '${mmss(pos.inMilliseconds)} / ' : ''}${mmss(entry.durationMs!)}'].join(' · ')),
                  ]),
                ),
              ),
            ),
            if (entry.feeling != null)
              Semantics(label: t('journal.faces.${entry.feeling}'), excludeSemantics: true, child: Text(moodFaces[entry.feeling! - 1], style: const TextStyle(fontSize: 22))),
            IconButton(tooltip: t('journal.deleteEntry'), onPressed: onDelete, icon: const Icon(Icons.close)),
          ]),
          if (!ready) Text(t('journal.olderNoAudio'), style: const TextStyle(fontWeight: FontWeight.w600)),
          if (!ready && entry.text.isNotEmpty) Text('“${entry.text}”', maxLines: 2, overflow: TextOverflow.ellipsis),
          _PlayError(entry),
        ]),
      ),
    );
  }
}

/// The note's waveform behind a slider: drag to seek; screen readers hear "1:05 of 3:00".
class WaveSeek extends ConsumerWidget {
  const WaveSeek({super.key, required this.entry});
  final JournalEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final p = ref.watch(journalPlayerProvider);
    final mine = p.entryId == entry.id;
    final totalMs = (mine && p.duration > Duration.zero ? p.duration.inMilliseconds : entry.durationMs ?? 0).toDouble();
    final now = (mine ? p.position.inMilliseconds : 0).toDouble().clamp(0.0, totalMs <= 0 ? 0.0 : totalMs);
    final peaks = (entry.waveform?.isNotEmpty ?? false) ? entry.waveform! : List<num>.filled(60, 0.35);
    final frac = totalMs <= 0 ? 0.0 : now / totalMs;
    return SizedBox(
      height: 64,
      child: Stack(alignment: Alignment.center, children: [
        ExcludeSemantics(
          child: CustomPaint(
            size: const Size(double.infinity, 56),
            painter: _WavePainter([for (final v in peaks) v.toDouble()], frac, MpColors.sage, Theme.of(context).colorScheme.outlineVariant),
          ),
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(activeTrackColor: Colors.transparent, inactiveTrackColor: Colors.transparent, trackHeight: 56),
          child: Slider(
            value: now,
            max: totalMs <= 0 ? 1 : totalMs,
            label: t('journal.player.seek'),
            semanticFormatterCallback: (v) => t('journal.player.seekValue', {'now': mmss(v.round()), 'total': mmss(totalMs.round())}),
            onChanged: totalMs <= 0
                ? null
                : (v) async {
                    final n = ref.read(journalPlayerProvider.notifier);
                    if (!mine) await n.play(entry, from: Duration(milliseconds: v.round()));
                    await n.seek(Duration(milliseconds: v.round()));
                  },
          ),
        ),
      ]),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.peaks, this.frac, this.played, this.rest);
  final List<double> peaks;
  final double frac;
  final Color played, rest;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width / peaks.length;
    for (var i = 0; i < peaks.length; i++) {
      final h = (peaks[i].clamp(0.0, 1.0) * size.height).clamp(6.0, size.height);
      final paint = Paint()..color = i / peaks.length < frac ? played : rest;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(i * w + w * 0.2, (size.height - h) / 2, w * 0.6, h), const Radius.circular(2)), paint);
    }
  }

  @override
  bool shouldRepaint(_WavePainter o) => o.frac != frac || o.peaks != peaks || o.played != played;
}

/// The opened voice note: full player, rename, mood, download the original, delete.
class VoiceEntryScreen extends ConsumerStatefulWidget {
  const VoiceEntryScreen({super.key, required this.entry});
  final JournalEntry entry;
  @override
  ConsumerState<VoiceEntryScreen> createState() => _VoiceEntryScreenState();
}

class _VoiceEntryScreenState extends ConsumerState<VoiceEntryScreen> {
  late JournalEntry _e = widget.entry;
  late final _name = TextEditingController(text: widget.entry.title ?? '');
  bool _busy = false;
  String? _note;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _patch(Map<String, Object?> body) async {
    final t = ref.read(tProvider);
    setState(() => _busy = true);
    try {
      final e = await patchJournalEntry(ref.read(apiProvider), _e.id, body);
      if (!mounted) return;
      ref.read(dataVersionProvider.notifier).state++;
      setState(() {
        _e = e;
        _note = t('journal.entry.updated');
      });
    } catch (err) {
      if (mounted) setState(() => _note = friendlyError(err, t));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download() async {
    final t = ref.read(tProvider);
    setState(() => _busy = true);
    try {
      final link = (await ref.read(apiProvider).journal.getJournalAudioUrl(_e.id, variant: 'original'))!;
      final res = await ref.read(apiProvider).client.client.get(Uri.parse(link.url)); // a signed link: no token needed
      if (res.statusCode != 200) throw Exception('download ${res.statusCode}');
      final name = RegExp(r'filename="([^"]+)"').firstMatch(res.headers['content-disposition'] ?? '')?.group(1) ?? 'voice-note.m4a';
      await ref.read(shareFileProvider)(res.bodyBytes, name, link.mimeType);
    } catch (_) {
      if (mounted) setState(() => _note = t('journal.player.error'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final t = ref.read(tProvider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(t('journal.entry.deleteConfirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('common.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('common.delete'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(apiProvider).journal.deleteJournal(_e.id);
      if (!mounted) return;
      await ref.read(journalPlayerProvider.notifier).forget(_e.id);
      if (!mounted) return;
      ref.read(dataVersionProvider.notifier).state++;
      Navigator.of(context).pop();
    } catch (err) {
      if (mounted) setState(() => _note = friendlyError(err, t));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final p = ref.watch(journalPlayerProvider);
    final mine = p.entryId == _e.id;
    final ready = _e.audioStatus?.toJson() == 'ready';
    final title = voiceTitle(context, t, lang, _e);
    final totalMs = mine && p.duration > Duration.zero ? p.duration.inMilliseconds : _e.durationMs ?? 0;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 40), children: [
        Text(noteWhen(context, _e.recordedAt ?? _e.createdAt, lang), style: text.bodyMedium),
        const SizedBox(height: 16),
        if (ready) ...[
          WaveSeek(entry: _e),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Semantics(label: '${t('journal.player.elapsed')} ${mmss(mine ? p.position.inMilliseconds : 0)}', excludeSemantics: true, child: Text(mmss(mine ? p.position.inMilliseconds : 0))),
            Semantics(label: '${t('journal.player.total')} ${mmss(totalMs)}', excludeSemantics: true, child: Text(mmss(totalMs))),
          ]),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(iconSize: 32, tooltip: t('journal.player.back10'), onPressed: mine ? () => ref.read(journalPlayerProvider.notifier).skip(-10) : null, icon: const Icon(Icons.replay_10_rounded)),
            const SizedBox(width: 16),
            VoicePlayButton(entry: _e, title: title, big: true),
            const SizedBox(width: 16),
            IconButton(iconSize: 32, tooltip: t('journal.player.fwd10'), onPressed: mine ? () => ref.read(journalPlayerProvider.notifier).skip(10) : null, icon: const Icon(Icons.forward_10_rounded)),
          ]),
          const SizedBox(height: 12),
          Center(
            child: Semantics(
              label: t('journal.player.speed'),
              child: SegmentedButton<double>(
                segments: [for (final r in playbackRates) ButtonSegment(value: r, label: Text('${r == 1 ? '1' : r}×'))],
                selected: {mine ? p.rate : 1.0},
                showSelectedIcon: false,
                // Readable while waiting for this note to play (the default disabled grey is too faint to read).
                style: SegmentedButton.styleFrom(disabledForegroundColor: Theme.of(context).colorScheme.onSurfaceVariant),
                onSelectionChanged: mine ? (s) => ref.read(journalPlayerProvider.notifier).setRate(s.first) : null,
              ),
            ),
          ),
          _PlayError(_e),
        ] else ...[
          Text(t('journal.olderNoAudio'), style: const TextStyle(fontWeight: FontWeight.w600)),
          if (_e.text.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('“${_e.text}”')),
        ],
        const SizedBox(height: 24),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: TextField(controller: _name, maxLength: 80, decoration: InputDecoration(labelText: t('journal.entry.rename'), hintText: title))),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: OutlinedButton(
              onPressed: _busy ? null : () => _patch({'title': _name.text.trim().isEmpty ? null : _name.text.trim()}),
              child: Text(t('journal.entry.saveTitle')),
            ),
          ),
        ]),
        Text(t('journal.entry.mood'), style: text.bodyMedium),
        const SizedBox(height: 8),
        MoodFaces(value: _e.feeling, onChanged: (v) => _patch({'mood': v})),
        if (_note != null) Semantics(liveRegion: true, child: Padding(padding: const EdgeInsets.only(top: 8), child: Text(_note!))),
        const SizedBox(height: 24),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (ready) OutlinedButton.icon(onPressed: _busy ? null : _download, icon: const Icon(Icons.download_rounded), label: Text(t('journal.entry.download'))),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: MpColors.roseText(context)),
            onPressed: _busy ? null : _delete,
            icon: const Icon(Icons.delete_outline),
            label: Text(t('journal.entry.delete')),
          ),
        ]),
        const SizedBox(height: 24),
        const Center(child: GetSupportNowButton()),
      ]),
    );
  }
}

/// Clears what this phone kept for the account (played recordings) and stops playback; used at sign-out.
Future<void> forgetJournalAudio(WidgetRef ref) => ref.read(journalAudioCacheProvider).clear().catchError((_) {});

