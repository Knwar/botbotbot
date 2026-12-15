import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chat/application/chat_providers.dart';
import 'runs_screen.dart';

/// `/bots/:botId/runs` with the bot's main session, so every task started
/// from the list is sent with `X-Hermes-Session-Id` (spec §8). The session is
/// read from Drift (the chat thread stored it), so this does not wait for
/// the network.
class RunsRoute extends ConsumerWidget {
  const RunsRoute({super.key, required this.botId});

  final String botId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => RunsScreen(
    botId: botId,
    sessionId: ref.watch(mainSessionIdProvider(botId)).value,
  );
}
