// Sign-up sends the chosen files even though the screen is replaced as soon as the account exists; signing out
// removes the phone's reminders; Back goes Home before it leaves the app; picked photos leave no copy behind.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
// ignore: implementation_imports
import 'package:file_picker/src/platform/file_picker_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:mindpulse/core/realtime.dart';
import 'package:mindpulse/core/session.dart';
import 'package:mindpulse/features/auth/signup_screen.dart';
import 'package:mindpulse/features/home/home_shell.dart';
import 'package:mindpulse/features/journal/voice_pending.dart';
import 'package:mindpulse/features/journal/voice_queue.dart';
import 'package:mindpulse/features/medicine/dose_notifications.dart';
import 'package:mindpulse/features/medicine/medicine_screen.dart';
import 'package:mindpulse/features/music/player.dart';
import 'package:mindpulse/features/safebox/safebox_add.dart';
import 'package:mindpulse/features/weekly_progress/wp_widgets.dart';

import 'companion_harness.dart' show loadStrings;
import 'music_test.dart' show FakeAudio;
import 'phase4_test.dart' as h;
import 'voice_journal_test.dart' show MemoryVoiceStore;

class _OneFile extends FilePickerPlatform {
  @override
  Future<FilePickerResult?> pickFiles({String? dialogTitle, String? initialDirectory, FileType type = FileType.any, List<String>? allowedExtensions, Function(FilePickerStatus)? onFileLoading, int compressionQuality = 0, bool allowMultiple = false, bool withData = false, bool withReadStream = false, bool lockParentWindow = false, bool readSequential = false, bool cancelUploadOnWindowBlur = true}) async =>
      FilePickerResult([PlatformFile(name: 'rx.pdf', size: 3, bytes: Uint8List.fromList([1, 2, 3]))]);
}

void main() {
  setUpAll(loadStrings);

  for (final fails in [false, true]) {
    testWidgets('sign-up ${fails ? 'says so when a chosen prescription could not be sent' : 'sends the chosen prescription although the screen has moved on'}', (tester) async {
      FilePickerPlatform.instance = _OneFile();
      final api = h.FakeApi();
      api.routes['POST /auth/register'] = (_) => {'accessToken': 'a', 'refreshToken': 'b', 'user': {'id': 'u9', 'email': 'new@test.dev', 'role': 'patient', 'onboarded': false}};
      api.routes['GET /me/profile'] = (_) => {'id': 'u9', 'email': 'new@test.dev', 'role': 'patient', 'onboarded': false, 'currentMedicines': <String>[], 'emergencyContacts': <Object>[]};
      api.routes['PUT /me/reminders/weekly'] = (_) async {
        await Future<void>.delayed(const Duration(milliseconds: 300)); // the screen is gone by the time this answers
        return {'day': 0, 'time': '20:00', 'pushEnabled': true, 'timezone': 'Asia/Dhaka'};
      };
      api.routes['POST /medicine/uploads'] = (_) => fails ? throw http.ClientException('offline') : {'id': 'up1'};
      await h.pumpScreen(tester, api, Consumer(builder: (_, ref, __) => ref.watch(sessionProvider).valueOrNull == null ? const SignupScreen() : const Text('SCREENING')), size: const Size(900, 3200));

      await tester.tap(find.text('Add prescription (photo or PDF)'));
      await tester.pumpAndSettle();
      expect(find.text('rx.pdf'), findsOneWidget);
      for (final (label, text) in [('Full name', 'New Person'), ('Age', '22'), ('Email', 'new@test.dev'), ('Password', 'Passw0rd!x'), ('Name', 'Riya'), ('Relationship', 'Sister'), ('Phone', '+8801700000000')]) {
        await tester.enterText(find.widgetWithText(TextFormField, label).first, text);
      }
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();
      await tester.tap(find.text('Create Account'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(find.text('SCREENING'), findsOneWidget);
      expect(api.requests.where((r) => r.url.path.endsWith('/medicine/uploads')), hasLength(1), reason: jsonEncode([for (final r in api.requests) r.url.path]));
      expect(find.textContaining("a prescription file wasn't sent"), fails ? findsOneWidget : findsNothing);
      await tester.pumpAndSettle(const Duration(seconds: 10));
    });
  }

  testWidgets('Back from a tab goes Home instead of closing the app', (tester) async {
    await h.pumpScreen(
      tester,
      h.FakeApi(),
      Builder(builder: (c) => TextButton(onPressed: () => c.go('/journal'), child: const Text('open'))),
      size: const Size(393, 852),
      overrides: [
        realtimeProvider.overrideWith((ref) {}),
        doseReminderSyncProvider.overrideWith((ref) async {}),
        weeklyReminderSyncProvider.overrideWith((ref) async {}),
        audioBackendProvider.overrideWithValue(FakeAudio()),
      ],
      routes: [
        ShellRoute(
          builder: (_, s, child) => HomeShell(location: s.matchedLocation, child: child),
          routes: [
            GoRoute(path: '/today', builder: (_, __) => const Text('HOME SCREEN')),
            GoRoute(path: '/journal', builder: (_, __) => const Text('JOURNAL SCREEN')),
          ],
        ),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('JOURNAL SCREEN'), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('HOME SCREEN'), findsOneWidget);
  });

  testWidgets('signing out removes the reminders, so the next person never sees the medicine names', (tester) async {
    final reminders = NoopDoseNotifier();
    await h.pumpScreen(
      tester,
      h.FakeApi(),
      Consumer(builder: (c, ref, _) => TextButton(onPressed: () => confirmSignOut(c, ref), child: const Text('out'))),
      overrides: [doseNotifierProvider.overrideWithValue(reminders), voiceNoteStoreProvider.overrideWithValue(MemoryVoiceStore())],
    );
    await tester.tap(find.text('out'));
    await tester.pumpAndSettle();
    expect(reminders.cleared, isTrue);
  });

  test('both copies made by the photo picker are removed, and nothing else', () async {
    final dir = await Directory.systemTemp.createTemp('mp_picker');
    addTearDown(() => dir.delete(recursive: true));
    final copy = await Directory('${dir.path}/6c97b486-59e6-4e13-87c4-61c859c18327').create();
    await File('${copy.path}/beach.png').writeAsBytes(Uint8List(3));
    await File('${dir.path}/scaled_beach.png').writeAsBytes(Uint8List(3));
    await File('${dir.path}/other.bin').writeAsBytes(Uint8List(3));
    await Directory('${dir.path}/libCachedImageData').create();
    await removePickerCopies(dir);
    expect(dir.listSync().map((f) => f.path.split(RegExp(r'[\\/]')).last).toSet(), {'other.bin', 'libCachedImageData'});
  });
}
