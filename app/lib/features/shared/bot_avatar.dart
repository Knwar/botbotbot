import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../bots/application/appearance_providers.dart';

/// A bot's picture: its photo when it has one (the companion's
/// `appearance.avatar`), else the picture its seed draws in its colour.
/// While a photo loads, or when it cannot, the generated picture shows.
class BotAvatar extends ConsumerWidget {
  const BotAvatar({super.key, required this.bot, this.size = 44});

  final api.Bot bot;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final avatar = bot.appearance?.avatar;
    final imageId = avatar?.kind == api.BotAvatarKind.photo
        ? avatar?.imageId
        : null;
    if (imageId != null) {
      final bytes = ref
          .watch(botImageProvider((botId: bot.id, imageId: imageId)))
          .value;
      if (bytes != null) {
        return PhotoAvatar(image: MemoryImage(bytes), size: size);
      }
    }
    return GeneratedBotAvatar(bot: bot, size: size);
  }
}

/// [bot]'s generated picture, from [seed] when given (a candidate in the
/// picture picker), else its own.
class GeneratedBotAvatar extends StatelessWidget {
  const GeneratedBotAvatar({
    super.key,
    required this.bot,
    this.seed,
    this.color,
    this.size = 44,
  });

  final api.Bot bot;
  final String? seed;

  /// Overrides the bot's colour (Edit, before saving).
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final own = seed ?? avatarSeedOf(bot);
    return GeneratedAvatar(
      color: color ?? dsParseHex(bot.color) ?? DsBotColors.yellow,
      seed: own,
      face: legacyFaceOf(bot, own),
      size: size,
    );
  }
}

/// A face chosen before pictures had seeds, kept until the bot gets a new
/// picture; null when [seed] draws its own.
DsFace? legacyFaceOf(api.Bot bot, String seed) =>
    bot.appearance == null || seed == bot.id
    ? DsFace.fromAvatar(bot.avatar)
    : null;
