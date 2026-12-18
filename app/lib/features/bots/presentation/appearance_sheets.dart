import 'dart:typed_data';

import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/companion_gateway.dart' show RemoteError;
import '../../../l10n/gen/app_localizations.dart';
import '../../chat/presentation/chat_backdrop.dart';
import '../../chats/presentation/chats_format.dart';
import '../../shared/bot_avatar.dart';
import '../application/appearance_providers.dart';
import '../application/bots_providers.dart';
import '../application/photo_tools.dart';
import 'crop_screen.dart';

/// How many generated pictures the picker offers at a time.
const pictureChoices = 6;

/// Opens [BotPictureSheet] for [botId].
Future<void> showBotPictureSheet(BuildContext context, String botId) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BotPictureSheet(botId: botId),
    );

/// Opens [BackgroundSheet]: the bot's background, or the side chat
/// [sessionId]'s own.
Future<void> showBackgroundSheet(
  BuildContext context,
  String botId, {
  String? sessionId,
}) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => BackgroundSheet(botId: botId, sessionId: sessionId),
);

/// The name of a background, for rows and labels.
String backgroundName(AppLocalizations l10n, api.ChatBackground? b) =>
    switch (b?.kind) {
      api.ChatBackgroundKind.preset => l10n.appearanceBackdrop(b?.preset ?? ''),
      api.ChatBackgroundKind.photo => l10n.appearancePhoto,
      _ => l10n.appearanceNone,
    };

/// Picks a photo, lets the user frame it, uploads it; its image ID, or null
/// when the user backed out. Refusals throw [RemoteError].
Future<String?> _pickPicture(
  BuildContext context,
  WidgetRef ref,
  String botId,
) async {
  final raw = await ref.read(photoSourceProvider).pick();
  if (raw == null || !context.mounted) return null;
  final prepared = await ref.read(photoProcessorProvider).prepare(raw);
  if (!context.mounted) return null;
  if (prepared == null) {
    _say(context, AppLocalizations.of(context).appearanceNotAnImage);
    return null;
  }
  final cropped = await cropPicture(context, prepared);
  if (cropped == null) return null;
  return ref.read(appearanceActionsProvider).upload(botId, cropped);
}

/// Picks a photo for a background, shrinks it and uploads it.
Future<String?> _pickBackground(
  BuildContext context,
  WidgetRef ref,
  String botId,
) async {
  final raw = await ref.read(photoSourceProvider).pick();
  if (raw == null || !context.mounted) return null;
  final processor = ref.read(photoProcessorProvider);
  final prepared = await processor.prepare(raw);
  if (!context.mounted) return null;
  if (prepared == null) {
    _say(context, AppLocalizations.of(context).appearanceNotAnImage);
    return null;
  }
  final Uint8List jpeg = await processor.background(prepared.bytes);
  return ref.read(appearanceActionsProvider).upload(botId, jpeg);
}

