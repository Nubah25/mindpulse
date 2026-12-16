import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../core/session.dart';

/// "Never lose a recording": a voice note is kept in app-private storage the moment the patient saves it, and
/// removed only after the server confirms the entry. Uploads are retried with growing waits, when the app opens
/// again and while it is open. Each note belongs to the account that recorded it.
class PendingVoiceNote {
  PendingVoiceNote({
    required this.clientEntryId,
    required this.userId,
    required this.path,
    required this.durationMs,
    required this.recordedAt,
    required this.sha256,
    this.title,
    this.mood,
    this.waveform = const [],
    this.attempts = 0,
    DateTime? nextAt,
    this.failed,
  }) : nextAt = nextAt ?? DateTime.fromMillisecondsSinceEpoch(0);

  final String clientEntryId, userId, path, sha256;
  final int durationMs;
  final DateTime recordedAt;
  final String? title;
  final int? mood;
  final List<double> waveform;
  final int attempts;
  final DateTime nextAt;

  /// Set when the server refused it for good (wrong type, too long…); the patient can only discard it.
  final String? failed;

  PendingVoiceNote copy({int? attempts, DateTime? nextAt, String? failed}) => PendingVoiceNote(
        clientEntryId: clientEntryId, userId: userId, path: path, durationMs: durationMs, recordedAt: recordedAt, sha256: sha256,
        title: title, mood: mood, waveform: waveform, attempts: attempts ?? this.attempts, nextAt: nextAt ?? this.nextAt, failed: failed ?? this.failed,
      );

  Map<String, Object?> toJson() => {
        'clientEntryId': clientEntryId, 'userId': userId, 'path': path, 'durationMs': durationMs, 'recordedAt': recordedAt.toUtc().toIso8601String(),
        'sha256': sha256, 'title': title, 'mood': mood, 'waveform': waveform, 'attempts': attempts, 'nextAt': nextAt.millisecondsSinceEpoch, 'failed': failed,
      };

  factory PendingVoiceNote.fromJson(Map<String, dynamic> j) => PendingVoiceNote(
        clientEntryId: j['clientEntryId'] as String,
        userId: j['userId'] as String,
        path: j['path'] as String,
        durationMs: (j['durationMs'] as num).toInt(),
        recordedAt: DateTime.parse(j['recordedAt'] as String),
        sha256: j['sha256'] as String,
        title: j['title'] as String?,
        mood: (j['mood'] as num?)?.toInt(),
        waveform: [for (final v in (j['waveform'] as List? ?? const [])) (v as num).toDouble()],
        attempts: (j['attempts'] as num?)?.toInt() ?? 0,
        nextAt: DateTime.fromMillisecondsSinceEpoch((j['nextAt'] as num?)?.toInt() ?? 0),
        failed: j['failed'] as String?,
      );
}

/// Wait before the next try: 5 s, 15 s, 45 s … up to 10 minutes.
Duration backoff(int attempts) => Duration(milliseconds: min(10 * 60000, (5000 * pow(3, max(0, attempts - 1))).round()));

/// 0 is "no answer" (offline). 422 is a recording that didn't arrive intact.
bool isRetryable(int status) => status == 0 || status == 401 || status == 408 || status == 422 || status == 429 || status >= 500;

