import 'package:material_ui/material_ui.dart';

import '../../../app/shell.dart';

/// A room: several bots and the user in one discussion.
class RoomScreen extends StatelessWidget {
  const RoomScreen({super.key, required this.roomId});

  final String roomId;

  @override
  Widget build(BuildContext context) => const PlaceholderScreen();
}
