import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config.dart';
import '../../core/i18n.dart';
import 'app_update.dart';

enum _Step { offer, downloading, checking, permission, confirm, failed }

/// "A new version is ready": download in the app, check the file, then Android's own install dialog.
class UpdateDialog extends ConsumerStatefulWidget {
  const UpdateDialog({super.key, required this.info});
  final UpdateInfo info;

  @override
  ConsumerState<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends ConsumerState<UpdateDialog> with WidgetsBindingObserver {
  var _step = _Step.offer;
  double? _progress;
  String? _errorKey;
  File? _file;
  Completer<void>? _cancel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancel?.complete();
    super.dispose();
  }

  // Back from Android's "Allow from this source" screen: carry on by itself.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _step == _Step.permission && _file != null) {
      unawaited(_install());
    }
  }

  AppUpdater get _updater => ref.read(appUpdaterProvider);

  void _fail(String key) {
    _step = _Step.failed;
    _errorKey = key;
  }

  Future<void> _start() async {
    _cancel = Completer<void>();
    setState(() {
      _step = _Step.downloading;
      _progress = 0;
      _errorKey = null;
    });
    try {
      _file = await _updater.download(widget.info, cancel: _cancel!.future, onProgress: (p) {
        if (mounted) setState(() => _progress = p);
      });
    } on DownloadCancelled {
      return;
    } catch (e, st) {
      debugPrint('MindPulse: update download failed: $e\n$st');
      if (mounted) setState(() => _fail('update.failed'));
      return;
    }
    if (mounted) await _install();
  }

  Future<void> _install() async {
    setState(() => _step = _Step.checking);
    final outcome = await _updater.install(_file!, widget.info);
    if (!mounted) return;
    setState(() {
      switch (outcome) {
        case 'started':
          _step = _Step.confirm;
        case 'needs_permission':
          _step = _Step.permission;
        case 'bad_checksum' || 'bad_file':
          _fail('update.damaged');
          _file = null;
        case 'wrong_signature':
          _fail('update.wrongKey');
        case 'not_newer':
          _fail('update.notNewer');
        default:
          _fail('update.error');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final info = widget.info;
    final mb = info.sizeBytes == null ? null : (info.sizeBytes! / (1024 * 1024)).round();

    final (title, body, actions) = switch (_step) {
      _Step.offer => (
          t('update.title'),
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('update.body', {'version': info.version, 'build': info.build})),
            if (info.notes != null && info.notes!.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(t('update.whatsNew'), style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(info.notes!.trim()),
            ],
            if (mb != null) ...[
              const SizedBox(height: 12),
              Text(t('update.size', {'mb': mb}), style: Theme.of(context).textTheme.bodySmall)
            ],
          ]),
          [
            TextButton(
              onPressed: () {
                unawaited(_updater.snooze(info.build));
                Navigator.of(context).pop();
              },
              child: Text(t('update.later')),
            ),
            FilledButton(onPressed: _start, child: Text(t('update.now'))),
          ],
        ),
      _Step.downloading => (
          t('update.title'),
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_progress == null ? t('update.downloadingUnknown') : t('update.downloading', {'p': ((_progress ?? 0) * 100).floor()})),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: _progress),
          ]),
          [
            TextButton(
              onPressed: () {
                _cancel?.complete();
                Navigator.of(context).pop();
              },
              child: Text(t('update.cancel')),
            ),
          ],
        ),
      _Step.checking => (
          t('update.title'),
          Row(children: [
            const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3)),
            const SizedBox(width: 16),
            Expanded(child: Text(t('update.checkingFile'))),
          ]),
          <Widget>[],
        ),
      _Step.permission => (
          t('update.permTitle'),
          Text(t('update.permBody')),
          [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t('update.later'))),
            FilledButton(onPressed: () => _updater.platform.openInstallSettings(), child: Text(t('update.openSettings'))),
          ],
        ),
      _Step.confirm => (
          t('update.title'),
          Text(t('update.confirm')),
          [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t('update.close')))],
        ),
      _Step.failed => (
          t('update.title'),
          Text(t(_errorKey ?? 'update.error')),
          [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t('update.close'))),
            if (_errorKey != 'update.wrongKey' && _errorKey != 'update.notNewer') FilledButton(onPressed: _start, child: Text(t('update.tryAgain'))),
          ],
        ),
    };

    return PopScope(
      // While downloading, Back means Cancel (the download stops; nothing is half-installed).
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && _step == _Step.downloading) _cancel?.complete();
      },
      child: AlertDialog(
        title: Text(title),
        content: Semantics(liveRegion: true, child: SingleChildScrollView(child: body)),
        actions: actions,
      ),
    );
  }
}

