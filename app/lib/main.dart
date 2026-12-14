import 'package:flutter/widgets.dart';

void main() {
  runApp(const BotbotbotApp());
}

/// Placeholder app shell; the real app replaces this.
///
/// Uses only `package:flutter/widgets.dart`: in Flutter 3.50
/// `package:flutter/material.dart` is deprecated in favour of the
/// `material_ui` package, and choosing the UI library is left to the app work.
class BotbotbotApp extends StatelessWidget {
  const BotbotbotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: Text('botbotbot')),
    );
  }
}
