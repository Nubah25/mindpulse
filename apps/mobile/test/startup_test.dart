// Opening the app: it must always reach a usable screen — never a spinner forever, never a blank screen —
// even when secure storage fails or stalls, or the network is slow or down.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mindpulse_api/api.dart' show Me;
import 'package:mindpulse/core/router.dart';
import 'package:mindpulse/core/secure_storage.dart';
import 'package:mindpulse/core/session.dart';
import 'package:mindpulse/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ThrowingStore implements TokenStore {
  @override
  Future<String?> read() async => throw PlatformException(code: 'Exception', message: 'javax.crypto.AEADBadTagException');
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> clear() async {}
}

class _HangingStore implements TokenStore {
  @override
  Future<String?> read() => Completer<String?>().future; // never answers
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> clear() async {}
}

class _SavedSession implements TokenStore {
  @override
  Future<String?> read() async => 'saved-refresh-token';
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> clear() async {}
}

/// Reads the session the way the app does at launch; fake time moves on while we wait.
Future<AsyncValue<Me?>> launch(WidgetTester tester, TokenStore store, {http.Client? client, ProfileCache? cache, void Function(ProviderContainer)? then}) async {
  final api = Api(basePath: 'http://test/api/v1', store: store, inner: client ?? MockClient((_) async => http.Response('{}', 500)));
  final container = ProviderContainer(overrides: [apiProvider.overrideWithValue(api), if (cache != null) profileCacheProvider.overrideWithValue(cache)]);
  addTearDown(container.dispose);
  container.listen(sessionProvider, (_, __) {});
  then?.call(container);
  for (var i = 0; i < 60 && container.read(sessionProvider).isLoading; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
  return container.read(sessionProvider);
}

/// The profile kept on the phone from last time.
class _SavedProfile implements ProfileCache {
  _SavedProfile(this.me);
  Me? me;
  @override
  Future<Me?> read() async => me;
  @override
  Future<void> write(Me? v) async => me = v;
}

/// Like the real one: cleared when the server ends the session.
class _OneSession implements TokenStore {
  String? token = 'saved-refresh-token';
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String t) async => token = t;
  @override
  Future<void> clear() async => token = null;
}

Me _me([String email = 'ayesha@demo.test']) => Me(id: 'u1', email: email, role: 'patient', onboarded: true);

void main() {
  group('a saved session and profile', () {
    testWidgets('opened without a connection → straight into the app (the Safe Box works offline)', (tester) async {
      late ProviderContainer c;
      final s = await launch(tester, _OneSession(), client: MockClient((_) async => throw http.ClientException('offline')), cache: _SavedProfile(_me()), then: (x) => c = x);
      expect(s.value?.id, 'u1');
      expect(redirectFor(s, '/splash'), '/today');
      c.dispose();
    });

    testWidgets('a server that never answers → into the app within seconds', (tester) async {
      late ProviderContainer c;
      final s = await launch(tester, _OneSession(), client: MockClient((_) => Completer<http.Response>().future), cache: _SavedProfile(_me()), then: (x) => c = x);
      expect(redirectFor(s, '/splash'), '/today');
      c.dispose();
    });

    testWidgets('the connection comes back → the current profile is loaded', (tester) async {
      var online = false;
      late ProviderContainer c;
      final saved = _SavedProfile(_me());
      await launch(tester, _OneSession(), cache: saved, then: (x) => c = x, client: MockClient((r) async {
        if (!online) throw http.ClientException('offline');
        final body = r.url.path.endsWith('/auth/refresh') ? {'accessToken': 'a', 'refreshToken': 'b'} : _me('new@demo.test').toJson();
        return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
      }));
      online = true;
      await tester.pump(const Duration(seconds: 11));
      await tester.pump();
      expect(c.read(sessionProvider).value?.email, 'new@demo.test');
      expect(saved.me?.email, 'new@demo.test');
      c.dispose();
    });

    testWidgets('the server ended the session → sign-in screen, and the kept profile is forgotten', (tester) async {
      final saved = _SavedProfile(_me());
      final s = await launch(tester, _OneSession(), cache: saved, client: MockClient((_) async => http.Response('{}', 401)));
      expect(redirectFor(s, '/splash'), '/login');
      expect(saved.me, isNull);
    });
  });

  testWidgets('unreadable secure storage (e.g. restored from a backup) → sign-in screen, not a stuck spinner', (tester) async {
    final s = await launch(tester, _ThrowingStore());
    expect(s, isA<AsyncData<Me?>>());
    expect(s.value, isNull);
    expect(redirectFor(s, '/splash'), '/login');
  });

  testWidgets('secure storage that never answers → sign-in screen within seconds', (tester) async {
    final s = await launch(tester, _HangingStore());
    expect(s.isLoading, isFalse);
    expect(redirectFor(s, '/splash'), '/login');
  });

  testWidgets('a saved session but no network (request never returns) → sign-in screen, not forever loading', (tester) async {
    final s = await launch(tester, _SavedSession(), client: MockClient((_) => Completer<http.Response>().future));
    expect(s.isLoading, isFalse);
    expect(redirectFor(s, '/splash'), '/login');
  });

  testWidgets('a saved session and the server says no → sign-in screen', (tester) async {
    final s = await launch(tester, _SavedSession(), client: MockClient((_) async => http.Response('{"error":{"code":"unauthenticated","message":"x"}}', 401)));
    expect(redirectFor(s, '/splash'), '/login');
  });

  testWidgets('the loading screen shows the name, and says it is connecting when slow', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    expect(find.text('MindPulse'), findsOneWidget);
    expect(find.textContaining('Connecting'), findsNothing);
    await tester.pump(const Duration(seconds: 7));
    expect(find.textContaining('Connecting'), findsOneWidget);
  });

  testWidgets('a startup failure shows a readable message instead of a blank screen', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: StartupProblem(message: 'Unable to load asset: assets/i18n/en.json')));
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Unable to load asset: assets/i18n/en.json'), findsOneWidget);
  });

  group('SecureTokenStore', () {
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    final calls = <String>[];
    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        if (call.method == 'read') throw PlatformException(code: 'Exception', message: 'javax.crypto.AEADBadTagException');
        return null;
      });
    });
    tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));

    testWidgets('a slow phone (the key store takes 12 seconds after a restart) is not signed out', (tester) async {
      var awake = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        final args = call.arguments as Map;
        if (call.method != 'read') return null;
        if (!awake) {
          await Future<void>.delayed(const Duration(seconds: 12)); // only the first use is slow
          awake = true;
        }
        return switch (args['key']) { 'mp.refreshToken' => 'saved-refresh-token', 'mp.me' => jsonEncode(_me()), _ => null };
      });
      SharedPreferences.setMockInitialValues({});
      late ProviderContainer c;
      final s = await launch(tester, SecureTokenStore(legacyKeys: LegacySafeboxKeys()), client: MockClient((_) async => throw http.ClientException('offline')), cache: const ProfileCache(), then: (x) => c = x);
      expect(redirectFor(s, '/splash'), '/today');
      expect(calls, isNot(contains('delete')));
      c.dispose();
    });

    test('an unreadable token counts as signed out; only the token is cleared, never the Safe Box keys', () async {
      expect(await SecureTokenStore().read(), isNull);
      expect(calls, containsAllInOrder(['read', 'delete']));
      expect(calls, isNot(contains('deleteAll')));
    });
  });
}
