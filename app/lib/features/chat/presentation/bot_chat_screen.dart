import 'package:material_ui/material_ui.dart';

import '../../../app/shell.dart';

/// A bot's chat: Bot Chat, or a side chat with [sessionId] (design: BotChat).
class BotChatScreen extends StatelessWidget {
  const BotChatScreen({super.key, required this.botId, this.sessionId});

  final String botId;
  final String? sessionId;

  @override
  Widget build(BuildContext context) => const PlaceholderScreen();
}
