/// The MindPulse games, packaged for the web portal (served at /games/).
///
/// Protocol (same origin only):
///   page   → /games/index.html?game=<id>&lang=en|bn[&mode=<mode>]   (in an iframe)
///   embed  → parent: {type: 'mindpulse-game', event: 'ready'}
///   parent → embed:  {type: 'mindpulse-game', event: 'init', config, settings, feelingPromptsLeft, progress, firstLaunch}
///   embed  → parent: {event: 'session', result: {completed, metrics, freeText?, mode?, feelingAfter?}}  (each session)
///   embed  → parent: {event: 'settings', settings: {...}}   ·   {event: 'progress', state: {...}}
///   embed  → parent: {event: 'exit'}                         (back to the Games hub)
///   embed  → parent: {event: 'support', where: 'chat' | 'safe_box' | 'support'}   (leave the game for help)
/// The admin's Candy Bloom level editor also loads /games/index.html?tool=check (no game on screen):
///   parent → embed:  {type: 'mindpulse-game', event: 'check', requestId, level}
///   embed  → parent: {event: 'checked', requestId, large: {plays, finished, finishRate, ok, medianMoves}, small: {...}}
///   (the game's own checker plays the level on 8 × 8 and on the 7 × 7 board small phones get; null = unreadable)
/// The portal logs sessions (with its offline queue) and saves settings and progress with the patient's own
/// token; the embed never talks to the API itself.
library;

import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:mindpulse_games/mindpulse_games.dart';
import 'package:web/web.dart' as web;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  GameLogo.precache();
  runApp(const EmbedApp());
}

const _channel = 'mindpulse-game';

class EmbedApp extends StatefulWidget {
  const EmbedApp({super.key});

  @override
  State<EmbedApp> createState() => _EmbedAppState();
}

class _EmbedAppState extends State<EmbedApp> {
  final params = Uri.base.queryParameters;
  late final String id = params['game'] ?? '';
  late final String lang = params['lang'] == 'bn' ? 'bn' : 'en';
  late final String? mode = params['mode'];
  Map<String, dynamic>? config;
  GameSettingsData settings = const GameSettingsData();
  int feelingPromptsLeft = 0;
  Map<String, dynamic>? progress;
  bool firstLaunch = false;
  bool left = false;

  @override
  void initState() {
    super.initState();
    web.window.addEventListener('message', ((web.MessageEvent e) {
      if (e.origin != web.window.location.origin) return; // only the portal that hosts us
      final data = _decode(e.data);
      if (data == null || data['type'] != _channel) return;
      if (data['event'] == 'check') return _check(data);
      if (data['event'] != 'init') return;
      final cfg = data['config'];
      setState(() {
        config = cfg is Map ? Map<String, dynamic>.from(cfg) : <String, dynamic>{};
        if (data['settings'] is Map) settings = GameSettingsData.fromJson(Map<String, dynamic>.from(data['settings'] as Map));
        feelingPromptsLeft = (data['feelingPromptsLeft'] as num?)?.toInt() ?? 0;
        progress = data['progress'] is Map ? Map<String, dynamic>.from(data['progress'] as Map) : null;
        firstLaunch = data['firstLaunch'] == true;
      });
    }).toJS);
    _post({'event': 'ready', 'game': id});
  }

  /// Candy Bloom's level editor: can this level be finished? (60 plays on each board size.)
  void _check(Map<String, dynamic> data) {
    final level = Level.fromJson(data['level']);
    Map<String, Object>? run(Level? l) => l == null ? null : checkLevel(l, plays: 60).toJson();
    _post({'event': 'checked', 'requestId': data['requestId'], 'large': run(level), 'small': run(level?.narrowed(7))});
  }

  /// The portal always sends a JSON string; anything else is ignored.
  Map<String, dynamic>? _decode(JSAny? raw) {
    if (raw == null || !raw.isA<JSString>()) return null;
    try {
      final v = jsonDecode((raw as JSString).toDart);
      return v is Map ? Map<String, dynamic>.from(v) : null;
    } catch (_) {
      return null;
    }
  }

  void _post(Map<String, Object?> msg) {
    final parent = web.window.parent;
    if (parent == null) return;
    parent.postMessage(jsonEncode({'type': _channel, ...msg}).toJS, web.window.location.origin.toJS);
  }

  late final GameHost _host = GameHost(
    settings: settings,
    feelingPromptsLeft: feelingPromptsLeft,
    progress: progress,
    firstLaunch: firstLaunch,
    onSession: (r) => _post({'event': 'session', 'game': id, 'result': r.toJson()}),
    onExit: () {
      if (left) return;
      left = true;
      _post({'event': 'exit', 'game': id});
    },
    onSettingsChanged: (s) => _post({'event': 'settings', 'settings': s.toJson()}),
    onProgress: (state) => _post({'event': 'progress', 'game': id, 'state': state}),
    onSupport: (where) {
      left = true;
      _post({'event': 'support', 'game': id, 'where': where});
    },
  );

  @override
  Widget build(BuildContext context) {
    if (params['tool'] == 'check') return const SizedBox.shrink();
    final game = config == null ? null : buildGame(id, config: config!, lang: lang, host: _host, mode: mode);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Calm.sage),
      home: Scaffold(
        backgroundColor: Calm.sand,
        body: config == null
            ? const Center(child: CircularProgressIndicator(color: Calm.sage))
            : game ?? Center(child: Text(lang == 'bn' ? 'গেমটি পাওয়া যায়নি' : 'Game not found')),
      ),
    );
  }
}
