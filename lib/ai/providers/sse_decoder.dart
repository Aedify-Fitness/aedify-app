import 'dart:async';
import 'dart:convert';

/// Reads the `data:` payloads from a server-sent event stream.
class SseDecoder {
  const SseDecoder();

  static const _done = '[DONE]';

  Stream<Map<String, Object?>> decode(Stream<List<int>> bytes) async* {
    final data = <String>[];
    await for (final line
        in bytes
            .cast<List<int>>()
            .transform(utf8.decoder)
            .transform(const LineSplitter())) {
      if (line.startsWith('data:')) {
        data.add(line.substring(5).trimLeft());
      } else if (line.isEmpty && data.isNotEmpty) {
        final event = _parse(data.join('\n'));
        data.clear();
        if (event != null) yield event;
      }
    }
    if (data.isNotEmpty) {
      final event = _parse(data.join('\n'));
      if (event != null) yield event;
    }
  }

  Map<String, Object?>? _parse(String data) {
    if (data == _done) return null;
    final value = jsonDecode(data);
    return value is Map<String, Object?> ? value : null;
  }
}
