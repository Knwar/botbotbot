import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';

/// The slash commands the composer offers. Hermes's API server, which the
/// app's chats go through, does not run slash commands (they reach the
/// model as plain text), so only the ones the app does itself are offered,
/// each mapped to its own control.
enum SlashCommand {
  newChat('new'),
  model('model'),
  reasoning('reasoning', takesArg: true),
  stop('stop'),
  queue('queue', takesArg: true),
  steer('steer', takesArg: true),
  title('title', takesArg: true),
  skills('skills');

  const SlashCommand(this.word, {this.takesArg = false});

  /// What is typed after the slash.
  final String word;

  /// Whether text follows it (`/queue <message>`).
  final bool takesArg;
}

/// A command and the text after it.
typedef SlashInput = ({SlashCommand command, String arg});

final _slash = RegExp(r'^/([A-Za-z_-]+)(?:\s+([\s\S]*))?$');

/// [text] as one of the [offered] commands, or null: plain text, or a
/// command the app does not do (sent as it is).
SlashInput? parseSlash(String text, Iterable<SlashCommand> offered) {
  final m = _slash.firstMatch(text.trim());
  if (m == null) return null;
  final word = m[1]!.toLowerCase();
  for (final c in offered) {
    if (c.word == word) return (command: c, arg: (m[2] ?? '').trim());
  }
  return null;
}

/// The [offered] commands that start with what is typed after a leading
/// slash, while no space follows it yet; else none.
List<SlashCommand> slashSuggestions(
  String text,
  Iterable<SlashCommand> offered,
) {
  if (!text.startsWith('/') || text.contains(RegExp(r'\s'))) return const [];
  final typed = text.substring(1).toLowerCase();
  return [
    for (final c in offered)
      if (c.word.startsWith(typed)) c,
  ];
}

/// What a command does, for people.
String slashDescription(AppLocalizations l10n, SlashCommand c) => switch (c) {
  SlashCommand.newChat => l10n.slashNew,
  SlashCommand.model => l10n.slashModel,
  SlashCommand.reasoning => l10n.slashReasoning,
  SlashCommand.stop => l10n.slashStop,
  SlashCommand.queue => l10n.slashQueue,
  SlashCommand.steer => l10n.slashSteer,
  SlashCommand.title => l10n.slashTitle,
  SlashCommand.skills => l10n.slashSkills,
};

/// What a command takes after it, for people.
String? slashArgHint(AppLocalizations l10n, SlashCommand c) => switch (c) {
  SlashCommand.reasoning => l10n.slashArgLevel,
  SlashCommand.queue || SlashCommand.steer => l10n.slashArgMessage,
  SlashCommand.title => l10n.slashArgName,
  _ => null,
};

IconData _iconOf(SlashCommand c) => switch (c) {
  SlashCommand.newChat => Icons.add_comment_outlined,
  SlashCommand.model => Icons.auto_awesome_outlined,
  SlashCommand.reasoning => Icons.psychology_outlined,
  SlashCommand.stop => Icons.stop_rounded,
  SlashCommand.queue => Icons.playlist_add_rounded,
  SlashCommand.steer => Icons.alt_route_rounded,
  SlashCommand.title => Icons.edit_outlined,
  SlashCommand.skills => Icons.extension_outlined,
};

/// The commands that match what is typed, above the composer.
class SlashSuggestions extends StatelessWidget {
  const SlashSuggestions({
    super.key,
    required this.commands,
    required this.onPick,
  });

  final List<SlashCommand> commands;
  final ValueChanged<SlashCommand> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return Padding(
      key: const ValueKey('slash-suggestions'),
      padding: const EdgeInsets.only(bottom: DsSpacing.s),
      child: Material(
        color: p.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DsRadius.card),
          side: BorderSide(color: p.border),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 260),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: DsSpacing.xs),
            children: [
              for (final c in commands)
                ListTile(
                  key: ValueKey('slash-${c.word}'),
                  dense: true,
                  leading: Icon(_iconOf(c), size: 20, color: p.textMuted),
                  title: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: '/${c.word}'),
                        if (slashArgHint(l10n, c) case final hint?)
                          TextSpan(
                            text: ' <$hint>',
                            style: TextStyle(color: p.textFaint),
                          ),
                      ],
                    ),
                    style: DsTheme.mono(context, size: 14),
                  ),
                  subtitle: Text(
                    slashDescription(l10n, c),
                    style: TextStyle(fontSize: 12.5, color: p.textMuted),
                  ),
                  onTap: () => onPick(c),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