Future<String> sha256Hex(List<int> bytes) async {
  final h = await Sha256().hash(bytes);
  return h.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

/// ~60 peaks between 0 and 1 from the levels sampled while recording, for drawing only.
List<double> downsamplePeaks(List<double> levels, [int n = 60]) {
  if (levels.isEmpty) return const [];
  final count = min(n, levels.length);
  final size = levels.length / count;
  return [
    for (var i = 0; i < count; i++)
      (levels.sublist((i * size).floor(), max(((i + 1) * size).floor(), (i * size).floor() + 1)).reduce(max).clamp(0.0, 1.0) * 1000).round() / 1000,
  ];
}

/// Where waiting notes live: `<app support>/journal_pending/<id>.m4a` plus `<id>.json`. Never a shared folder.
class VoiceNoteStore {
  VoiceNoteStore([this._root]);
  final Directory? _root;
  final _changes = StreamController<void>.broadcast();

  /// Fires whenever the waiting list changes.
  Stream<void> get changes => _changes.stream;

  Future<Directory> dir() async {
    final d = _root ?? Directory('${(await getApplicationSupportDirectory()).path}/journal_pending');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// A new file to record into (it becomes the queued file when the note is saved).
  Future<String> newRecordingPath(String id) async => '${(await dir()).path}/$id.m4a';

  Future<void> save(PendingVoiceNote n) async {
    final f = File('${(await dir()).path}/${n.clientEntryId}.json');
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(n.toJson()), flush: true);
    await tmp.rename(f.path);
    _changes.add(null);
  }

  /// This account's waiting notes, oldest first. Notes of another account are never returned.
  Future<List<PendingVoiceNote>> list(String? userId) async {
    if (userId == null) return const [];
    final out = <PendingVoiceNote>[];
    await for (final e in (await dir()).list()) {
      if (e is! File || !e.path.endsWith('.json')) continue;
      try {
        final n = PendingVoiceNote.fromJson(jsonDecode(await e.readAsString()) as Map<String, dynamic>);
        if (n.userId == userId && await File(n.path).exists()) out.add(n);
      } catch (_) {/* a half-written file: skipped */}
    }
    out.sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    return out;
  }

  Future<void> remove(String clientEntryId) async {
    final d = await dir();
    for (final f in [File('${d.path}/$clientEntryId.json'), File('${d.path}/$clientEntryId.m4a')]) {
      if (await f.exists()) await f.delete();
    }
    _changes.add(null);
  }

  /// The recorded file's bytes, exactly as recorded.
  Future<List<int>> readBytes(String path) => File(path).readAsBytes();

  /// Deletes a recording that was never saved (Discard / Cancel / Record again).
  Future<void> discardFile(String path) async {
    final f = File(path);
    if (await f.exists()) await f.delete();
  }
}

final voiceNoteStoreProvider = Provider<VoiceNoteStore>((_) => VoiceNoteStore());

sealed class UploadOutcome {}

class Uploaded extends UploadOutcome {
  Uploaded(this.body);
  final Map<String, dynamic> body;
}

class StillWaiting extends UploadOutcome {}

class Refused extends UploadOutcome {
  Refused(this.message);
  final String message;
}

/// Sends one note (multipart, the file exactly as recorded). Removes it from the phone only once the server
/// says it is saved.
Future<UploadOutcome> uploadNote(Api api, VoiceNoteStore store, PendingVoiceNote n) async {
  var status = 0;
  Map<String, dynamic>? body;
  try {
    Future<http.StreamedResponse> send() async {
      final token = await api.accessToken();
      final req = http.MultipartRequest('POST', Uri.parse('${api.client.basePath}/journal/voice'))
        ..fields.addAll({
          'clientEntryId': n.clientEntryId,
          'durationMs': '${n.durationMs}',
          'recordedAt': n.recordedAt.toUtc().toIso8601String(),
          'sha256': n.sha256,
          if (n.title != null && n.title!.isNotEmpty) 'title': n.title!,
          if (n.mood != null) 'mood': '${n.mood}',
          if (n.waveform.isNotEmpty) 'waveform': jsonEncode(n.waveform),
          'source': 'mobile',
        })
        ..files.add(http.MultipartFile.fromBytes('audio', await store.readBytes(n.path), filename: 'voice-note.m4a'));
      if (token != null && token.isNotEmpty) req.headers['authorization'] = 'Bearer $token';
      return api.client.client.send(req);
    }

    var res = await send().timeout(const Duration(seconds: 60));
    if (res.statusCode == 401 && await api.refresh()) {
      await res.stream.drain<void>();
      res = await send().timeout(const Duration(seconds: 60)); // a multipart body can't be replayed by the shared client
    }
    status = res.statusCode;
    final text = await res.stream.bytesToString();
    try {
      body = jsonDecode(text) as Map<String, dynamic>?;
    } catch (_) {}
  } catch (_) {
    status = 0; // offline, timed out or the connection dropped
  }

  if (status == 200 || status == 201) {
    await store.remove(n.clientEntryId);
    return Uploaded(body ?? const {});
  }
  if (isRetryable(status)) {
    final attempts = n.attempts + 1;
    await store.save(n.copy(attempts: attempts, nextAt: DateTime.now().add(backoff(attempts))));
    return StillWaiting();
  }
  final message = ((body?['error'] as Map?)?['message'] as String?) ?? 'The recording could not be saved.';
  await store.save(n.copy(failed: message));
  return Refused(message);
}

Future<int>? _flushing;

/// Tries every note that is due (or every one, for Try again). Resolves to how many were saved.
Future<int> flushVoiceNotes(Api api, VoiceNoteStore store, String? userId, {bool force = false}) {
  if (userId == null) return Future.value(0);
  return _flushing ??= () async {
    var saved = 0;
    final now = DateTime.now();
    for (final n in await store.list(userId)) {
      if (n.failed != null || (!force && n.nextAt.isAfter(now))) continue;
      if (await uploadNote(api, store, n) is Uploaded) saved++;
    }
    return saved;
  }()
      .whenComplete(() => _flushing = null);
}