void _say(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

/// A bot's picture: a few generated ones to pick from (Shuffle for more),
/// or a photo from the phone; changes apply at once, on every phone.
class BotPictureSheet extends ConsumerStatefulWidget {
  const BotPictureSheet({super.key, required this.botId});

  final String botId;

  @override
  ConsumerState<BotPictureSheet> createState() => _BotPictureSheetState();
}

class _BotPictureSheetState extends ConsumerState<BotPictureSheet> {
  List<String>? _seeds;
  var _busy = false;

  List<String> _fresh(String current) => [
    current,
    for (var i = 1; i < pictureChoices; i++) DsAvatarSpec.randomSeed(),
  ];

  Future<void> _run(Future<void> Function() change) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await change();
    } on RemoteError catch (e) {
      if (mounted) {
        _say(context, failureText(context, e, l10n.chatsChangeFailed));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final bot = ref.watch(botProvider(widget.botId)).value;
    if (bot == null) return const SizedBox(height: 200);
    final actions = ref.read(appearanceActionsProvider);
    final avatar = bot.appearance?.avatar;
    final seed = avatarSeedOf(bot);
    final photo = avatar?.kind == api.BotAvatarKind.photo;
    final seeds = _seeds ??= _fresh(seed);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.appearancePictureTitle(bot.displayName),
              style: DsTheme.display(
                context,
                size: 20,
                weight: FontWeight.w600,
              ),
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: DsProgressBar(tone: DsTone.accent),
              ),
            const SizedBox(height: DsSpacing.m),
            Center(child: BotAvatar(bot: bot, size: 96)),
            DsSectionLabel(l10n.appearanceGenerated),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final (i, s) in seeds.indexed)
                  Semantics(
                    button: true,
                    selected: !photo && s == seed,
                    label: l10n.appearancePictureChoice(i + 1),
                    child: InkWell(
                      key: ValueKey('picture-choice-$i'),
                      borderRadius: BorderRadius.circular(DsRadius.field),
                      onTap: _busy || (!photo && s == seed)
                          ? null
                          : () => _run(
                              () => actions.setAvatar(
                                bot.id,
                                api.BotAvatar(
                                  kind: api.BotAvatarKind.generated,
                                  seed: s,
                                ),
                              ),
                            ),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(DsRadius.field),
                          border: Border.all(
                            width: 2,
                            color: !photo && s == seed
                                ? p.accent
                                : const Color(0x00000000),
                          ),
                        ),
                        child: GeneratedBotAvatar(bot: bot, seed: s, size: 56),
                      ),
                    ),
                  ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const ValueKey('picture-shuffle'),
                onPressed: _busy
                    ? null
                    : () => setState(() => _seeds = _fresh(seed)),
                icon: const Icon(Icons.shuffle_rounded, size: 18),
                label: Text(l10n.chatsShuffleFace),
              ),
            ),
            DsSectionLabel(l10n.appearancePhoto),
            Wrap(
              spacing: DsSpacing.s,
              runSpacing: DsSpacing.s,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('picture-choose-photo'),
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                          final id = await _pickPicture(context, ref, bot.id);
                          if (id == null) return;
                          await actions.setAvatar(
                            bot.id,
                            api.BotAvatar(
                              kind: api.BotAvatarKind.photo,
                              seed: seed,
                              imageId: id,
                            ),
                          );
                        }),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: Text(l10n.appearanceChoosePhoto),
                ),
                if (photo)
                  TextButton(
                    key: const ValueKey('picture-remove-photo'),
                    style: TextButton.styleFrom(foregroundColor: p.danger),
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => actions.setAvatar(
                              bot.id,
                              api.BotAvatar(
                                kind: api.BotAvatarKind.generated,
                                seed: seed,
                              ),
                            ),
                          ),
                    child: Text(l10n.appearanceRemovePhoto),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What a conversation shows behind it: nothing, a drawn background, or a
/// photo with Dim and Blur. For a side chat, "Same as Bot Chat" too. A
/// preview with sample messages shows it before Save.
class BackgroundSheet extends ConsumerStatefulWidget {
  const BackgroundSheet({super.key, required this.botId, this.sessionId});

  final String botId;

  /// A side chat: its own background over the bot's.
  final String? sessionId;

  @override
  ConsumerState<BackgroundSheet> createState() => _BackgroundSheetState();
}

class _BackgroundSheetState extends ConsumerState<BackgroundSheet> {
  static const _none = api.ChatBackground(kind: api.ChatBackgroundKind.none);

  /// The choice; null: the side chat follows the bot's.
  api.ChatBackground? _draft;
  var _loaded = false;
  var _busy = false;

  void _load(api.Bot bot) {
    if (_loaded) return;
    _loaded = true;
    final look = bot.appearance;
    final sid = widget.sessionId;
    _draft = sid == null
        ? look?.background ?? _none
        : look?.chats.where((c) => c.sessionId == sid).firstOrNull?.background;
  }

