import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse/core/sse.dart';

void main() {
  const reply = 'পরীক্ষার আগে এমন stress লাগাটা খুব স্বাভাবিক। র‍্যাংকিং নিয়ে চিন্তা করবেন না — একটা একটা করে দেখি।';
  final sse = ': ping\n\nevent: delta\ndata: ${jsonEncode({'text': reply.substring(0, 20)})}\n\n'
      'event: delta\ndata: ${jsonEncode({'text': reply.substring(20)})}\n\nevent: done\ndata: {"ok":true}\n\n';
  final bytes = utf8.encode(sse);

  test('a Bangla reply split at every byte offset reassembles exactly (no �)', () async {
    for (var at = 1; at < bytes.length; at++) {
      final stream = Stream<List<int>>.fromIterable([bytes.sublist(0, at), bytes.sublist(at)]);
      final events = await parseSse(stream).toList();
      expect(events.map((e) => e.event), ['delta', 'delta', 'done'], reason: 'split at byte $at');
      final text = events.where((e) => e.event == 'delta').map((e) => e.data['text']).join();
      expect(text, reply, reason: 'split at byte $at');
      expect(text.contains('�'), isFalse);
    }
  });
}
