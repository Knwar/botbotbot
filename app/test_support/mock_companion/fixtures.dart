import 'dart:io';

import 'package:botbotbot/core/sse/sse_parser.dart';

/// One event of a recorded (or hand-written) `.sse` stream.
class FixtureEvent {
  const FixtureEvent(this.event, this.data);

  /// The SSE `event:` name (Hermes's own).
  final String event;

  /// The `data:` text, as recorded.
  final String data;

  @override
  String toString() => 'FixtureEvent($event, $data)';
}

/// A directory of `.sse` files the mock companion replays, by name:
/// `run.sse` for every run it creates, `chat_turn.sse` for a chat-stream turn.
///
/// The default set is hand-written and PROVISIONAL
/// (`fixtures/provisional/`). To replay the ones the companion contract test
/// records (`companion/test/fixtures/hermes/<tag>/`), point
/// `MOCK_COMPANION_FIXTURES` at that directory; no code changes:
///
///     MOCK_COMPANION_FIXTURES=../companion/test/fixtures/hermes/<tag> \
///       flutter test test/integration
///
/// Files are read with the app's own SSE parser: comments, `retry:` and the
/// upstream `id:` values are dropped (the mock numbers events per run, as the
/// companion's RunHub does).
class Fixtures {
  Fixtures(this.dir);

  /// `MOCK_COMPANION_FIXTURES`, else [provisionalDir].
  factory Fixtures.fromEnvironment() {
    final dir = Platform.environment[envVar];
    return Fixtures(dir == null || dir.isEmpty ? provisionalDir : dir);
  }

  static const envVar = 'MOCK_COMPANION_FIXTURES';

  /// Relative to the app package, where `flutter test` runs.
  static const provisionalDir =
      'test_support/mock_companion/fixtures/provisional';

  final String dir;
  final _cache = <String, List<FixtureEvent>>{};

  /// The events of `<dir>/<name>.sse`.
  Future<List<FixtureEvent>> load(String name) async {
    final cached = _cache[name];
    if (cached != null) return cached;
    final file = File('$dir/$name.sse');
    if (!file.existsSync()) {
      throw StateError('No fixture ${file.path} (set $envVar?)');
    }
    final events = await SseParser()
        .bind(file.openRead())
        .map((e) => FixtureEvent(e.event, e.data))
        .toList();
    return _cache[name] = events;
  }
}
