import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../data/db/app_database.dart';
import '../../bots/application/bots_providers.dart';
import '../../inbox/application/inbox_providers.dart';
import '../../inbox/application/inbox_source.dart';
import '../../shared/bot_avatar.dart';
import '../../shared/error_state_view.dart';
import '../application/chats_providers.dart';
import 'chats_format.dart';

enum _Filter { all, running, needsYou, rooms }

/// Chats: one row per bot and per room, a search, filters (running, needs
/// you, rooms) and "New bot" (design: Main). Until the phone is paired it
/// shows the way to pairing.
class ChatsScreen extends ConsumerStatefulWidget {
  const ChatsScreen({super.key, this.now = DateTime.now});

  /// The clock the row times are relative to.
  final DateTime Function() now;

  @override
  ConsumerState<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends ConsumerState<ChatsScreen> {
  final _search = TextEditingController();
  var _filter = _Filter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref
      ..invalidate(activityProvider)
      ..invalidate(roomsProvider)
      ..invalidate(machineProvider);
    await ref.refresh(allBotsProvider.future).then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paired = ref.watch(serverUrlProvider).value != null;
    final rooms = _filter == _Filter.rooms;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DsScreenTitle(
              l10n.chatsTitle,
              trailing: paired ? const _MachinePill() : null,
            ),
            Expanded(
              child: paired
                  ? _body(context)
                  : DsStateView(
                      icon: Icons.smart_toy_outlined,
                      title: l10n.homeEmptyTitle,
                      message: l10n.homeEmptyMessage,
                      actionLabel: l10n.homePairButton,
                      onAction: () => context.push(Routes.pair),
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: paired
          ? _NewButton(
              label: rooms ? l10n.chatsNewRoom : l10n.chatsNewBot,
              longPressHint: rooms ? null : l10n.chatsNewRoom,
              onTap: () => context.push(rooms ? Routes.newRoom : Routes.newBot),
              onLongPress: () => context.push(Routes.newRoom),
            )
          : null,
    );
  }

  /// The bots hidden from Chats; one opens its profile, to show it again.
  Future<void> _showHidden(BuildContext context) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final l10n = AppLocalizations.of(context);
          final hidden =
              ref.watch(hiddenBotsProvider).value ?? const <api.Bot>[];
          return ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              DsSectionLabel(l10n.chatsHiddenTitle),
              for (final b in hidden)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: BotAvatar(bot: b, size: 36),
                  title: Text(b.displayName),
                  subtitle: b.role == null ? null : Text(b.role!),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.pop(context, b.id),
                ),
            ],
          );
        },
      ),
    );
    if (id != null && context.mounted) {
      await context.push(Routes.botProfile(id));
    }
  }

  Widget _body(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bots = ref.watch(botsProvider);
    final running = ref.watch(runningByBotProvider);
    final needsYou = ref.watch(needsYouBotsProvider);
    final allRooms = ref.watch(roomsProvider).value ?? const <api.Room>[];
    final hidden = ref.watch(hiddenBotsProvider).value ?? const <api.Bot>[];
    final everyBot = ref.watch(allBotsProvider).value ?? const <api.Bot>[];
    final query = _search.text.trim().toLowerCase();
    bool matches(String name) =>
        query.isEmpty || name.toLowerCase().contains(query);

    final Widget list;
    if (!bots.hasValue) {
      list = bots.hasError
          ? ErrorStateView(error: bots.error!, onRetry: _refresh)
          : DsStateView.loading(title: l10n.chatsLoading);
    } else {
      final allBots = bots.value!;
      // Rooms may hold hidden bots too.
      final colors = {for (final b in everyBot) b.id: b.color};
      final names = {for (final b in everyBot) b.id: b.displayName};
      final shownBots = [
        if (_filter != _Filter.rooms)
          for (final b in allBots)
            if (matches(b.displayName) &&
                (_filter != _Filter.running || running.containsKey(b.id)) &&
                (_filter != _Filter.needsYou || needsYou.contains(b.id)))
              b,
      ];
      final shownRooms = [
        if (_filter == _Filter.all || _filter == _Filter.rooms)
          for (final r in allRooms)
            if (matches(r.name)) r,
      ];
      final rows = [
        for (final b in shownBots)
          _BotRow(
            bot: b,
            running: running[b.id],
            needsYou: needsYou.contains(b.id),
            now: widget.now,
          ),
        for (final r in shownRooms)
          _RoomRow(room: r, colors: colors, names: names, now: widget.now),
        if (_filter == _Filter.all && query.isEmpty && hidden.isNotEmpty)
          Center(
            child: TextButton(
              key: const ValueKey('chats-hidden'),
              onPressed: () => _showHidden(context),
              child: Text(l10n.chatsHiddenCount(hidden.length)),
            ),
          ),
      ];
      list = RefreshIndicator(
        onRefresh: _refresh,
        child: rows.isEmpty
            ? CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _empty(context, allBots, allRooms, query),
                  ),
                ],
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 96),
                children: rows,
              ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            DsSpacing.screen,
            14,
            DsSpacing.screen,
            0,
          ),
          child: _SearchField(
            controller: _search,
            onChanged: () => setState(() {}),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(
            DsSpacing.screen,
            12,
            DsSpacing.screen,
            6,
          ),
          child: Row(
            spacing: DsSpacing.s,
            children: [
              for (final (f, label) in [
                (_Filter.all, l10n.chatsFilterAll),
                (_Filter.running, l10n.chatsFilterRunning(running.length)),
                (_Filter.needsYou, l10n.chatsFilterNeedsYou(needsYou.length)),
                (_Filter.rooms, l10n.chatsFilterRooms),
              ])
                DsFilterPill(
                  label: label,
                  selected: _filter == f,
                  onTap: () => setState(() => _filter = f),
                ),
            ],
          ),
        ),
        Expanded(child: list),
      ],
    );
  }

  /// Why the list is empty, and what to do about it.
  Widget _empty(
    BuildContext context,
    List<api.Bot> bots,
    List<api.Room> rooms,
    String query,
  ) {
    final l10n = AppLocalizations.of(context);
    if (query.isNotEmpty) {
      return DsStateView(
        icon: Icons.search_off_rounded,
        title: l10n.chatsNoMatch(_search.text.trim()),
      );
    }
    return switch (_filter) {
      _Filter.rooms => DsStateView(
        icon: Icons.groups_outlined,
        title: l10n.chatsNoRoomsTitle,
        message: l10n.chatsNoRoomsMessage,
        actionLabel: l10n.chatsNewRoom,
        onAction: () => context.push(Routes.newRoom),
      ),
      _Filter.running => DsStateView(
        icon: Icons.hourglass_empty_rounded,
        title: l10n.chatsNoneRunning,
      ),
      _Filter.needsYou => DsStateView(
        icon: Icons.task_alt_rounded,
        title: l10n.chatsNoneWaiting,
      ),
      _Filter.all => DsStateView(
        icon: Icons.smart_toy_outlined,
        title: l10n.chatsNoBotsTitle,
        message: l10n.chatsNoBotsMessage,
        actionLabel: l10n.chatsNewBot,
        onAction: () => context.push(Routes.newBot),
      ),
    };
  }
}

