import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:mindpulse_api/api.dart';

import 'config.dart';
import 'i18n.dart' show Translate;
import 'realtime.dart' show dataVersionProvider;
import 'secure_storage.dart';
import 'sse.dart';

/// Where the rotating refresh token is kept (Keychain / Android Keystore).
abstract class TokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

/// How long the phone's secure storage may take. Just after a restart or an update a slow phone needs more than
/// five seconds for it; giving up sooner showed the sign-in screen to someone who was signed in.
const secureStoragePatience = Duration(seconds: 20);

class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage storage = secureStorage, LegacySafeboxKeys? legacyKeys})
      : _storage = storage,
        _legacy = legacyKeys ?? legacySafeboxKeys;

  static const _key = 'mp.refreshToken';
  final FlutterSecureStorage _storage;
  final LegacySafeboxKeys _legacy;

  /// Secure storage can stall or throw on some phones — e.g. when Android restores the app's data from a
  /// backup but not the matching key. Never let that stop the app from opening: treat it as "signed out".
  /// An unreadable token is removed so the next sign-in starts clean; everything else in there (the Safe Box
  /// keys) is left alone, and after a stall nothing is removed at all.
  @override
  Future<String?> read() async {
    try {
      return await _read().timeout(secureStoragePatience);
    } on TimeoutException {
      debugPrint('MindPulse: secure storage did not answer in time');
      return null;
    } catch (e) {
      debugPrint('MindPulse: the saved sign-in could not be read (${e.runtimeType})');
      await clear();
      return null;
    }
  }

  Future<String?> _read() async {
    await _legacy.rescue(); // before the first use of this storage: see LegacySafeboxKeys
    return _storage.read(key: _key);
  }

  @override
  Future<void> write(String token) async {
    await _legacy.rescue();
    await _storage.write(key: _key, value: token);
  }

  @override
  Future<void> clear() async {
    try {
      await _legacy.rescue();
      await _storage.delete(key: _key).timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint('MindPulse: the saved sign-in could not be removed (${e.runtimeType})');
    }
  }
}

/// Typed API surface (generated from the OpenAPI contract) plus token handling.
class Api {
  Api({String basePath = apiBaseUrl, TokenStore? store, http.Client? inner})
      : _store = store ?? SecureTokenStore(),
        _bearer = HttpBearerAuth() {
    _bearer.accessToken = () => _accessToken ?? '';
    client = ApiClient(basePath: basePath, authentication: _bearer);
    client.client = _RefreshingClient(inner ?? http.Client(), this);
    auth = AuthApi(client);
    profile = ProfileApi(client);
    checkins = CheckinsApi(client);
    games = GamesApi(client);
    support = SupportApi(client);
    chat = ChatApi(client);
    risk = RiskApi(client);
    journal = JournalApi(client);
    safebox = SafeboxApi(client);
    assessments = AssessmentsApi(client);
    medicine = MedicineApi(client);
    realtime = RealtimeApi(client);
  }

  final TokenStore _store;
  final HttpBearerAuth _bearer;
  late final ApiClient client;
  late final AuthApi auth;
  late final ProfileApi profile;
  late final CheckinsApi checkins;
  late final GamesApi games;
  late final SupportApi support;
  late final ChatApi chat;
  late final RiskApi risk;
  late final JournalApi journal;
  late final SafeboxApi safebox;
  late final AssessmentsApi assessments;
  late final MedicineApi medicine;
  late final RealtimeApi realtime;

  /// A current access token (refreshing first if needed) — for the realtime socket handshake.
  Future<String?> accessToken() async {
    if (_accessToken == null && await hasSession()) await refresh();
    return _accessToken;
  }

  /// Sends a chat message and streams the reply as server-sent events (meta → delta… → done).
  Stream<SseEvent> streamChat(String conversationId, String content) async* {
    final req = http.Request('POST', Uri.parse('${client.basePath}/chat/conversations/$conversationId/messages'))
      ..headers['content-type'] = 'application/json'
      ..headers['accept'] = 'text/event-stream'
      ..body = jsonEncode({'content': content});
    if (_accessToken != null) req.headers['authorization'] = 'Bearer $_accessToken';
    final res = await client.client.send(req);
    if (res.statusCode >= 300) throw ApiException(res.statusCode, await res.stream.bytesToString());
    yield* parseSse(res.stream);
  }