Future<void> showUpdateDialog(BuildContext context, UpdateInfo info) =>
    showDialog<void>(context: context, barrierDismissible: false, builder: (_) => UpdateDialog(info: info));

/// Wraps the tab screens. Looks for a new version when the app opens and comes back to the front
/// (at most every few hours), and offers it only on Home: never in the middle of a game, a journal entry, a
/// conversation or music, and never over Emergency Support (which is outside the tabs).
class UpdateWatcher extends ConsumerStatefulWidget {
  const UpdateWatcher({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  /// Tests turn the watcher on off-device.
  @visibleForTesting
  static bool? debugEnabled;

  @override
  ConsumerState<UpdateWatcher> createState() => _UpdateWatcherState();
}

class _UpdateWatcherState extends ConsumerState<UpdateWatcher> with WidgetsBindingObserver {
  UpdateInfo? _pending;
  bool _showing = false;

  static bool get _enabled => UpdateWatcher.debugEnabled ?? (Platform.isAndroid && appCommit != 'dev'); // published builds only

  bool get _onHome => widget.location == '/today';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_enabled) {
      final updater = ref.read(appUpdaterProvider);
      unawaited(updater.cleanUp());
      unawaited(_check());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_enabled && state == AppLifecycleState.resumed) unawaited(_check());
  }

  @override
  void didUpdateWidget(UpdateWatcher old) {
    super.didUpdateWidget(old);
    if (old.location != widget.location) _maybeShow();
  }

  Future<void> _check() async {
    final updater = ref.read(appUpdaterProvider);
    final info = await updater.check();
    if (info == null || await updater.isSnoozed(info.build) || !mounted) return;
    _pending = info;
    _maybeShow();
  }

  void _maybeShow() {
    final info = _pending;
    if (info == null || _showing || !_onHome || !mounted) return;
    _showing = true;
    _pending = null;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await showUpdateDialog(context, info);
      _showing = false;
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Settings: the installed version and "Check for updates".
class UpdateSettingsTile extends ConsumerStatefulWidget {
  const UpdateSettingsTile({super.key});

  @override
  ConsumerState<UpdateSettingsTile> createState() => _UpdateSettingsTileState();
}

class _UpdateSettingsTileState extends ConsumerState<UpdateSettingsTile> {
  int? _build;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (Platform.isAndroid) {
      ref.read(appUpdaterProvider).currentBuild().then((b) {
        if (mounted) setState(() => _build = b);
      }).catchError((Object _) {});
    }
  }

  Future<void> _check() async {
    final t = ref.read(tProvider);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final (info, ok) = await ref.read(appUpdaterProvider).checkNow();
    if (!mounted) return;
    setState(() => _busy = false);
    if (info != null) {
      await showUpdateDialog(context, info);
    } else {
      messenger.showSnackBar(SnackBar(content: Text(ok ? t('update.upToDate') : t('update.offline'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    return ListTile(
      leading: const Icon(Icons.system_update_outlined),
      title: Text(t('update.settingsTitle')),
      subtitle: Text(t('update.installed', {'version': appVersion, 'build': _build ?? '…'})),
      trailing: _busy
          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
          : TextButton(onPressed: _check, child: Text(t('update.check'))),
      onTap: _busy ? null : _check,
    );
  }
}
