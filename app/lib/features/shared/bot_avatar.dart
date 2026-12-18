import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// A bot's face: its colour and the face its `avatar` names (`face:<name>`),
/// or one picked from its id.
class BotAvatar extends StatelessWidget {
  const BotAvatar({super.key, required this.bot, this.size = 44});

  final api.Bot bot;
  final double size;

  @override
  Widget build(BuildContext context) => BotFace(
    color: dsParseHex(bot.color) ?? DsBotColors.yellow,
    face: DsFace.fromAvatar(bot.avatar) ?? DsFace.forId(bot.id),
    size: size,
  );
}
