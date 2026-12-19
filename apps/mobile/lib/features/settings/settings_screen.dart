import '../update/update_prompt.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/config.dart';
import '../../core/i18n.dart';
import '../../core/session.dart';
import '../journal/voice_pending.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../medicine/dose_notifications.dart';
import '../music/music_api.dart';
import '../weekly_progress/wp_widgets.dart';
import '../safebox/safebox_store.dart';
import 'forget_account.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  /// The phone changes at once; if the account can't be told (it decides the language of messages), say so.
  Future<void> _update(BuildContext context, WidgetRef ref, Map<String, Object> fields) async {
    final t = ref.read(tProvider);
    final messenger = ScaffoldMessenger.of(context);
    final session = ref.read(sessionProvider.notifier);
    try {
      session.setMe(await ref.read(apiProvider).updateProfileFields(fields));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(e, t))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final mode = ref.watch(themeModeProvider);

    return ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 100), children: [
      Text(t('settings.title'), style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 20),
      Text(t('settings.language'), style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      SegmentedButton<String>(
        segments: const [ButtonSegment(value: 'en', label: Text('English')), ButtonSegment(value: 'bn', label: Text('বাংলা'))],
        selected: {lang},
        onSelectionChanged: (s) {
          ref.read(localeProvider.notifier).set(s.first);
          _update(context, ref, {'language': s.first});
        },
      ),
      const SizedBox(height: 20),
      Text(t('settings.theme'), style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      SegmentedButton<ThemeMode>(
        segments: [
          ButtonSegment(value: ThemeMode.light, label: Text(t('settings.light'))),
          ButtonSegment(value: ThemeMode.dark, label: Text(t('settings.dark'))),
          ButtonSegment(value: ThemeMode.system, label: Text(t('settings.system'))),
        ],
        selected: {mode},
        onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).set(s.first),
      ),
      const SizedBox(height: 20),
      const SizedBox(height: 16),
      const Disclaimer(),
      const SizedBox(height: 24),
      OutlinedButton(
        style: OutlinedButton.styleFrom(foregroundColor: MpColors.roseText(context)),
        onPressed: () => confirmSignOut(context, ref),
        child: Text(t('common.signOut')),
      ),
      const SizedBox(height: 24),
      const WeeklyReminderSettings(),
      const _CompanionMemory(),
      const _MusicHistory(),
      const SizedBox(height: 16),
      const _VoiceNotes(),
      const SizedBox(height: 16),
      const _DownloadData(),
      const SizedBox(height: 16),
      const _DeleteAccount(),
      const SizedBox(height: 16),
      const UpdateSettingsTile(),
      const SizedBox(height: 8),
      Text('MindPulse $appVersion · ${appCommit.length > 7 ? appCommit.substring(0, 7) : appCommit}', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}

final companionMemoryProvider = FutureProvider.autoDispose<List<CompanionMemory>>((ref) async => (await ref.read(apiProvider).chat.listCompanionMemory()) ?? const []);

/// What the AI companion remembers (things the person told it) — visible and erasable by them only.
class _CompanionMemory extends ConsumerWidget {
  const _CompanionMemory();

  Future<void> _forget(BuildContext context, WidgetRef ref, Future<void> Function() remove) async {
    final t = ref.read(tProvider);
    final messenger = ScaffoldMessenger.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await remove();
      container.invalidate(companionMemoryProvider);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(e, t))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final memory = ref.watch(companionMemoryProvider);
    final items = memory.valueOrNull ?? const [];
    final api = ref.read(apiProvider).chat;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t('settings.memoryTitle'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 4),
          Text(t('settings.memoryBody'), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          if (memory.hasError && !memory.hasValue)
            ErrorBanner(friendlyError(memory.error!, t), onRetry: () => ref.invalidate(companionMemoryProvider))
          else if (items.isEmpty && memory.hasValue)
            Text(t('settings.memoryEmpty')),
          for (final m in items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(m.fact),
              trailing: TextButton(
                onPressed: () => _forget(context, ref, () => api.forgetCompanionMemory(m.id)),
                child: Text(t('settings.forget')),
              ),
            ),
          if (items.isNotEmpty)
            OutlinedButton(
              onPressed: () => _forget(context, ref, api.clearCompanionMemory),
              child: Text(t('settings.forgetAll')),
            ),
        ]),
      ),
    );
  }
}

/// "Delete my data" (spec §9.5): password + typed confirmation. Removes everything on the server,
/// then the Safe Box and dose reminders on this phone.
/// Hands a file to the phone's share sheet (save to Files, Drive, email…). Tests replace it.
final shareFileProvider = Provider<Future<void> Function(List<int> bytes, String name, String mimeType)>(
  (ref) => (bytes, name, mimeType) => SharePlus.instance.share(
        ShareParams(files: [XFile.fromData(Uint8List.fromList(bytes), mimeType: mimeType, name: name)], fileNameOverrides: [name]),
      ),
);

