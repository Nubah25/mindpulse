/// The ten MindPulse games, packaged for the web portal (served at /games/).
///
/// Protocol (same origin only):
///   page   â†’ /games/index.html?game=<id>&lang=en|bn   (in an iframe)
///   embed  â†’ parent: {type: 'mindpulse-game', event: 'ready'}
///   parent â†’ embed:  {type: 'mindpulse-game', event: 'init', config: {...}}
///   embed  â†’ parent: {type: 'mindpulse-game', event: 'done', result: {completed, metrics, freeText?}}
/// The portal logs the session with the patient's own token; the embed never
/// talks to the API itself.
library;

import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:mindpulse_games/mindpulse_games.dart';
import 'package:web/web.dart' as web;

void main() => runApp(const EmbedApp());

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
  Map<String, dynamic>? config;
  bool sent = false;

  @override
  void initState() {
    super.initState();
    web.window.addEventListener('message', ((web.MessageEvent e) {
      if (e.origin != web.window.location.origin) return; // only the portal that hosts us
      final data = _decode(e.data);
      if (data == null || data['type'] != _channel || data['event'] != 'init') return;
      final cfg = data['config'];
      setState(() => config = cfg is Map ? Map<String, dynamic>.from(cfg) : <String, dynamic>{});
    }).toJS);
    _post({'event': 'ready', 'game': id});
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

  void _done(GameResult r) {
    if (sent) return;
    sent = true;
    _post({'event': 'done', 'game': id, 'result': r.toJson()});
  }

  @override
  Widget build(BuildContext context) {
    final game = config == null ? null : buildGame(id, config: config!, lang: lang, onDone: _done);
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
