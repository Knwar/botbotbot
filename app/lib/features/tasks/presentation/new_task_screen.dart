import 'package:material_ui/material_ui.dart';

import '../../../app/shell.dart';

/// Make a task, or edit [taskId] (design: NewTask).
class NewTaskScreen extends StatelessWidget {
  const NewTaskScreen({super.key, required this.botId, this.taskId, this.prompt});

  final String botId;
  final String? taskId;
  final String? prompt;

  @override
  Widget build(BuildContext context) => const PlaceholderScreen();
}