  /// The progress report as a PDF (GET /reports/export.pdf), with the same refresh-and-retry.
  /// "Download my data": the file's name (from the server) and its bytes (JSON).
  Future<(String, List<int>)> myData() async {
    final req = http.Request('GET', Uri.parse('${client.basePath}/me/export'));
    if (_accessToken != null) req.headers['authorization'] = 'Bearer $_accessToken';
    final res = await client.client.send(req);
    final bytes = await res.stream.toBytes();
    if (res.statusCode >= 300) throw ApiException(res.statusCode, utf8.decode(bytes, allowMalformed: true));
    final name = RegExp(r'filename="([^"]+)"').firstMatch(res.headers['content-disposition'] ?? '')?.group(1) ?? 'mindpulse-my-data.json';
    return (name, bytes);
  }

  Future<List<int>> reportPdf(String period) async {
    final req = http.Request('GET', Uri.parse('${client.basePath}/reports/export.pdf?period=$period'));
    if (_accessToken != null) req.headers['authorization'] = 'Bearer $_accessToken';
    final res = await client.client.send(req);
    final bytes = await res.stream.toBytes();
    if (res.statusCode >= 300) throw ApiException(res.statusCode, String.fromCharCodes(bytes));
    return bytes;
  }

  String? _accessToken;
  Future<bool>? _refreshing;

  /// Upload one prescription photo/PDF for a pharmacist (POST /medicine/uploads, raw body).
  Future<void> uploadPrescription(String filename, List<int> bytes, String mimeType) async {
    final req = http.Request('POST', Uri.parse('${client.basePath}/medicine/uploads'))
      ..headers['content-type'] = mimeType
      ..headers['x-filename'] = Uri.encodeComponent(filename)
      ..bodyBytes = bytes;
    if (_accessToken != null) req.headers['authorization'] = 'Bearer $_accessToken';
    final res = await client.client.send(req);
    if (res.statusCode >= 300) throw ApiException(res.statusCode, await res.stream.bytesToString());
  }
  /// A JSON request built by hand, for bodies the generated client can't send as the API expects (a prescription's
  /// schedule: the parts of the day that are not set must be left out, not sent as null). Returns the decoded reply.
  Future<dynamic> sendJson(String method, String path, Object? body) async {
    final req = http.Request(method, Uri.parse('${client.basePath}$path'))..headers['content-type'] = 'application/json';
    if (body != null) req.body = jsonEncode(body);
    if (_accessToken != null) req.headers['authorization'] = 'Bearer $_accessToken';
    final res = await client.client.send(req);
    final text = await res.stream.bytesToString();
    if (res.statusCode >= 300) throw ApiException(res.statusCode, text);
    return text.isEmpty ? null : jsonDecode(text);
  }

  /// Send a prescription's pages to be read (POST /medicine/prescription-scans, multipart). `clientScanId` makes a
  /// retry return the same scan. Each page is (bytes, MIME type). Nothing about the pages is logged.
  Future<PrescriptionScan> uploadScan(String clientScanId, List<(Uint8List, String)> pages) async {
    Future<http.StreamedResponse> send() {
      final req = http.MultipartRequest('POST', Uri.parse('${client.basePath}/medicine/prescription-scans'))..fields['clientScanId'] = clientScanId;
      for (var i = 0; i < pages.length; i++) {
        final (bytes, mime) = pages[i];
        final ext = mime == 'application/pdf' ? 'pdf' : mime == 'image/png' ? 'png' : 'jpg';
        req.files.add(http.MultipartFile.fromBytes('images', bytes, filename: 'page-${i + 1}.$ext')); // the server reads the type from the bytes
      }
      if (_accessToken != null) req.headers['authorization'] = 'Bearer $_accessToken';
      return client.client.send(req);
    }

    var res = await send();
    // A multipart body can't be replayed by the refreshing client: refresh here and send it once more.
    if (res.statusCode == 401 && await refresh()) res = await send();
    final text = await res.stream.bytesToString();
    if (res.statusCode >= 300) throw ApiException(res.statusCode, text);
    return PrescriptionScan.fromJson(jsonDecode(text))!;
  }

  /// One page of a prescription photo, in memory only (the link is short-lived and the reply is no-store).
  Future<(Uint8List, String)> scanPage(String scanId, int page) async {
    final link = await medicine.getPrescriptionScanImageUrl(scanId, page: page);
    final res = await client.client.send(http.Request('GET', Uri.parse(link!.url)));
    final bytes = await res.stream.toBytes();
    if (res.statusCode >= 300) throw ApiException(res.statusCode, 'photo');
    return (bytes, res.headers['content-type'] ?? 'image/jpeg');
  }