/// The machine's name and whether it answers; opens Machines.
class _MachinePill extends ConsumerWidget {
  const _MachinePill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final machine = ref.watch(machineProvider);
    final online = machine.hasValue;
    final offline = !online && machine.hasError;
    return Material(
      color: p.surface,
      shape: StadiumBorder(side: BorderSide(color: p.border)),
      child: InkWell(
        key: const ValueKey('chats-machine'),
        customBorder: const StadiumBorder(),
        onTap: () => context.push(Routes.machine),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DsStatusDot(tone: online ? DsTone.ok : DsTone.neutral),
              const SizedBox(width: DsSpacing.s),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: Text(
                  machine.value?.name ?? l10n.chatsMachine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DsTheme.mono(
                    context,
                    size: 13,
                    weight: FontWeight.w500,
                  ),
                ),
              ),
              if (online || offline) ...[
                const SizedBox(width: DsSpacing.s),
                Text(
                  online ? l10n.chatsMachineOnline : l10n.chatsMachineOffline,
                  style: TextStyle(fontSize: 13, color: p.textMuted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(DsRadius.field),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 18, color: p.textMuted),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              key: const ValueKey('chats-search'),
              controller: controller,
              onChanged: (_) => onChanged(),
              textInputAction: TextInputAction.search,
              style: TextStyle(fontSize: 15, color: p.text),
              decoration: InputDecoration(
                hintText: l10n.chatsSearchHint,
                filled: false,
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 18),
              color: p.textMuted,
              tooltip: l10n.chatsSearchClear,
              onPressed: () {
                controller.clear();
                onChanged();
              },
            ),
        ],
      ),
    );
  }
}

/// One row of the list: a face, a name and time, and a preview line.
class _Row extends StatelessWidget {
  const _Row({
    required this.face,
    required this.name,
    required this.time,
    required this.preview,
    required this.onTap,
  });

