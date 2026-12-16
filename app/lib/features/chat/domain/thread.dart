import 'dart:convert';

import '../../../data/db/app_database.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../data/repositories/messages_repository.dart';

/// One row of the main thread, oldest first.
sealed class ThreadEntry {
  const ThreadEntry();
}

class MessageEntry extends ThreadEntry {
  const MessageEntry(this.message, {this.requests = const []});
  final Message message;

  /// Approval and clarify requests raised during this reply's turn: shown
  /// inside it, above its text, so the text that follows an answer is in
  /// view below them.
  final List<InboxItem> requests;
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

/// Messages in order, each turn's requests inside its reply (or at the end,
/// when that reply is not stored).
///
/// A reply still streaming comes last: a message that arrives meanwhile (one
/// the bot sent on its own) goes above it, so the reply grows where the user
/// is looking. Once done, its `createdAt` is its end ([ChatRepository.finish])
/// and it keeps that place.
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
  bool live(Message m) =>
      m.role == 'assistant' && m.status == MessageStatus.streaming;
  final ordered = [...messages.where((m) => !live(m)), ...messages.where(live)];
  return [
    for (final m in ordered)
      MessageEntry(m, requests: byReply[m.id] ?? const <InboxItem>[]),
    for (final i in loose) RequestEntry(i),
  ];
}

/// One entry of a turn's activity: a thought or a tool use.
sealed class ActivityItem {
  const ActivityItem();
}

/// What the model thought in one step. [full] is false while only the
/// streamed preview is known.
class ThoughtItem extends ActivityItem {
  const ThoughtItem(this.text, {this.full = false});
  final String text;
  final bool full;
}

enum ToolState { running, done, failed }

/// One tool call: Hermes's tool name, what it was asked, how it went.
class ToolItem extends ActivityItem {
  const ToolItem(this.name, {this.preview, this.state = ToolState.running});
  final String name;
  final String? preview;
  final ToolState state;

  ToolItem withState(ToolState s) => ToolItem(name, preview: preview, state: s);
}

/// A turn's thinking and tools, in order, for the collapsed activity row.
class TurnActivity {
  const TurnActivity(this.items);
  final List<ActivityItem> items;

  bool get isEmpty => items.isEmpty;
  bool get hasThinking => items.any((i) => i is ThoughtItem);
  int get toolCount => items.whereType<ToolItem>().length;

  /// The tool still running last, if any: what the live row names.
  ToolItem? get current {
    for (final i in items.reversed) {
      if (i is ToolItem && i.state == ToolState.running) return i;
    }
    return null;
  }
}

/// A tool step's name and preview from its label (`{"n","p"}`; older rows
/// stored a bare label, or the event name itself).
({String name, String? preview}) toolStepOf(String label) {
  try {
    final j = jsonDecode(label);
    if (j is Map && j['n'] is String) {
      final p = j['p'];
      return (name: j['n'] as String, preview: p is String ? p : null);
    }
  } on FormatException {
    // A bare label.
  }
  final bare = label.startsWith('tool.') ? 'tool' : label;
  return (name: bare, preview: null);
}

/// Builds a turn's activity from its steps (in seq order). Full reasoning,
/// stored when the turn completed, replaces the streamed previews one for
/// one, in order; any left over follows the last thought. A recovered turn's
/// reasoning ([ChatStepKind.reasoningInPlace]) stays where its step is.
TurnActivity turnActivity(List<RunStep> steps) {
  final items = <ActivityItem>[];
  final previews = <int>[];
  final reasoning = <String>[];
  for (final s in steps) {
    switch (s.kind) {
      case ChatStepKind.thinking:
        previews.add(items.length);
        items.add(ThoughtItem(s.label));
      case ChatStepKind.reasoningInPlace:
        items.add(ThoughtItem(s.label, full: true));
      case ChatStepKind.reasoning:
        reasoning.add(s.label);
      case ChatStepKind.toolStarted:
        final t = toolStepOf(s.label);
        items.add(ToolItem(t.name, preview: t.preview));
      case ChatStepKind.toolCompleted || ChatStepKind.toolFailed:
        final name = toolStepOf(s.label).name;
        final state = s.kind == ChatStepKind.toolFailed
            ? ToolState.failed
            : ToolState.done;
        final open = items.lastIndexWhere(
          (i) =>
              i is ToolItem && i.state == ToolState.running && i.name == name,
        );
        if (open >= 0) {
          items[open] = (items[open] as ToolItem).withState(state);
        } else {
          items.add(ToolItem(name, state: state));
        }
    }
  }
  var at = 0;
  for (; at < reasoning.length && at < previews.length; at++) {
    items[previews[at]] = ThoughtItem(reasoning[at], full: true);
  }
  if (at < reasoning.length) {
    final insertAt = previews.isEmpty ? 0 : previews.last + 1;
    items.insertAll(insertAt, [
      for (final r in reasoning.skip(at)) ThoughtItem(r, full: true),
    ]);
  }
  return TurnActivity(items);
}