  /// A Safe Box photo or voice note (POST /safebox/items/{id}/file, raw body).
  Future<void> uploadSafeboxFile(String id, List<int> bytes, String mimeType) async {
    final req = http.Request('POST', Uri.parse('${client.basePath}/safebox/items/${Uri.encodeComponent(id)}/file'))
      ..headers['content-type'] = mimeType
      ..bodyBytes = bytes;
    if (_accessToken != null) req.headers['authorization'] = 'Bearer $_accessToken';
    final res = await client.client.send(req);
    final body = await res.stream.bytesToString();
    if (res.statusCode >= 300) throw ApiException(res.statusCode, body);
  }

  /// The file of a Safe Box item (only its owner gets it).
  Future<Uint8List> safeboxFile(String id) async {
    final req = http.Request('GET', Uri.parse('${client.basePath}/safebox/items/${Uri.encodeComponent(id)}/file'));
    if (_accessToken != null) req.headers['authorization'] = 'Bearer $_accessToken';
    final res = await client.client.send(req);
    final bytes = await res.stream.toBytes();
    if (res.statusCode >= 300) throw ApiException(res.statusCode, 'safebox file');
    return bytes;
  }

  void Function()? onSignedOut;

  Future<void> setTokens(String access, String refresh) async {
    _accessToken = access;
    await _store.write(refresh);
  }

  Future<void> clearTokens() async {
    _accessToken = null;
    await _store.clear();
  }

  Future<bool> hasSession() async => (await _store.read()) != null;

  Future<String?> refreshToken() => _store.read();

  /// Partial profile update that sends ONLY the given fields.
  /// (The generated ProfileUpdate.toJson sends every field — unset ones as null and
  /// lists as [] — which would wipe help goals on every settings toggle.)
  Future<Me> updateProfileFields(Map<String, Object> fields) async {
    final res = await client.invokeAPI('/me/profile', 'PUT', const [], fields, {}, {}, 'application/json');
    if (res.statusCode >= 400) throw ApiException(res.statusCode, res.body);
    return Me.fromJson(jsonDecode(res.body))!;
  }

  /// Single-flight refresh: concurrent 401s share one rotation.
  Future<bool> refresh() {
    return _refreshing ??= () async {
      try {
        final rt = await _store.read();
        if (rt == null) return false;
        final res = await auth.refresh(RefreshRequest(refreshToken: rt));
        if (res == null) return false;
        await setTokens(res.accessToken, res.refreshToken);
        return true;
      } on ApiException catch (e) {
        if (e.code == 401) {
          await clearTokens();
          onSignedOut?.call();
        }
        return false;
      } finally {
        _refreshing = null;
      }
    }();
  }
}

/// Retries a request once with a fresh access token after a 401.
class _RefreshingClient extends http.BaseClient {
  _RefreshingClient(this._inner, this._api);
  final http.Client _inner;
  final Api _api;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final isAuthCall = request.url.path.contains('/auth/');
    final copy = request is http.Request ? _copy(request) : null;
    final res = await _inner.send(request);
    if (res.statusCode != 401 || isAuthCall || copy == null) return res;
    if (!await _api.refresh()) return res;
    copy.headers['Authorization'] = 'Bearer ${_api._accessToken}';
    return _inner.send(copy);
  }

  http.Request _copy(http.Request r) => http.Request(r.method, r.url)
    ..headers.addAll(r.headers)
    ..bodyBytes = r.bodyBytes
    ..followRedirects = r.followRedirects;
}

/// No connection (the generated client reports it as an ApiException wrapping the network error).
bool isOffline(Object e) {
  if (e is SocketException || e is http.ClientException || e is TimeoutException) return true;
  return e is ApiException && (e.code == 0 || isOffline(e.innerException ?? Object()));
}

/// What to tell the person: the message the API sent, that there is no connection, or that something went wrong.
String friendlyError(Object e, Translate t) {
  if (isOffline(e)) return t('common.offline');
  if (e is ApiException) {
    try {
      final body = jsonDecode(e.message ?? '') as Map<String, dynamic>;
      final msg = (body['error'] as Map<String, dynamic>?)?['message'];
      if (msg is String) return msg;
    } catch (_) {}
  }
  return t('common.error');
}

final apiProvider = Provider<Api>((_) => Api());

/// The signed-in person's profile as last seen, kept encrypted on the phone, so the app (and the Safe Box) opens
/// without a connection. Forgotten on sign-out.
class ProfileCache {
  const ProfileCache([this._storage = secureStorage]);
  final FlutterSecureStorage _storage;
  static const _key = 'mp.me';

