import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';

/// A bot's look: its face with the colour swatches and "Shuffle face"
/// (New bot, and editing a bot).
class BotLookPicker extends StatelessWidget {
  const BotLookPicker({
    super.key,
    required this.color,
    required this.face,
    required this.onColor,
    required this.onFace,
    this.enabled = true,
  });

  final Color color;
  final DsFace face;
  final ValueChanged<Color> onColor;
  final ValueChanged<DsFace> onFace;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final names = {
      DsBotColors.yellow: l10n.chatsColorYellow,
      DsBotColors.blue: l10n.chatsColorBlue,
      DsBotColors.orange: l10n.chatsColorOrange,
      DsBotColors.purple: l10n.chatsColorPurple,
      DsBotColors.green: l10n.chatsColorGreen,
    };
    return Row(
      children: [
        BotFace(color: color, face: face, size: 72),
        const SizedBox(width: DsSpacing.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                children: [
                  for (final c in DsBotColors.swatches)
                    Semantics(
                      button: true,
                      selected: c == color,
                      label: names[c],
                      child: InkResponse(
                        onTap: enabled ? () => onColor(c) : null,
                        radius: 22,
                        child: SizedBox.square(
                          dimension: 44,
                          child: Center(
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: c,
                                shape: BoxShape.circle,
                                boxShadow: c == color
                                    ? [
                                        // The outer ring first: later shadows paint on top.
                                        BoxShadow(
                                          color: p.text,
                                          spreadRadius: 5,
                                        ),
                                        BoxShadow(
                                          color: p.background,
                                          spreadRadius: 3,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              TextButton(
                onPressed: enabled ? () => onFace(DsFace.shuffle(face)) : null,
                child: Text(l10n.chatsShuffleFace),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
