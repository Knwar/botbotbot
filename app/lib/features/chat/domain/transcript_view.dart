import '../../../data/db/app_database.dart';
import '../../../data/remote/transcript_dto.dart';
import '../../../data/repositories/chat_repository.dart';
import 'thread.dart';

/// One entry of a transcript read in full: what the person said, or one
/// answer of the bot with what it did on the way.
sealed class TranscriptEntry {
  const TranscriptEntry();
}

final class TranscriptAsk extends TranscriptEntry {
  const TranscriptAsk({required this.text, this.images = const []});
  final String text;
  final List<String> images;
}

final class TranscriptAnswer extends TranscriptEntry {
  const TranscriptAnswer({
    required this.text,
    required this.activity,
    required this.startedAt,
    required this.endedAt,
  });

  /// Empty when the turn ended without words (only tools, or cut short).
  final String text;
  final TurnActivity activity;
  final DateTime startedAt;
  final DateTime endedAt;
}

/// [rows] (oldest first) as asks and answers. The assistant and tool rows
/// between two answers fold into the activity of the later one; work left
/// without an answer is shown on its own.
List<TranscriptEntry> transcriptEntries(List<TranscriptRow> rows) {
  final entries = <TranscriptEntry>[];
  var span = <TranscriptRow>[];

  void answer(String text) {
    if (span.isEmpty) return;
    final steps = activitySteps(span);
    entries.add(
      TranscriptAnswer(
        text: text,
        activity: turnActivity([
          for (final (i, s) in steps.indexed)
            RunStep(
              runId: 'transcript',
              seq: i,
              kind: s.kind,
              label: s.label,
              at: span.first.at,
            ),
        ]),
        startedAt: span.first.at,
        endedAt: span.last.at,
      ),
    );
    span = [];
  }

  for (final r in rows) {
    switch (r.role) {
      case 'user':
        answer('');
        if (r.content.trim().isNotEmpty || r.images.isNotEmpty) {
          entries.add(TranscriptAsk(text: r.content.trim(), images: r.images));
        }
      case 'assistant':
        span.add(r);
        if (r.content.trim().isNotEmpty && r.toolCalls.isEmpty) {
          answer(r.content.trim());
        }
      case 'tool':
        span.add(r);
    }
  }
  answer('');
  return [
    for (final e in entries)
      if (e is! TranscriptAnswer || e.text.isNotEmpty || !e.activity.isEmpty) e,
  ];
}
