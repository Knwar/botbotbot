import 'package:material_ui/material_ui.dart';

import '../../../app/shell.dart';

/// A task's thread: its runs, controls and follow-up chat (design: TaskThread).
class TaskThreadScreen extends StatelessWidget {
  const TaskThreadScreen({super.key, required this.botId, required this.taskId});

  final String botId;
  final String taskId;

  @override
  Widget build(BuildContext context) => const PlaceholderScreen();
}
