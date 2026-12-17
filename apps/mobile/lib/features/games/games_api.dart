import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindpulse_api/api.dart';
import 'package:mindpulse_games/mindpulse_games.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';

/// A random (v4) id for a queued session, so an upload sent twice is stored once.
String newClientId([Random? r]) {
  final rnd = r ?? Random.secure();
  final b = List<int>.generate(16, (_) => rnd.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

/// Sessions, settings and progress for the Games section, with an offline queue: sessions are stored on the phone
/// first and uploaded in batches; anything that can't be sent yet stays queued and goes next time.
class GamesRepo {
  GamesRepo(this._api, this._prefs, {this.userId}) {
    _adoptOld();
  }
  final Api _api;
  final SharedPreferences _prefs;

  /// Sessions, progress and settings belong to this account: another one on the same phone never sees or sends them.
  final String? userId;
  String _k(String name) => userId == null ? name : '$name@$userId';

  Iterable<String> _progressIds([bool old = false]) sync* {
    final end = old || userId == null ? '' : '@$userId';
    for (final k in _prefs.getKeys()) {
      if (!k.startsWith('games.progress.') || !k.endsWith(end) || (end.isEmpty && k.contains('@'))) continue;
      yield k.substring('games.progress.'.length, k.length - end.length);
    }
  }

  /// An earlier version kept one copy for the whole phone: it goes to the first account seen.
  void _adoptOld() {
    if (userId == null) return;
    for (final name in [pendingKey, draftsKey, settingsKey, for (final id in _progressIds(true).toList()) progressKey(id)]) {
      final v = _prefs.getString(name);
      if (v == null) continue;
      if (_prefs.getString(_k(name)) == null) _prefs.setString(_k(name), v);
      _prefs.remove(name);
    }
    final unsent = _prefs.getBool(settingsDirtyKey);
    if (unsent != null) {
      _prefs.setBool(_k(settingsDirtyKey), unsent);
      _prefs.remove(settingsDirtyKey);
    }
  }

  static const pendingKey = 'games.pending';
  static const draftsKey = 'games.drafts';

  /// This run of the app. A draft saved by an earlier run means the app was killed mid-game.
  static final run = newClientId();
  static const settingsKey = 'games.settings';
  static const settingsDirtyKey = 'games.settings.unsent';
  static const catalogueKey = 'games.catalogue';
  static String progressKey(String gameId) => 'games.progress.$gameId';

  List<Map<String, dynamic>> get pending =>
      (jsonDecode(_prefs.getString(_k(pendingKey)) ?? '[]') as List).cast<Map<String, dynamic>>();

  Future<void> _setPending(List<Map<String, dynamic>> list) => _prefs.setString(_k(pendingKey), jsonEncode(list));

  Map<String, dynamic> _item(String gameId, DateTime startedAt, GameResult r, String clientId) => <String, dynamic>{
        'clientId': clientId,
        'gameId': gameId,
        'startedAt': startedAt.toUtc().toIso8601String(),
        'endedAt': DateTime.now().toUtc().toIso8601String(),
        'completed': r.completed,
        'localHour': startedAt.hour,
        'metrics': r.metrics,
        if (r.freeText != null && r.freeText!.trim().isNotEmpty) 'freeText': r.freeText,
        if (r.mode != null) 'mode': r.mode,
        if (r.feelingAfter != null) 'feelingAfter': r.feelingAfter,
        'source': 'mobile',
      };

  /// Sessions still being played, by client id: `{item, run}`.
  Map<String, dynamic> get drafts => jsonDecode(_prefs.getString(_k(draftsKey)) ?? '{}') as Map<String, dynamic>;

  Future<void> _setDrafts(Map<String, dynamic> d) => d.isEmpty ? _prefs.remove(_k(draftsKey)) : _prefs.setString(_k(draftsKey), jsonEncode(d));

  /// The session so far (the game's checkpoint), kept under the client id the finished session will use, so the
  /// session isn't lost if the app is killed. The finished session replaces it; the server stores each id once.
  Future<void> saveDraft(String gameId, DateTime startedAt, GameResult r, String clientId) =>
      _setDrafts({...drafts, clientId: {'item': _item(gameId, startedAt, r, clientId), 'run': run}});

  /// Queue drafts for upload: the one given (a game left without its finished session), or every draft left by an
  /// earlier run of the app.
  Future<void> _queueDrafts(bool Function(String clientId, Map<String, dynamic> d) take) async {
    final all = drafts;
    final taken = [for (final e in all.entries) if (take(e.key, e.value as Map<String, dynamic>)) e.key];
    if (taken.isEmpty) return;
    final have = {for (final j in pending) j['clientId']};
    await _setPending([
      ...pending,
      for (final id in taken) if (!have.contains(id)) ((all[id] as Map<String, dynamic>)['item'] as Map).cast<String, dynamic>(),
    ]);
    await _setDrafts({...all}..removeWhere((id, _) => taken.contains(id)));
  }

  /// A game left without its finished session (the screen went away): its latest draft goes into the queue.
  Future<void> queueDraft(String clientId) => _queueDrafts((id, _) => id == clientId);

  /// Queue one session (with a client id) and try to upload everything queued. Its draft, if any, is dropped.
  Future<GameSessionBatchResult?> record(String gameId, DateTime startedAt, GameResult r, {String? clientId}) async {
    final id = clientId ?? newClientId();
    await _setPending([...pending.where((j) => j['clientId'] != id), _item(gameId, startedAt, r, id)]);
    await _setDrafts(drafts..remove(id));
    return flush();
  }

  /// Upload whatever is queued. Created, duplicate and rejected items leave the queue; a network problem keeps them.
  Future<GameSessionBatchResult?> flush() async {
    await _queueDrafts((_, d) => d['run'] != run); // the app was killed mid-game last time
    final queued = pending;
    if (queued.isEmpty) return null;
    try {
      final res = await _api.games.uploadGameSessions(UploadGameSessionsRequest(
        sessions: [for (final j in queued.take(50)) GameSessionBatchItem.fromJson(j)!],
      ));
      final done = {for (final r in res?.results ?? const <GameSessionBatchResultResultsInner>[]) r.clientId};
      await _setPending(pending.where((j) => !done.contains(j['clientId'])).toList());
      return res;
    } catch (_) {
      return null; // offline or the server is down: try again next time
    }
  }

  /// The games and their content (words, gardens, designs, cards), kept on the phone so every game opens offline
  /// after it has been seen once.
  Future<List<Game>> catalogue() async {
    try {
      final list = (await _api.games.listGames()) ?? const <Game>[];
      await _prefs.setString(catalogueKey, jsonEncode([for (final g in list) g.toJson()]));
      return list;
    } catch (_) {
      final cached = _prefs.getString(catalogueKey);
      if (cached == null) rethrow;
      return [for (final j in jsonDecode(cached) as List) Game.fromJson(j)!];
    }
  }

  /// Every game's progress kept on this phone (for the Continue card when offline).
  List<GameProgress> localProgressAll() => [
        for (final id in _progressIds())
          if (_localProgress(id) case final p?)
            GameProgress(gameId: id, state: Map<String, Object>.from(p.state), updatedAt: p.at, platform: 'mobile'),
      ];

  /// Settings from the server, or the last ones seen (offline), or the defaults. A change made offline goes up
  /// first, so it isn't replaced by the server's older copy.
  Future<({GameSettingsData settings, int feelingPromptsLeft})> settings() async {
    final unsent = _prefs.getBool(_k(settingsDirtyKey)) == true ? _prefs.getString(_k(settingsKey)) : null;
    if (unsent != null) await saveSettings(GameSettingsData.fromJson(jsonDecode(unsent) as Map<String, dynamic>));
    try {
      final s = (await _api.games.getGameSettings())!;
      final json = s.toJson();
      await _prefs.setString(_k(settingsKey), jsonEncode(json));
      return (settings: GameSettingsData.fromJson(json), feelingPromptsLeft: s.feelingPromptsLeftToday);
    } catch (_) {
      final cached = _prefs.getString(_k(settingsKey));
      final data = cached == null ? const GameSettingsData() : GameSettingsData.fromJson(jsonDecode(cached) as Map<String, dynamic>);
      return (settings: data, feelingPromptsLeft: 0); // offline: don't ask how they feel (can't respect the daily limit)
    }
  }

  Future<void> saveSettings(GameSettingsData s) async {
    await _prefs.setString(_k(settingsKey), jsonEncode(s.toJson()));
    try {
      await _api.games.saveGameSettings(GameSettingsInput(
        soundOn: s.soundOn,
        volume: s.volume,
        hapticsOn: s.hapticsOn,
        options: GameSettingsOptions(tapToSlice: s.options['tapToSlice'] as bool?, canvasSync: s.options['canvasSync'] as bool?),
      ));
      await _prefs.remove(_k(settingsDirtyKey));
    } catch (_) {
      await _prefs.setBool(_k(settingsDirtyKey), true); // sent next time the settings are read
    }
  }

  /// This game's progress: the newer of the server's and the phone's copy (last write wins).
  Future<Map<String, dynamic>?> progress(String gameId) async {
    final local = _localProgress(gameId);
    try {
      final all = await _api.games.listGameProgress() ?? const [];
      final server = all.where((p) => p.gameId == gameId).firstOrNull;
      if (server == null) return local?.state;
      if (local != null && local.at.isAfter(server.updatedAt)) {
        unawaited(_push(gameId, local.state, local.at));
        return local.state;
      }
      return Map<String, dynamic>.from(server.state);
    } catch (_) {
      return local?.state;
    }
  }

  ({Map<String, dynamic> state, DateTime at})? _localProgress(String gameId) {
    final raw = _prefs.getString(_k(progressKey(gameId)));
    if (raw == null) return null;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return (state: Map<String, dynamic>.from(j['state'] as Map), at: DateTime.parse(j['at'] as String));
  }

  /// Save on the phone at once, then to the server (it keeps the newest).
  Future<void> saveProgress(String gameId, Map<String, dynamic> state) async {
    final at = DateTime.now().toUtc();
    await _prefs.setString(_k(progressKey(gameId)), jsonEncode({'state': state, 'at': at.toIso8601String()}));
    await _push(gameId, state, at);
  }

  /// True the first time this game is opened on this phone (the game then shows its how-to-play card).
  bool firstLaunch(String gameId) => !(_prefs.getBool('games.seen.$gameId') ?? false);
  Future<void> markSeen(String gameId) => _prefs.setBool('games.seen.$gameId', true);

  Future<void> _push(String gameId, Map<String, dynamic> state, DateTime at) async {
    try {
      await _api.games.saveGameProgress(gameId, GameProgressInput(state: Map<String, Object>.from(state), updatedAt: at, platform: GameProgressInputPlatformEnum.mobile));
    } catch (_) {}
  }
}

final gamesRepoProvider = Provider<GamesRepo>((ref) => GamesRepo(ref.read(apiProvider), ref.read(prefsProvider), userId: ref.watch(sessionProvider.select((s) => s.valueOrNull?.id))));
