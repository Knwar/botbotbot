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
/// ID, or the `chat:<session>:<turn>` key of a chat turn, spec §8, ADR 8): they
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

/// One tool call: Hermes's tool name, what it was asked, how it went, and
/// (once known) its arguments, its output and how long it took.
class ToolItem extends ActivityItem {
  const ToolItem(
    this.name, {
    this.preview,
    this.state = ToolState.running,
    this.args,
    this.output,
    this.duration,
  });
  final String name;
  final String? preview;
  final ToolState state;

  /// The arguments, as Hermes sent them (usually JSON text).
  final String? args;

  /// What the tool answered (possibly cut short).
  final String? output;
  final Duration? duration;

  ToolItem copyWith({
    ToolState? state,
    String? args,
    String? output,
    Duration? duration,
  }) => ToolItem(
    name,
    preview: preview,
    state: state ?? this.state,
    args: args ?? this.args,
    output: output ?? this.output,
    duration: duration ?? this.duration,
  );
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

/// What a tool step's label says (`{"n","p","a","o","d"}`; older rows
/// stored a bare label, or the event name itself).
typedef ToolStep = ({
  String name,
  String? preview,
  String? args,
  String? output,
  Duration? duration,
});

ToolStep toolStepOf(String label) {
  try {
    final j = jsonDecode(label);
    if (j is Map && j['n'] is String) {
      String? text(Object? v) => v is String && v.isNotEmpty ? v : null;
      final d = j['d'];
      return (
        name: j['n'] as String,
        preview: text(j['p']),
        args: text(j['a']),
        output: text(j['o']),
        duration: d is num ? Duration(milliseconds: (d * 1000).round()) : null,
      );
    }
  } on FormatException {
    // A bare label.
  }
  final bare = label.startsWith('tool.') ? 'tool' : label;
  return (name: bare, preview: null, args: null, output: null, duration: null);
}

/// Builds a turn's activity from its steps (in seq order). Full reasoning,
/// stored when the turn completed, replaces the streamed previews one for
/// one, in order; any left over follows the last thought. A recovered turn's
/// reasoning ([ChatStepKind.reasoningInPlace]) stays where its step is.
/// A tool's duration is what Hermes said, else the time between its start
/// and end steps; its arguments and output come from its steps or, stored
/// at the end, from the turn's transcript ([ChatStepKind.toolResult]: the
/// n-th result of a tool fills in the n-th call of that tool).
TurnActivity turnActivity(List<RunStep> steps) {
  final items = <ActivityItem>[];
  final previews = <int>[];
  final reasoning = <String>[];
  final startedAt = <int, DateTime>{};
  final results = <ToolStep>[];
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
        startedAt[items.length] = s.at;
        items.add(ToolItem(t.name, preview: t.preview, args: t.args));
      case ChatStepKind.toolCompleted || ChatStepKind.toolFailed:
        final t = toolStepOf(s.label);
        final state = s.kind == ChatStepKind.toolFailed
            ? ToolState.failed
            : ToolState.done;
        final open = items.lastIndexWhere(
          (i) =>
              i is ToolItem && i.state == ToolState.running && i.name == t.name,
        );
        if (open >= 0) {
          final began = startedAt[open];
          items[open] = (items[open] as ToolItem).copyWith(
            state: state,
            output: t.output,
            duration:
                t.duration ?? (began == null ? null : s.at.difference(began)),
          );
        } else {
          items.add(
            ToolItem(
              t.name,
              state: state,
              output: t.output,
              duration: t.duration,
            ),
          );
        }
      case ChatStepKind.toolResult:
        results.add(toolStepOf(s.label));
    }
  }
  final filled = <int>{};
  for (final r in results) {
    final at = items.indexed
        .where((e) => e.$2 is ToolItem && (e.$2 as ToolItem).name == r.name)
        .map((e) => e.$1)
        .where((i) => !filled.contains(i))
        .firstOrNull;
    if (at == null) {
      items.add(
        ToolItem(r.name, state: ToolState.done, args: r.args, output: r.output),
      );
      continue;
    }
    filled.add(at);
    final t = items[at] as ToolItem;
    items[at] = t.copyWith(
      // The transcript's arguments and output are whole; the stream's are
      // a start.
      args: r.args,
      output: r.output,
      state: t.state == ToolState.running ? ToolState.done : null,
    );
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
