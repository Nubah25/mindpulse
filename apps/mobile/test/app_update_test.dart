// In-app updates: finds a newer build on the download page, downloads it, hands it to Android's installer, and
// offers it only on Home. (The installer side, AppUpdater.kt, checks the file and the signing key.)
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mindpulse/features/update/app_update.dart';
import 'package:mindpulse/features/update/update_prompt.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'companion_harness.dart' show loadStrings;
import 'phase4_test.dart' as h;

class FakePlatform extends UpdatePlatform {
  FakePlatform({this.build = 51, this.outcome = 'started'});
  int build;
  String outcome;
  final installed = <String>[];
  int settingsOpened = 0;
  @override
  Future<int> versionCode() async => build;
  @override
  Future<bool> canInstall() async => true;
  @override
  Future<void> openInstallSettings() async => settingsOpened++;
  @override
  Future<String> install(String path, String? sha256) async {
    installed.add(path);
    return outcome;
  }
}

final apk = List<int>.generate(5000, (i) => i % 251);
Map<String, Object?> manifest({int build = 52, int? size}) =>
    {'version': '1.0.0', 'build': build, 'commit': 'abc1234', 'apk': 'MindPulse.apk', 'sizeBytes': size ?? apk.length, 'sha256': 'x', 'notes': 'The new logo.'};

