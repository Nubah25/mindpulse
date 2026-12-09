import 'dart:convert';

/// One server-sent event: `event:` name and its JSON `data:`.
class SseEvent {
  SseEvent(this.event, this.data);
  final String event;
  final Map<String, dynamic> data;
}

/// Parses a server-sent-event byte stream. UTF-8 is decoded AS A STREAM (`utf8.decoder`), so a Bangla
/// character (3 bytes) split across two network chunks is reassembled — decoding each chunk on its own
/// would produce "�". Heartbeat comments (`: ping`) are skipped.
Stream<SseEvent> parseSse(Stream<List<int>> bytes) async* {
  String? event;
  final data = StringBuffer();
  await for (final line in bytes.transform(utf8.decoder).transform(const LineSplitter())) {
    if (line.isEmpty) {
      if (event != null && data.isNotEmpty) yield SseEvent(event, jsonDecode(data.toString()) as Map<String, dynamic>);
      event = null;
      data.clear();
    } else if (line.startsWith(':')) {
      continue;
    } else if (line.startsWith('event: ')) {
      event = line.substring(7);
    } else if (line.startsWith('data: ')) {
      data.write(line.substring(6));
    }
  }
}
