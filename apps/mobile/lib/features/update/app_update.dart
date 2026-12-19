import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config.dart';

/// What the download page publishes (…/download/app.json) for the newest Android build.
class UpdateInfo {
  const UpdateInfo({required this.build, required this.version, required this.apkUrl, this.sizeBytes, this.sha256, this.notes});

  final int build;
  final String version;
  final Uri apkUrl;
  final int? sizeBytes;
  final String? sha256;
  final String? notes;

  static UpdateInfo? fromJson(Map<String, dynamic> j, Uri base) {
    final build = j['build'];
    if (build is! int) return null;
    return UpdateInfo(
      build: build,
      version: (j['version'] as String?) ?? '',
      apkUrl: base.resolve((j['apk'] as String?) ?? 'MindPulse.apk'),
      sizeBytes: j['sizeBytes'] is int ? j['sizeBytes'] as int : null,
      sha256: j['sha256'] as String?,
      notes: j['notes'] as String?,
    );
  }
}

/// The phone side: the installed build number and Android's installer (MainActivity → AppUpdater.kt).
class UpdatePlatform {
  const UpdatePlatform();
  static const _ch = MethodChannel('mindpulse/updater');

  Future<int> versionCode() async => (await _ch.invokeMethod<int>('versionCode')) ?? 0;
  Future<bool> canInstall() async => (await _ch.invokeMethod<bool>('canInstall')) ?? false;
  Future<void> openInstallSettings() => _ch.invokeMethod<void>('openInstallSettings');

  /// started | needs_permission | bad_checksum | wrong_signature | not_newer | bad_file | error
  Future<String> install(String path, String? sha256) async => (await _ch.invokeMethod<String>('install', {'path': path, 'sha256': sha256})) ?? 'error';
}

class DownloadCancelled implements Exception {}

/// Finds, downloads and installs new versions of the app published on the download page.
/// The app's data stays: an update signed with the same key installs over the app, like a Play Store update.
class AppUpdater {
  AppUpdater(
      {http.Client? client, UpdatePlatform? platform, Future<Directory> Function()? cacheDir, Uri? manifestUrl, this.checkEvery = const Duration(hours: 6)})
      : _client = client ?? http.Client(),
        _platform = platform ?? const UpdatePlatform(),
        _cacheDir = cacheDir ?? getTemporaryDirectory,
        manifestUrl = manifestUrl ?? defaultManifestUrl();

  final http.Client _client;
  final UpdatePlatform _platform;
  final Future<Directory> Function() _cacheDir;
  final Uri manifestUrl;
  final Duration checkEvery;

  static const _lastCheckKey = 'mp.update.lastCheck';
  static const _snoozeKey = 'mp.update.snooze';
  static const snoozeFor = Duration(hours: 24);

  /// The website that serves the APK: the API's address without /api/v1.
  static Uri defaultManifestUrl() {
    if (updateManifestUrl.isNotEmpty) return Uri.parse(updateManifestUrl);
    final api = Uri.parse(apiBaseUrl);
    final path = api.path.replaceFirst(RegExp(r'/api/v\d+/?$'), '');
    return api.replace(path: '$path/download/app.json', query: null);
  }

  UpdatePlatform get platform => _platform;

  Future<int> currentBuild() => _platform.versionCode();

  /// The newer build, if there is one. Unless [force], asks the server at most every [checkEvery].
  /// Never throws: no connection simply means "nothing new right now".
  Future<UpdateInfo?> check({bool force = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!force && now - (prefs.getInt(_lastCheckKey) ?? 0) < checkEvery.inMilliseconds) return null;
    return (await checkNow()).$1;
  }