void main() {
  late Directory tmp;
  setUpAll(loadStrings);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tmp = await Directory.systemTemp.createTemp('mp-update-');
  });
  tearDown(() async {
    UpdateWatcher.debugEnabled = null;
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  AppUpdater updater(MockClient client, {FakePlatform? platform}) => AppUpdater(
        client: client,
        platform: platform ?? FakePlatform(),
        cacheDir: () async => tmp,
        manifestUrl: Uri.parse('https://mindpulse.test/download/app.json'),
      );

  group('finding a new version', () {
    test('reads the download page next to the API', () {
      expect(AppUpdater.defaultManifestUrl().path, endsWith('/download/app.json'));
      expect(AppUpdater.defaultManifestUrl().path, isNot(contains('/api/')));
    });

    test('a newer build is offered; the same or an older one is not', () async {
      for (final (published, expectOffer) in [(52, true), (51, false), (40, false)]) {
        final u = updater(MockClient((r) async => http.Response(jsonEncode(manifest(build: published)), 200)));
        final info = await u.check(force: true);
        expect(info != null, expectOffer, reason: 'published $published, installed 51');
        if (info != null) {
          expect(info.apkUrl.toString(), 'https://mindpulse.test/download/MindPulse.apk');
          expect(info.notes, 'The new logo.');
        }
      }
    });

    test('asks the server at most every few hours, and never caches the answer', () async {
      var calls = 0;
      final u = updater(MockClient((r) async {
        calls++;
        expect(r.url.queryParameters['t'], isNotNull);
        return http.Response(jsonEncode(manifest()), 200);
      }));
      expect(await u.check(), isNotNull);
      expect(await u.check(), isNull);
      expect(calls, 1);
      expect(await u.check(force: true), isNotNull);
      expect(calls, 2);
    });

    test('no connection or a broken answer is "nothing new", and Settings can tell it apart', () async {
      final off = updater(MockClient((r) async => throw const SocketException('offline')));
      expect(await off.check(force: true), isNull);
      expect((await off.checkNow()).$2, isFalse);
      final broken = updater(MockClient((r) async => http.Response('<html>', 200)));
      expect((await broken.checkNow()).$2, isFalse);
      final current = updater(MockClient((r) async => http.Response(jsonEncode(manifest(build: 51)), 200)));
      final (info, ok) = await current.checkNow();
      expect(info, isNull);
      expect(ok, isTrue);
    });

    test('"Later" hides that build for a day, not a newer one', () async {
      final u = updater(MockClient((r) async => http.Response('{}', 200)));
      await u.snooze(52);
      expect(await u.isSnoozed(52), isTrue);
      expect(await u.isSnoozed(53), isFalse);
    });
  });

  group('downloading', () {
    test('saves the APK in the app cache with progress, then the installer gets it', () async {
      final platform = FakePlatform();
      final u = updater(MockClient.streaming((r, _) async => http.StreamedResponse(Stream.fromIterable([apk.sublist(0, 2000), apk.sublist(2000)]), 200, contentLength: apk.length)), platform: platform);
      final info = UpdateInfo.fromJson(manifest(), u.manifestUrl)!;
      final progress = <double?>[];
      final file = await u.download(info, onProgress: progress.add);
      expect(await file.readAsBytes(), apk);
      expect(file.path, contains('${Platform.pathSeparator}updates${Platform.pathSeparator}MindPulse-52.apk'));
      expect(progress.last, 1.0);
      expect(await u.install(file, info), 'started');
      expect(platform.installed.single, file.path);
    });

    test('an incomplete download is thrown away', () async {
      final u = updater(MockClient.streaming((r, _) async => http.StreamedResponse(Stream.value(apk.sublist(0, 100)), 200)));
      final info = UpdateInfo.fromJson(manifest(), u.manifestUrl)!;
      await expectLater(u.download(info, attempts: 1), throwsA(isA<HttpException>()));
      expect(Directory('${tmp.path}/updates').listSync(), isEmpty);
    });

    test('a dropped connection carries on from where it stopped (Range), not from zero', () async {
      final ranges = <String?>[];
      final u = updater(MockClient.streaming((r, _) async {
        ranges.add(r.headers['range']);
        if (ranges.length == 1) {
          // 3000 bytes, then the connection drops.
          final c = StreamController<List<int>>();
          c.add(apk.sublist(0, 3000));
          c.addError(http.ClientException('Connection closed while receiving data'));
          unawaited(c.close());
          return http.StreamedResponse(c.stream, 200, contentLength: apk.length);
        }
        return http.StreamedResponse(Stream.value(apk.sublist(3000)), 206, contentLength: apk.length - 3000);
      }));
      final info = UpdateInfo.fromJson(manifest(), u.manifestUrl)!;
      final file = await u.download(info);
      expect(ranges, [null, 'bytes=3000-']);
      expect(await file.readAsBytes(), apk);
    });

    test('a server that ignores Range sends the whole file again, and it is not doubled', () async {
      var calls = 0;
      final u = updater(MockClient.streaming((r, _) async {
        calls++;
        if (calls == 1) {
          final c = StreamController<List<int>>();
          c.add(apk.sublist(0, 1234));
          c.addError(http.ClientException('dropped'));
          unawaited(c.close());
          return http.StreamedResponse(c.stream, 200, contentLength: apk.length);
        }
        return http.StreamedResponse(Stream.value(apk), 200, contentLength: apk.length);
      }));
      final info = UpdateInfo.fromJson(manifest(), u.manifestUrl)!;
      expect(await (await u.download(info)).readAsBytes(), apk);
    });

    test('a connection that keeps failing gives up after a few tries and leaves nothing behind', () async {
      var calls = 0;
      final u = updater(MockClient.streaming((r, _) async {
        calls++;
        throw const SocketException('offline');
      }));
      final info = UpdateInfo.fromJson(manifest(), u.manifestUrl)!;
      await expectLater(u.download(info, attempts: 2), throwsA(isA<SocketException>()));
      expect(calls, 2);
      expect(Directory('${tmp.path}/updates').listSync(), isEmpty);
    });

    test('Cancel stops the download and leaves nothing behind', () async {
      final stream = StreamController<List<int>>();
      final u = updater(MockClient.streaming((r, _) async => http.StreamedResponse(stream.stream, 200, contentLength: apk.length)));
      final info = UpdateInfo.fromJson(manifest(), u.manifestUrl)!;
      final cancel = Completer<void>();
      final run = u.download(info, cancel: cancel.future);
      stream.add(apk.sublist(0, 1000));
      await Future<void>.delayed(Duration.zero);
      cancel.complete();
      await expectLater(run, throwsA(isA<DownloadCancelled>()));
      expect(Directory('${tmp.path}/updates').listSync(), isEmpty);
      await stream.close();
    });

    test('a finished download is reused, and installed ones are cleaned up', () async {
      var calls = 0;
      final platform = FakePlatform();
      final u = updater(MockClient.streaming((r, _) async {
        calls++;
        return http.StreamedResponse(Stream.value(apk), 200, contentLength: apk.length);
      }), platform: platform);
      final info = UpdateInfo.fromJson(manifest(), u.manifestUrl)!;
      await u.download(info);
      await u.download(info);
      expect(calls, 1);
      platform.build = 52; // now installed
      await u.cleanUp();
      expect(Directory('${tmp.path}/updates').listSync(), isEmpty);
    });
  });

  group('the prompt', () {
    UpdateInfo info() => UpdateInfo.fromJson(manifest(), Uri.parse('https://mindpulse.test/download/app.json'))!;

    testWidgets('offered on Home with what is new and that data stays; Later snoozes it', (tester) async {
      UpdateWatcher.debugEnabled = true;
      final u = _ScriptedUpdater(info());
      await h.pumpScreen(tester, h.FakeApi(), const UpdateWatcher(location: '/today', child: Text('HOME')), overrides: [appUpdaterProvider.overrideWithValue(u)]);
      await tester.pumpAndSettle();
      expect(find.text('A new version of MindPulse is ready'), findsOneWidget);
      expect(find.textContaining('Your account, Safe Box, playlists and settings stay exactly as they are'), findsOneWidget);
      expect(find.text('The new logo.'), findsOneWidget);
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      expect(find.text('A new version of MindPulse is ready'), findsNothing);
      expect(u.snoozed, [52]);
    });

    testWidgets('never in the middle of something: only once the person is on Home', (tester) async {
      UpdateWatcher.debugEnabled = true;
      final u = _ScriptedUpdater(info());
      final location = ValueNotifier('/games');
      await h.pumpScreen(
        tester,
        h.FakeApi(),
        ValueListenableBuilder<String>(valueListenable: location, builder: (_, l, __) => UpdateWatcher(location: l, child: const Text('APP'))),
        overrides: [appUpdaterProvider.overrideWithValue(u)],
      );
      await tester.pumpAndSettle();
      expect(find.text('A new version of MindPulse is ready'), findsNothing);
      location.value = '/chat';
      await tester.pumpAndSettle();
      expect(find.text('A new version of MindPulse is ready'), findsNothing);
      location.value = '/today';
      await tester.pumpAndSettle();
      expect(find.text('A new version of MindPulse is ready'), findsOneWidget);
    });

    testWidgets('a snoozed build is not offered again', (tester) async {
      UpdateWatcher.debugEnabled = true;
      final u = _ScriptedUpdater(info())..snoozedBuilds.add(52);
      await h.pumpScreen(tester, h.FakeApi(), const UpdateWatcher(location: '/today', child: Text('HOME')), overrides: [appUpdaterProvider.overrideWithValue(u)]);
      await tester.pumpAndSettle();
      expect(find.text('A new version of MindPulse is ready'), findsNothing);
    });

    for (final (outcome, expected, retry) in [
      ('started', 'Android will now ask you to confirm. Tap “Update”. MindPulse closes for a moment while it updates; then open it again.', false),
      ('needs_permission', 'To install updates, Android needs your permission once. Turn on “Allow from this source” for MindPulse, then come back here.', false),
      ('bad_checksum', 'The downloaded file was damaged. Please try again.', true),
      ('wrong_signature', "This update can't be installed over your app. Please contact the MindPulse team — don't uninstall the app.", false),
    ]) {
      testWidgets('Update now → download → installer says "$outcome"', (tester) async {
        final u = _ScriptedUpdater(info(), outcome: outcome);
        await h.pumpScreen(tester, h.FakeApi(), Builder(builder: (c) => TextButton(onPressed: () => showUpdateDialog(c, info()), child: const Text('open'))), overrides: [appUpdaterProvider.overrideWithValue(u)]);
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Update now'));
        await tester.pumpAndSettle();
        expect(u.downloads, 1);
        expect(u.installs, 1);
        expect(find.text(expected), findsOneWidget);
        expect(find.text('Try again'), retry ? findsOneWidget : findsNothing);
        if (outcome == 'needs_permission') {
          await tester.tap(find.text('Open settings'));
          await tester.pump();
          expect(u.fake.settingsOpened, 1);
          // Coming back from Android's settings carries on by itself.
          u.outcome = 'started';
          tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
          tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await tester.pumpAndSettle();
          expect(u.installs, 2);
          expect(find.textContaining('Android will now ask you to confirm'), findsOneWidget);
        }
      });
    }

    testWidgets('a failed download says so and can be tried again', (tester) async {
      final u = _ScriptedUpdater(info())..failDownload = true;
      await h.pumpScreen(tester, h.FakeApi(), Builder(builder: (c) => TextButton(onPressed: () => showUpdateDialog(c, info()), child: const Text('open'))), overrides: [appUpdaterProvider.overrideWithValue(u)]);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Update now'));
      await tester.pumpAndSettle();
      expect(find.text("The update couldn't be downloaded. Check your connection and try again."), findsOneWidget);
      u.failDownload = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Android will now ask you to confirm'), findsOneWidget);
    });

    test('the update texts exist in English and Bangla', () {
      final en = (jsonDecode(File('assets/i18n/en.json').readAsStringSync()) as Map)['update'] as Map;
      final bn = (jsonDecode(File('assets/i18n/bn.json').readAsStringSync()) as Map)['update'] as Map;
      expect(bn.keys.toSet(), en.keys.toSet());
    });
  });
}

/// The updater with the network and Android replaced, for the dialog and watcher tests.
class _ScriptedUpdater extends AppUpdater {
  _ScriptedUpdater(this.info, {this.outcome = 'started'}) : fake = FakePlatform(), super(platform: FakePlatform(), cacheDir: () async => Directory.systemTemp);
  final UpdateInfo info;
  final FakePlatform fake;
  String outcome;
  bool failDownload = false;
  int downloads = 0, installs = 0;
  final snoozed = <int>[];
  final snoozedBuilds = <int>{};

  @override
  UpdatePlatform get platform => fake;
  @override
  Future<UpdateInfo?> check({bool force = false}) async => info;
  @override
  Future<void> cleanUp() async {}
  @override
  Future<void> snooze(int build) async => snoozed.add(build);
  @override
  Future<bool> isSnoozed(int build) async => snoozedBuilds.contains(build);
  @override
  Future<File> download(UpdateInfo info, {void Function(double? progress)? onProgress, Future<void>? cancel, int attempts = 4}) async {
    downloads++;
    onProgress?.call(0.5);
    if (failDownload) throw const HttpException('offline');
    onProgress?.call(1);
    return File('MindPulse-${info.build}.apk');
  }

  @override
  Future<String> install(File apk, UpdateInfo info) async {
    installs++;
    return outcome;
  }
}