/// "Download my data": everything kept about the person, as one JSON file, through the share sheet.
/// How voice notes are kept: recordings, never turned into text, deletable any time.
class _VoiceNotes extends ConsumerWidget {
  const _VoiceNotes();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t('settings.voiceTitle'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 6),
          Text(t('settings.voiceBody')),
          Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => context.go('/journal'), child: Text(t('settings.voiceOpen')))),
        ]),
      ),
    );
  }
}

class _DownloadData extends ConsumerStatefulWidget {
  const _DownloadData();

  @override
  ConsumerState<_DownloadData> createState() => _DownloadDataState();
}

class _DownloadDataState extends ConsumerState<_DownloadData> {
  bool _busy = false, _done = false;
  String? _error;

  Future<void> _download() async {
    final t = ref.read(tProvider);
    final share = ref.read(shareFileProvider);
    setState(() {
      _busy = true;
      _done = false;
      _error = null;
    });
    try {
      final (name, bytes) = await ref.read(apiProvider).myData();
      await share(bytes, name, 'application/json');
      if (mounted) setState(() => _done = true);
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e, t));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t('settings.exportTitle'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 6),
          Text(t('settings.exportBody')),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: _busy ? null : _download, child: Text(_busy ? t('settings.exporting') : t('settings.exportButton'))),
          if (_done) ...[const SizedBox(height: 8), Semantics(liveRegion: true, child: Text(t('settings.exportDone')))],
          if (_error != null) ...[const SizedBox(height: 8), ErrorBanner(_error!)],
        ]),
      ),
    );
  }
}

class _DeleteAccount extends ConsumerStatefulWidget {
  const _DeleteAccount();

  @override
  ConsumerState<_DeleteAccount> createState() => _DeleteAccountState();
}

class _DeleteAccountState extends ConsumerState<_DeleteAccount> {
  final _password = TextEditingController();
  final _typed = TextEditingController();
  bool _open = false, _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _typed.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final t = ref.read(tProvider);
    setState(() {
      _busy = true;
      _error = null;
    });
    // Held on to now: once the account is gone these belong to nobody.
    final safebox = ref.read(safeboxStoreProvider);
    final doses = ref.read(doseNotifierProvider);
    final prefs = ref.read(prefsProvider);
    final me = ref.read(sessionProvider).valueOrNull?.id;
    try {
      await ref.read(sessionProvider.notifier).deleteAccount(_password.text);
      // Server data is gone; now this device's private copies.
      await safebox.clear();
      await doses.clear();
      if (me != null) await forgetAccountOnPhone(prefs, me);
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e, t));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final ready = _password.text.isNotEmpty && _typed.text.trim() == t('settings.deleteWord');
    return Card(
      color: MpColors.roseLight,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t('settings.deleteAccount'), style: const TextStyle(color: MpColors.rose, fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 6),
          Text(t('settings.deleteBody')),
          const SizedBox(height: 4),
          Text(t('settings.deletePhoneNote'), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          if (!_open)
            OutlinedButton(style: OutlinedButton.styleFrom(foregroundColor: MpColors.rose), onPressed: () => setState(() => _open = true), child: Text('${t('settings.deleteAccount')}…'))
          else ...[
            TextField(controller: _password, obscureText: true, decoration: InputDecoration(labelText: t('settings.deletePassword')), onChanged: (_) => setState(() {})),
            const SizedBox(height: 8),
            TextField(controller: _typed, autocorrect: false, decoration: InputDecoration(labelText: t('settings.deleteType')), onChanged: (_) => setState(() {})),
            if (_error != null) ...[const SizedBox(height: 8), ErrorBanner(_error!)],
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: MpColors.rose),
              onPressed: ready && !_busy ? _delete : null,
              child: Text(_busy ? t('settings.deleting') : t('settings.deleteButton')),
            ),
            TextButton(onPressed: _busy ? null : () => setState(() => _open = false), child: Text(t('common.cancel'))),
          ],
        ]),
      ),
    );
  }
}

/// Delete listening sessions and song ratings (favourites and playlists stay).
class _MusicHistory extends ConsumerWidget {
  const _MusicHistory();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t('music.history.title'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 4),
          Text(t('music.history.body'), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  content: Text(t('music.history.confirm')),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('common.cancel'))),
                    FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('common.delete'))),
                  ],
                ),
              );
              if (ok != true) return;
              final messenger = ScaffoldMessenger.of(context);
              try {
                await ref.read(musicRepoProvider).deleteHistory();
                ref.invalidate(musicInsightProvider);
                messenger.showSnackBar(SnackBar(content: Text(t('music.history.done'))));
              } catch (e) {
                messenger.showSnackBar(SnackBar(content: Text(friendlyError(e, t))));
              }
            },
            child: Text(t('music.history.delete')),
          ),
        ]),
      ),
    );
  }
}