  /// Settings → Check for updates: (the newer build or null, whether the server could be reached).
  Future<(UpdateInfo?, bool)> checkNow() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    try {
      final res =
          await _client.get(manifestUrl.replace(queryParameters: {'t': '$now'}), headers: {'cache-control': 'no-cache'}).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return (null, false);
      await prefs.setInt(_lastCheckKey, now);
      final info = UpdateInfo.fromJson(jsonDecode(res.body) as Map<String, dynamic>, manifestUrl);
      if (info == null) return (null, false);
      final current = await currentBuild();
      return (info.build > current ? info : null, true);
    } catch (e) {
      debugPrint('MindPulse: update check skipped (${e.runtimeType})');
      return (null, false);
    }
  }

  /// "Later": don't offer this build again for a day (Settings → Check for updates still finds it).
  Future<void> snooze(int build) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_snoozeKey, '$build:${DateTime.now().add(snoozeFor).millisecondsSinceEpoch}');
  }

  Future<bool> isSnoozed(int build) async {
    final s = (await SharedPreferences.getInstance()).getString(_snoozeKey);
    final parts = s?.split(':');
    if (parts == null || parts.length != 2 || int.tryParse(parts[0]) != build) return false;
    return DateTime.now().millisecondsSinceEpoch < (int.tryParse(parts[1]) ?? 0);
  }

  Future<Directory> _dir() async {
    final d = Directory('${(await _cacheDir()).path}${Platform.pathSeparator}updates');
    await d.create(recursive: true);
    return d;
  }

  /// Downloads the APK into the app's cache (no storage permission needed). [onProgress] gets 0..1, or null when
  /// the size is unknown. Completes with the file; throws [DownloadCancelled] if [cancel] completes first.
  /// A dropped connection is retried (up to [attempts] times in all), carrying on from where it stopped when the
  /// server allows it (HTTP Range), so one hiccup on a phone network doesn't waste a 70 MB download.
  Future<File> download(UpdateInfo info, {void Function(double? progress)? onProgress, Future<void>? cancel, int attempts = 4}) async {
    final dir = await _dir();
    final file = File('${dir.path}${Platform.pathSeparator}MindPulse-${info.build}.apk');
    if (await file.exists() && info.sizeBytes != null && await file.length() == info.sizeBytes) {
      onProgress?.call(1);
      return file; // already downloaded earlier
    }
    final part = File('${file.path}.part');
    if (await part.exists()) await part.delete();
    var cancelled = false;
    unawaited(cancel?.then((_) => cancelled = true));
    Object? lastError;
    for (var attempt = 0; attempt < attempts; attempt++) {
      if (cancelled) break;
      if (attempt > 0) await Future<void>.delayed(Duration(seconds: attempt));
      try {
        await _fetchInto(part, info, onProgress: onProgress, cancel: cancel, isCancelled: () => cancelled);
        lastError = null;
        break;
      } on DownloadCancelled {
        cancelled = true;
        break;
      } catch (e) {
        lastError = e;
        debugPrint('MindPulse: update download interrupted (attempt ${attempt + 1}): $e');
      }
    }
    if (cancelled) {
      await part.delete().catchError((_) => part);
      throw DownloadCancelled();
    }
    if (lastError != null) {
      await part.delete().catchError((_) => part);
      throw lastError;
    }
    final got = await part.length();
    if (info.sizeBytes != null && got != info.sizeBytes) {
      await part.delete().catchError((_) => part);
      throw const HttpException('download incomplete');
    }
    if (await file.exists()) await file.delete();
    return part.rename(file.path);
  }

  /// One try: asks for the rest of the file (or all of it) and appends to [part].
  Future<void> _fetchInto(File part, UpdateInfo info, {void Function(double?)? onProgress, Future<void>? cancel, required bool Function() isCancelled}) async {
    var have = await part.exists() ? await part.length() : 0;
    final total = info.sizeBytes;
    if (total != null && have >= total) return;
    final req = http.Request('GET', info.apkUrl);
    if (have > 0) req.headers['range'] = 'bytes=$have-';
    final res = await _client.send(req);
    if (have > 0 && res.statusCode == 200) {
      have = 0; // the server sent the whole file again: start over
      await part.writeAsBytes(const []);
    } else if (res.statusCode != 200 && res.statusCode != 206) {
      throw HttpException('download failed (${res.statusCode})');
    }
    final size = total ?? (res.contentLength == null ? null : have + res.contentLength!);
    final sink = part.openWrite(mode: FileMode.append);
    var got = have;
    final done = Completer<void>();
    late StreamSubscription<List<int>> sub;
    sub = res.stream.listen(
      (chunk) {
        sink.add(chunk);
        got += chunk.length;
        onProgress?.call(size == null || size == 0 ? null : (got / size).clamp(0, 1).toDouble());
      },
      onError: (Object e) => done.isCompleted ? null : done.completeError(e),
      onDone: () => done.isCompleted ? null : done.complete(),
      cancelOnError: true,
    );
    unawaited(cancel?.then((_) async {
      if (done.isCompleted) return;
      await sub.cancel();
      done.completeError(DownloadCancelled());
    }));
    try {
      await done.future;
    } finally {
      await sink.close();
    }
    if (isCancelled()) throw DownloadCancelled();
    if (total != null && got < total) throw const HttpException('connection closed early');
  }

  /// Hands the file to Android's installer after checking it (see AppUpdater.kt).
  Future<String> install(File apk, UpdateInfo info) => _platform.install(apk.path, info.sha256);

  /// Removes downloaded updates that are installed now (or older).
  Future<void> cleanUp() async {
    try {
      final dir = await _dir();
      final current = await currentBuild();
      await for (final f in dir.list()) {
        final m = RegExp(r'MindPulse-(\d+)\.apk(\.part)?$').firstMatch(f.path);
        if (m == null) continue;
        if ((int.tryParse(m.group(1)!) ?? 0) <= current || m.group(2) != null) await f.delete();
      }
    } catch (e) {
      debugPrint('MindPulse: update clean-up skipped (${e.runtimeType})');
    }
  }
}

final appUpdaterProvider = Provider<AppUpdater>((ref) => AppUpdater());