  Future<void> _photo(api.Bot bot) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final id = await _pickBackground(context, ref, bot.id);
      if (id != null && mounted) {
        setState(
          () => _draft = api.ChatBackground(
            kind: api.ChatBackgroundKind.photo,
            imageId: id,
            dim: 0.3,
            blur: 0,
          ),
        );
      }
    } on RemoteError catch (e) {
      if (mounted) {
        _say(context, failureText(context, e, l10n.chatsChangeFailed));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save(api.Bot bot) async {
    final l10n = AppLocalizations.of(context);
    final actions = ref.read(appearanceActionsProvider);
    setState(() => _busy = true);
    try {
      if (widget.sessionId case final sid?) {
        await actions.setChatBackground(bot.id, sid, _draft);
      } else {
        await actions.setBackground(bot.id, _draft ?? _none);
      }
      if (mounted) Navigator.pop(context);
    } on RemoteError catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _say(context, failureText(context, e, l10n.chatsChangeFailed));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bot = ref.watch(botProvider(widget.botId)).value;
    if (bot == null) return const SizedBox(height: 200);
    _load(bot);
    final side = widget.sessionId != null;
    final draft = _draft;
    final shown = draft ?? backgroundFor(bot, null);
    final photo = draft?.kind == api.ChatBackgroundKind.photo ? draft : null;
    bool isPreset(DsBackdrop b) =>
        draft?.kind == api.ChatBackgroundKind.preset && draft?.preset == b.id;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              side
                  ? l10n.appearanceChatBackgroundTitle
                  : l10n.appearanceBackgroundTitle(bot.displayName),
              style: DsTheme.display(
                context,
                size: 20,
                weight: FontWeight.w600,
              ),
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: DsProgressBar(tone: DsTone.accent),
              ),
            const SizedBox(height: DsSpacing.m),
            _Preview(bot: bot, background: shown),
            const SizedBox(height: DsSpacing.m),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (side)
                  _Tile(
                    key: const ValueKey('background-inherit'),
                    label: l10n.appearanceSameAsBotChat,
                    selected: draft == null,
                    onTap: _busy ? null : () => setState(() => _draft = null),
                    child: ChatBackdrop(
                      botId: bot.id,
                      background: backgroundFor(bot, null),
                      child: const Center(
                        child: Icon(Icons.subdirectory_arrow_left_rounded),
                      ),
                    ),
                  ),
                _Tile(
                  key: const ValueKey('background-none'),
                  label: l10n.appearanceNone,
                  selected: draft?.kind == api.ChatBackgroundKind.none,
                  onTap: _busy ? null : () => setState(() => _draft = _none),
                  child: const SizedBox.expand(),
                ),
                for (final b in DsBackdrop.values)
                  _Tile(
                    key: ValueKey('background-${b.id}'),
                    label: l10n.appearanceBackdrop(b.id),
                    selected: isPreset(b),
                    onTap: _busy
                        ? null
                        : () => setState(
                            () => _draft = api.ChatBackground(
                              kind: api.ChatBackgroundKind.preset,
                              preset: b.id,
                            ),
                          ),
                    child: DsBackdropView(backdrop: b),
                  ),
                _Tile(
                  key: const ValueKey('background-photo'),
                  label: l10n.appearanceChoosePhoto,
                  selected: photo != null,
                  onTap: _busy ? null : () => _photo(bot),
                  child: photo == null
                      ? const Center(
                          child: Icon(Icons.add_photo_alternate_outlined),
                        )
                      : PhotoBackdrop(
                          botId: bot.id,
                          imageId: photo.imageId!,
                          dim: photo.dim ?? 0.3,
                          blur: photo.blur ?? 0,
                        ),
                ),
              ],
            ),
            if (photo != null) ...[
              const SizedBox(height: DsSpacing.m),
              _SliderRow(
                key: const ValueKey('background-dim'),
                label: l10n.appearanceDim,
                value: (photo.dim ?? 0.3).toDouble(),
                max: 0.9,
                onChanged: (v) => setState(
                  () => _draft = api.ChatBackground(
                    kind: photo.kind,
                    imageId: photo.imageId,
                    dim: v,
                    blur: photo.blur,
                  ),
                ),
              ),
              _SliderRow(
                key: const ValueKey('background-blur'),
                label: l10n.appearanceBlur,
                value: (photo.blur ?? 0).toDouble(),
                max: 1,
                onChanged: (v) => setState(
                  () => _draft = api.ChatBackground(
                    kind: photo.kind,
                    imageId: photo.imageId,
                    dim: photo.dim,
                    blur: v,
                  ),
                ),
              ),
            ],
            const SizedBox(height: DsSpacing.l),
            FilledButton(
              key: const ValueKey('background-save'),
              onPressed: _busy ? null : () => _save(bot),
              child: Text(l10n.chatsSave),
            ),
          ],
        ),
      ),
    );
  }
}

/// A sample of the conversation over [background]: a message of the user's
/// and a reply, as the chat shows them.
class _Preview extends StatelessWidget {
  const _Preview({required this.bot, required this.background});

  final api.Bot bot;
  final api.ChatBackground? background;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(DsRadius.card),
      child: SizedBox(
        height: 180,
        child: DecoratedBox(
          decoration: BoxDecoration(color: p.background),
          child: ChatBackdrop(
            botId: bot.id,
            background: background,
            // The newest messages sit at the bottom, as in the chat; with
            // large text the oldest are cut off at the top.
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.bottomCenter,
                maxHeight: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: p.userBubble,
                            borderRadius: BorderRadius.circular(
                              DsRadius.bubble,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            child: Text(
                              l10n.appearancePreviewUser,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          BotAvatar(bot: bot, size: 24),
                          const SizedBox(width: 8),
                          Flexible(
                            child: BackdropBubble(
                              child: Text(
                                l10n.appearancePreviewBot,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: p.text,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One background to pick: a swatch and its name.
class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(DsRadius.field),
        onTap: onTap,
        child: SizedBox(
          width: 76,
          child: Column(
            children: [
              Container(
                height: 76,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: p.background,
                  borderRadius: BorderRadius.circular(DsRadius.field),
                  border: Border.all(
                    width: selected ? 2.5 : 1,
                    color: selected ? p.accent : p.border,
                  ),
                ),
                child: child,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: selected ? p.text : p.textMuted,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    super.key,
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Row(
      children: [
        SizedBox(
          width: 56,
          child: Text(
            label,
            style: TextStyle(fontSize: 13, color: p.textMuted),
          ),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(0, max),
            max: max,
            label: label,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