  Future<Me?> read() async {
    try {
      final s = await _storage.read(key: _key).timeout(secureStoragePatience);
      return s == null ? null : Me.fromJson(jsonDecode(s));
    } catch (e) {
      debugPrint('MindPulse: no saved profile (${e.runtimeType})');
      return null;
    }
  }

  Future<void> write(Me? me) async {
    try {
      await (me == null ? _storage.delete(key: _key) : _storage.write(key: _key, value: jsonEncode(me)));
    } catch (e) {
      debugPrint('MindPulse: the profile was not kept for offline use (${e.runtimeType})');
    }
  }
}

final profileCacheProvider = Provider<ProfileCache>((_) => const ProfileCache());

/// The signed-in user (null when signed out).
class SessionNotifier extends AsyncNotifier<Me?> {
  Api get _api => ref.read(apiProvider);
  ProfileCache get _cache => ref.read(profileCacheProvider);

  @override
  Future<Me?> build() async {
    _api.onSignedOut = () => _set(null);
    // Opening the app must never hang on a spinner: if anything here fails or takes too long (no signal,
    // a slow first request to the server), open with the profile kept on the phone; without one, show the
    // sign-in screen. The saved session is kept, so the next launch signs in by itself again.
    Me? saved;
    try {
      if (!await _api.hasSession().timeout(secureStoragePatience + const Duration(seconds: 3))) return null;
      saved = await _cache.read();
      final limit = Duration(seconds: saved == null ? 20 : 8);
      if (await _api.refresh().timeout(limit)) {
        final me = await _api.profile.getProfile().timeout(limit);
        if (me != null) {
          unawaited(_cache.write(me));
          return me;
        }
      } else if (!await _api.hasSession()) {
        return null; // the server ended the session
      }
    } catch (e) {
      debugPrint('MindPulse: opening without the server (${e.runtimeType})');
    }
    if (saved != null) _catchUpLater();
    return saved;
  }

  /// Opened offline: gets the current profile, and lets every screen load again, once the server answers.
  void _catchUpLater() {
    var busy = false;
    final timer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      if (busy) return;
      busy = true;
      try {
        final me = await _api.profile.getProfile().timeout(const Duration(seconds: 20));
        if (me != null && timer.isActive && state.valueOrNull?.id == me.id) {
          _set(me);
          ref.read(dataVersionProvider.notifier).state++;
        }
        timer.cancel();
      } catch (e) {
        debugPrint('MindPulse: still offline (${e is ApiException ? e.code : e.runtimeType})');
        if (state.valueOrNull == null) timer.cancel();
      } finally {
        busy = false;
      }
    });
    ref.onDispose(timer.cancel);
  }

  void _set(Me? me) {
    state = AsyncData(me);
    unawaited(_cache.write(me));
  }

  Future<Me> signIn(String email, String password) async {
    final res = await _api.auth.login(LoginRequest(email: email, password: password));
    return _afterAuth(res!.accessToken, res.refreshToken);
  }

  /// The whole sign-up form in one request; the short screening follows on its own screen.
  Future<Me> signUp(SignupRequest form) async {
    final res = await _api.auth.register(form);
    return _afterAuth(res!.accessToken, res.refreshToken);
  }

  Future<Me> _afterAuth(String access, String refresh) async {
    await _api.setTokens(access, refresh);
    final me = (await _api.profile.getProfile())!;
    _set(me);
    return me;
  }

  /// Replace the cached user immediately (e.g. with the onboarding response).
  void setMe(Me me) => _set(me);

  Future<void> reload() async => _set(await _api.profile.getProfile());

  /// "Delete my data" (spec §9.5): the server removes everything, then this device forgets the session.
  Future<void> deleteAccount(String password) async {
    final res = await _api.client.invokeAPI('/me/account', 'DELETE', const [], {'password': password}, {}, {}, 'application/json');
    if (res.statusCode >= 300) throw ApiException(res.statusCode, res.body);
    await _api.clearTokens();
    _set(null);
  }

  Future<void> signOut() async {
    final rt = await _api.refreshToken();
    if (rt != null) {
      unawaited(_api.auth.logout(RefreshRequest(refreshToken: rt)).catchError((_) {}));
    }
    await _api.clearTokens();
    _set(null);
  }
}

final sessionProvider = AsyncNotifierProvider<SessionNotifier, Me?>(SessionNotifier.new);
