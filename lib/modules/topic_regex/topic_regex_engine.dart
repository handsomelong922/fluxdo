import 'dart:async';
import 'dart:collection';
import 'dart:isolate';

/// A serial, killable worker. A Dart Future timeout alone does not interrupt
/// RegExp backtracking; the timeout covers both compilation and the full batch.
class TopicRegexEngine {
  TopicRegexEngine({this.budget = const Duration(seconds: 2)});

  final Duration budget;
  Future<void> _tail = Future.value();
  Isolate? _isolate;
  SendPort? _port;
  bool _disposed = false;

  Future<List<String?>> match(String pattern, List<String> titles) {
    final request = _tail.then((_) {
      if (_disposed) throw StateError('Regex worker disposed');
      return _request(pattern, titles);
    });
    _tail = request.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return request;
  }

  Future<List<String?>> _request(String pattern, List<String> titles) async {
    final reply = ReceivePort();
    final clock = Stopwatch()..start();
    try {
      if (_port == null) {
        final ready = ReceivePort();
        final starting = Isolate.spawn(_serve, ready.sendPort);
        try {
          try {
            _isolate = await starting.timeout(budget);
          } on TimeoutException {
            unawaited(
              starting.then<void>(
                (isolate) => isolate.kill(priority: Isolate.immediate),
                onError: (Object _, StackTrace __) {},
              ),
            );
            rethrow;
          }
          if (_disposed) throw StateError('Regex worker disposed');
          _port = await ready.first.timeout(budget - clock.elapsed) as SendPort;
        } finally {
          ready.close();
        }
      }
      _port!.send((reply.sendPort, pattern, titles));
      final response = await reply.first.timeout(budget - clock.elapsed);
      if (response case (final String message, final int? offset)) {
        throw FormatException(message, pattern, offset);
      }
      return (response as List).cast<String?>();
    } on FormatException {
      rethrow;
    } catch (_) {
      _reset();
      rethrow;
    } finally {
      reply.close();
    }
  }

  void _reset() {
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _port = null;
  }

  void dispose() {
    _disposed = true;
    _reset();
  }

  static void _serve(SendPort ready) {
    final port = ReceivePort();
    ready.send(port.sendPort);
    final compiled = LinkedHashMap<String, RegExp>();
    port.listen((request) {
      final (reply, pattern, titles) =
          request as (SendPort, String, List<String>);
      try {
        final re =
            compiled.remove(pattern) ?? RegExp(pattern, caseSensitive: false);
        compiled[pattern] = re;
        if (compiled.length > 4) compiled.remove(compiled.keys.first);
        reply.send([
          for (final title in titles) re.firstMatch(title)?.group(0),
        ]);
      } on FormatException catch (e) {
        reply.send((e.message, e.offset));
      }
    });
  }
}
