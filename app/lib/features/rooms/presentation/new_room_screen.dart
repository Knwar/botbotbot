import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/companion_gateway.dart' show RemoteError;
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../bots/presentation/labeled_field.dart';
import '../../chats/presentation/chats_format.dart';
import '../../shared/bot_avatar.dart';
import '../../shared/error_state_view.dart';

/// Make a room: a name and two to six bots; then it opens.
class NewRoomScreen extends ConsumerStatefulWidget {
  const NewRoomScreen({super.key});

  /// How many bots a room holds.
  static const minBots = 2;
  static const maxBots = 6;

  @override
  ConsumerState<NewRoomScreen> createState() => _NewRoomScreenState();
}

class _NewRoomScreenState extends ConsumerState<NewRoomScreen> {
  final _name = TextEditingController();
  final _picked = <String>[];
  var _busy = false;
  String? _failure;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _ready =>
      _name.text.trim().isNotEmpty &&
      _picked.length >= NewRoomScreen.minBots &&
      _picked.length <= NewRoomScreen.maxBots;

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      final room = await manage(
        () => ref
            .read(apiClientProvider)
            .createRoom(
              body: api.RoomCreate(name: _name.text.trim(), bots: _picked),
            ),
      );
      ref.invalidate(roomsProvider);
      if (mounted) context.pushReplacement(Routes.room(room.id));
    } on RemoteError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failure = failureText(context, e, l10n.chatsNewRoomFailed);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final bots = ref.watch(botsProvider);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: l10n.chatsClose,
          onPressed: _busy ? null : () => context.pop(),
        ),
        titleSpacing: 0,
        title: Text(l10n.chatsNewRoom),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              key: const ValueKey('new-room-create'),
              style: FilledButton.styleFrom(minimumSize: const Size(64, 40)),
              onPressed: _ready && !_busy ? _create : null,
              child: _busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.chatsCreate),
            ),
          ),
        ],
      ),
      body: switch (bots) {
        AsyncValue(:final value?) => ListView(
          padding: const EdgeInsets.fromLTRB(
            DsSpacing.screen,
            DsSpacing.m,
            DsSpacing.screen,
            DsSpacing.xl,
          ),
          children: [
            if (_failure != null) ...[
              DsCard(
                tone: DsTone.danger,
                child: Text(_failure!, style: TextStyle(color: p.text)),
              ),
              const SizedBox(height: 14),
            ],
            LabeledField(
              fieldKey: const ValueKey('new-room-name'),
              label: l10n.chatsRoomName,
              hint: l10n.chatsRoomNameHint,
              controller: _name,
              enabled: !_busy,
              onChanged: (_) => setState(() {}),
            ),
            DsSectionLabel(
              l10n.chatsRoomPick(
                _picked.length,
                NewRoomScreen.minBots,
                NewRoomScreen.maxBots,
              ),
            ),
            for (final b in value) _pickRow(b),
          ],
        ),
        AsyncValue(:final error?) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(allBotsProvider),
        ),
        _ => DsStateView.loading(title: l10n.chatsLoading),
      },
    );
  }

  Widget _pickRow(api.Bot b) {
    final p = DsPalette.of(context);
    final on = _picked.contains(b.id);
    final full = _picked.length >= NewRoomScreen.maxBots;
    return CheckboxListTile(
      key: ValueKey('new-room-bot-${b.id}'),
      contentPadding: EdgeInsets.zero,
      value: on,
      onChanged: _busy || (!on && full)
          ? null
          : (v) =>
                setState(() => v! ? _picked.add(b.id) : _picked.remove(b.id)),
      secondary: BotAvatar(bot: b, size: 40),
      title: Text(b.displayName),
      subtitle: b.role == null
          ? null
          : Text(b.role!, style: TextStyle(color: p.textMuted)),
    );
  }
}