  final Widget face;
  final String name;
  final String? time;
  final Widget preview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: DsSpacing.screen,
          vertical: 12,
        ),
        child: Row(
          children: [
            face,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DsTheme.display(
                            context,
                            size: 16,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (time != null) ...[
                        const SizedBox(width: DsSpacing.s),
                        Text(
                          time!,
                          style: TextStyle(fontSize: 12, color: p.textFaint),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  DefaultTextStyle.merge(
                    style: TextStyle(fontSize: 13, color: p.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    child: preview,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BotRow extends ConsumerWidget {
  const _BotRow({
    required this.bot,
    required this.running,
    required this.needsYou,
    required this.now,
  });

  final api.Bot bot;
  final api.ActivityRunning? running;
  final bool needsYou;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final last = ref.watch(lastMessageProvider(bot.id)).value;
    final lastText = last == null
        ? (bot.role ?? l10n.chatsSayHi)
        : last.role == 'user'
        ? l10n.chatsYouSaid(plainPreview(last.content))
        : plainPreview(last.content);
    final r = running;

    final Widget preview;
    if (r != null) {
      final step = r.step;
      final steps = r.steps;
      preview = Row(
        children: [
          SizedBox.square(
            dimension: 12,
            child: CircularProgressIndicator(strokeWidth: 1.6, color: p.ok),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              step != null && steps != null
                  ? l10n.chatsRunningStep(r.name, step, steps)
                  : l10n.chatsRunning(r.name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: p.ok),
            ),
          ),
        ],
      );
    } else if (needsYou) {
      preview = Row(
        children: [
          Expanded(
            child: Text(lastText, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: DsSpacing.s),
          DsTag(l10n.chatsNeedsYou),
        ],
      );
    } else {
      preview = Text(
        lastText,
        style: TextStyle(color: last == null ? p.textFaint : p.textMuted),
      );
    }

    final at = r != null ? (r.startedAt ?? now()) : last?.createdAt;
    return _Row(
      face: BotAvatar(bot: bot),
      name: bot.displayName,
      time: at == null ? null : chatTimeLabel(context, at, now: now()),
      preview: preview,
      onTap: () => _open(context, ref),
    );
  }

  /// The Bot Chat; when the bot needs you somewhere else (a task, a side
  /// chat), Activity, where that request is shown and answered.
  Future<void> _open(BuildContext context, WidgetRef ref) async {
    var route = Routes.bot(bot.id);
    if (needsYou) {
      final open = ref.read(openInboxProvider).value ?? const <InboxItem>[];
      final item = open.where((i) => i.botId == bot.id).firstOrNull;
      if (item != null) {
        try {
          final source = await ref.read(inboxSourceOf(item).future);
          if (source.place != InboxPlace.botChat) route = Routes.activity;
        } on Object {
          route = Routes.activity;
        }
      }
    }
    if (!context.mounted) return;
    // Activity is a tab: switch to it rather than stack it.
    route == Routes.activity ? context.go(route) : await context.push(route);
  }
}

class _RoomRow extends StatelessWidget {
  const _RoomRow({
    required this.room,
    required this.colors,
    required this.names,
    required this.now,
  });

  final api.Room room;
  final Map<String, String> colors;
  final Map<String, String> names;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = room.lastText;
    final author = room.lastAuthor;
    final at = room.lastAt ?? room.updatedAt;
    return _Row(
      face: RoomFace(
        colors: [
          for (final id in room.bots)
            dsParseHex(colors[id]) ?? DsBotColors.yellow,
        ],
      ),
      name: room.name,
      time: at == null ? null : chatTimeLabel(context, at, now: now()),
      preview: Text(
        text == null
            ? l10n.chatsRoomEmpty
            : author == null
            ? l10n.chatsYouSaid(plainPreview(text))
            : text.trim().isEmpty
            ? l10n.chatsRoomCouldNotAnswer(names[author] ?? author)
            : l10n.chatsAuthorSaid(names[author] ?? author, plainPreview(text)),
      ),
      onTap: () => context.push(Routes.room(room.id)),
    );
  }
}

/// The floating "New bot" pill; a long press opens a new room.
class _NewButton extends StatelessWidget {
  const _NewButton({
    required this.label,
    required this.onTap,
    required this.onLongPress,
    this.longPressHint,
  });

  final String label;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final String? longPressHint;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Semantics(
      button: true,
      onLongPressHint: longPressHint,
      child: Material(
        color: p.accent,
        elevation: 2,
        shape: const StadiumBorder(),
        child: InkWell(
          key: const ValueKey('chats-new'),
          customBorder: const StadiumBorder(),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Container(
            height: 52,
            padding: const EdgeInsets.fromLTRB(16, 0, 20, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, color: p.onAccent),
                const SizedBox(width: DsSpacing.s),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: p.onAccent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
