import '../../../data/db/app_database.dart';
import '../../../data/repositories/chat_repository.dart';

/// One row of the main thread, oldest first.
sealed class ThreadEntry {
  const ThreadEntry();
}

class MessageEntry extends ThreadEntry {
  const MessageEntry(this.message);
  final Message message;
}

/// An approval or clarify card shown inline, backed by its inbox item.
class RequestEntry extends ThreadEntry {
  const RequestEntry(this.item);
  final InboxItem item;
}

/// Whether [item] belongs to the thread of [sessionId].
///
/// A chat turn's items carry the run the turn is recorded under (Hermes's run
/// ID, or the companion's `chat:<session>:<turn>` key, spec §8, ADR 8): they
/// match a turn of this session by `runId` (an item's `promptId` tells its
/// prompts apart within the run); when no turn row matches, the stored
/// `sessionId`, or the key's session part, is the fallback.
bool belongsToThread(InboxItem item, String sessionId, Set<String> turnRunIds) {
  final runId = item.runId;
  if (runId != null && turnRunIds.contains(runId)) return true;
  if (item.sessionId != null) return item.sessionId == sessionId;
  return runId != null && runId.startsWith('chat:$sessionId:');
}

/// Messages in order, with each request card right after the reply of the
/// turn it was raised in (or at the end, when that reply is not stored).
List<ThreadEntry> buildThread({
  required List<Message> messages,
  required List<InboxItem> requests,
  required List<Run> turns,
  required String sessionId,
  bool Function(InboxItem item)? allow,
}) {
  final turnIds = {for (final t in turns) t.runId};
  final mine = [
    for (final i in requests)
      if (belongsToThread(i, sessionId, turnIds) && (allow?.call(i) ?? true)) i,
  ];
  final byReply = <String, List<InboxItem>>{};
  final loose = <InboxItem>[];
  final replyIds = {
    for (final m in messages)
      if (m.runId != null && m.role == 'assistant') m.id,
  };
  for (final i in mine) {
    final reply = ChatRepository.assistantId(i.runId!);
    if (replyIds.contains(reply)) {
      (byReply[reply] ??= []).add(i);
    } else {
      loose.add(i);
    }
  }
  return [
    for (final m in messages) ...[
      MessageEntry(m),
      for (final i in byReply[m.id] ?? const <InboxItem>[]) RequestEntry(i),
    ],
    for (final i in loose) RequestEntry(i),
  ];
}

/// A tool chip: [done] once its `tool.completed` arrived.
class ToolChip {
  const ToolChip(this.label, {this.done = false});
  final String label;
  final bool done;
}

/// Chips from a turn's tool steps: each `tool.started` is a chip, closed by
/// the next `tool.completed` with the same label.
List<ToolChip> toolChips(List<RunStep> steps) {
  final chips = <ToolChip>[];
  for (final s in steps) {
    if (s.kind == ChatStepKind.toolStarted) {
      chips.add(ToolChip(s.label));
    } else if (s.kind == ChatStepKind.toolCompleted) {
      final open = chips.lastIndexWhere((c) => !c.done && c.label == s.label);
      if (open >= 0) {
        chips[open] = ToolChip(s.label, done: true);
      } else {
        chips.add(ToolChip(s.label, done: true));
      }
    }
  }
  return chips;
}
